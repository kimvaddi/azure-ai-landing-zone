# Firewall recommendations — single NVA limitation and how to fix it

## TL;DR

Both compositions in this repo (`environments/poc/` and `environments/prod/`)
deploy a **single Palo Alto VM-Series** instance. That is a deliberate choice
and a documented gap.

> If you need an SLA-backed HA firewall, **use Azure Firewall Premium** instead
> of trying to bolt HA onto VM-Series.

This document explains why, what the failure modes are, and how to move to a
genuinely HA design.

---

## Why is the prod composition still single-instance?

PAN-OS active/active behind an internal Azure Load Balancer is **not safe**
for stateful firewall sessions without extra work:

1. **Asymmetric flow risk.** Azure Standard LB uses 5-tuple hashing to pick a
   backend. Outbound traffic from a session host may land on PAN-A; the reply
   from the Internet, when SNAT'd via a different egress path, may land on
   PAN-B. PAN-B has no session-table entry for that flow and drops the packet.
2. **Session table sync.** Palo Alto has a feature called HA3 (packet
   forwarding) and HA2 (session sync) — they only work cleanly in an
   active/passive pair using a heartbeat link, not behind a stateless ALB.
3. **Marketplace agreement scope.** The PANW Flex marketplace agreement is a
   single subscription-scope resource; two independent Terraform states cannot
   both own it without conflict.
4. **Operational complexity.** Active/active VM-Series HA needs custom session
   sync, route propagation, and per-flow steering. None of that is in scope
   for a landing zone module.

A repo this size is the wrong place to take on PAN HA — it is a Palo Alto
deployment topic. Doing it badly is worse than not doing it at all.

---

## What the single-instance NVA actually exposes you to

| Failure mode | Impact |
|---|---|
| Underlying Azure host fault (rare — Azure SLA gives 99.9% on single VM) | Hub-spoke routing breaks; AVD sessions lose Internet/on-prem egress; PE traffic to KV/Storage/AI services still works (PE doesn't traverse NVA) |
| Palo Alto VM-Series crash (cosmic ray, OOM, bad commit) | Same as above |
| Customer-initiated `terraform apply` that recreates the NVA | ~10 min outage to NVA-routed traffic |
| BYOL licence expiry / auth-code rotation | NVA boots but fails commit; same outage as above |
| Routing/policy misconfiguration | Same as above |

In every scenario, AVD reverse-connect (via NAT GW) and private-endpoint
traffic to KV/Storage/AI Foundry/AI Search still work. The blast radius is
limited to **NVA-routed Internet egress and on-prem reach**.

---

## How to add real HA — three options

### Option A — Azure Firewall Premium (recommended)

**What you give up:** the Palo Alto investment / familiarity / specific
URL-category rules you've built in PAN-OS.

**What you get:**
- 99.95% SLA out of the box (built-in HA, multi-zone).
- TLS inspection, IDPS, URL filtering, threat intelligence — feature parity
  with the inspection use cases most enterprises use VM-Series for.
- No marketplace agreement, no BYOL licence to renew, no PAN-OS version
  matrix to manage.
- Policy as code via `azurerm_firewall_policy` + rule collection groups.
- Forced-tunnelling and explicit service-tag bypass routes work identically
  to the current PAN UDR pattern.

**Effort to switch in this repo:**
- New module: `modules/azure-firewall` (Firewall + Firewall Policy + Premium
  SKU + IDPS + URL filter + diag).
- Swap `next_hop_ip` in `modules/network-spoke` to the firewall private IP.
- Delete `palo_alto_nva` module call from the prod composition.
- Document the cutover: split-brain UDR for a few minutes during apply.

Roughly a 1-2 day effort. **This is what we recommend for prod tenants that
do not have a hard Palo Alto requirement.**

### Option B — Active/passive PAN-OS pair (correct PAN approach)

If you must stay on PAN-OS for compliance / contractual reasons:

- Deploy two VM-Series instances, same availability set or same AZ.
- Configure HA1 (control), HA2 (session sync), HA3 (packet forwarding) on a
  dedicated HA subnet between the two NICs.
- Use API-based failover script (or a Logic App) to flip the trust-side
  user-defined route's `next_hop_ip` to the secondary on failure.
- Reference: [PAN HA Active/Passive on Azure](https://docs.paloaltonetworks.com/vm-series/10-1/vm-series-deployment/set-up-the-vm-series-firewall-on-azure/deploy-the-vm-series-with-the-arm-template/use-the-arm-template-to-deploy-the-vm-series-firewall.html).

**Why this repo doesn't ship it:** the failover flip-the-UDR pattern is
stateful and non-idempotent; it doesn't model well in Terraform. Palo Alto
provides a reference ARM template and a CloudGenix-style toolset that handle
this — use those.

### Option C — Active/active PAN-OS behind an ILB (not recommended)

Documented in [Palo Alto's reference architecture](https://www.paloaltonetworks.com/resources/whitepapers/scalability-and-resiliency-on-azure-with-the-vm-series).
Requires:
- Standard ILB with HA Ports rule (not 5-tuple).
- Source NAT on the NVA back to a shared "loopback" IP so reply hashing matches.
- Symmetric routing on the untrust side.

This works in narrow scenarios — it is **not** a drop-in HA upgrade and
needs a Palo Alto network engineer who has done it before.

---

## When the single-NVA design is fine

- POC / pilot subscriptions where the blast radius is acceptable.
- Cost-sensitive deployments where Azure Firewall Premium (~$1,500/mo) is
  more than you want to spend.
- Workloads whose critical traffic is private-endpoint-only (which **does
  not** traverse the NVA — KV, Storage, AI Foundry, AI Search all bypass
  the firewall via the PE subnet).
- Environments where session hosts can tolerate a ~15 min Internet/on-prem
  egress outage during NVA recovery.

The prod composition in this repo is in this category. We are honest about
the gap rather than hiding it behind a misleading "HA" toggle.

---

## Recommendation matrix

| Scenario | Recommendation |
|---|---|
| Greenfield AI landing zone, no PAN incumbent | **Azure Firewall Premium** |
| PAN-OS is a hard requirement (existing investment, security team owns PAN) | **Active/passive PAN pair (Option B) — out of scope for this repo** |
| POC or short-lived pilot | **Single VM-Series (this repo)** |
| Mission-critical with sub-minute RTO | **Azure Firewall Premium + multi-region** |

---

## What we will accept as a contribution

PRs that add an `enable_azure_firewall_premium` toggle to the prod composition
(side-by-side with the existing PANW module, controlled by a variable) are
welcome. We will not accept PRs that add a "ha_mode = true" toggle to the
PANW module — Option C is too dangerous to expose without a Palo Alto
engineer in the loop.
