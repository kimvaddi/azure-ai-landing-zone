# Architecture

## Design source

This implementation realises the **Azure POC Environment V2** design document
(<your-org> internal, October 2025; reviewer-approved by <redacted-author>, author Thang).
The full analysis of that document is in
[`Azure_POC_V2_Analysis.md`](../../Azure_POC_V2_Analysis.md) at the workspace root.

## Architecture decisions (ADRs in brief)

| # | Decision | Rationale |
|---|---|---|
| 1 | Hub-and-spoke topology in a **single POC subscription** | V2 doc constrains POC to one sub; production will split. |
| 2 | **East US** region only | Latency to US Gulf Coast user base; V2 doc choice. |
| 3 | CIDR `10.20.0.0/16` (Hub `/20`, Spoke `/18`, PE `/27` added) | Allocation from Networking team. PE subnet added in this implementation — V2 omitted it. |
| 4 | **Palo Alto VM-Series BYOL** as the NGFW (vs Azure Firewall) | <your-org> standard; existing license entitlement; team familiarity. |
| 5 | **Forced tunnelling** of session-host egress through pan-vm-01 with explicit AVD/Monitor/KV/Storage **bypass routes** | Compliance + visibility; bypasses prevent AVD control-plane outages. |
| 6 | **Entra ID join only** for session hosts (no ADDS / no AADDS) | V2 doc verbatim; reduces blast radius; aligns with modern AVD pattern. |
| 7 | **Azure Files with Entra Kerberos** for FSLogix | Native zero-trust; matches identity model; no DC dependency. |
| 8 | **Customer-managed keys** for all disk + storage encryption | Compliance posture; KV-backed; CMK rotation policy enforceable. |
| 9 | **Private endpoints only** (no service endpoints, no public network access on data services) | Zero-trust data plane. |
| 10 | **NAT Gateway** for AVD client/portal egress, IP whitelisted at M365 trusted network L3 | V2 doc requirement; preserves identity-context-aware policies. |
| 11 | **Central Log Analytics workspace** in shared services subnet | Single pane of glass; cross-resource KQL; AVD Insights reuses it. |
| 12 | **Modular Terraform** (12 modules) rather than monolithic | Reuse across other <your-org> landing zones; independent module CI; clearer ownership. |

## Logical architecture

```mermaid
flowchart TB
  subgraph OnPrem["On-prem & ERHUB"]
    Corp["Corporate users"]
    ER["ExpressRoute"]
    ERHUB["ERHUB Hub VNET"]
  end

  subgraph Azure["Azure — POC Subscription / East US"]
    subgraph Hub["Hub VNET 10.20.0.0/20"]
      FW["pan-vm-01<br/>Palo Alto VM-Series<br/>10.20.0.10"]
      SSRV["Shared Svcs subnet<br/>LAW · AMA · Jumpbox"]
      GW["GatewaySubnet<br/>(future)"]
    end
    subgraph Spoke["Spoke VNET 10.20.64.0/18"]
      AVD["AVD subnet<br/>10.20.64.0/24"]
      OPM["OPM subnet<br/>10.20.65.0/24"]
      PE["PE subnet<br/>10.20.66.0/27"]
    end
    NAT["NAT Gateway<br/>(AVD client egress)"]
    KV["Key Vault + PE"]
    SA["Azure Files + PE<br/>(FSLogix)"]
    AVDPlane["AVD Service Objects<br/>Workspace · HostPool · DAG · Scaling"]
    POL["Azure Policy<br/>Assignments"]
  end

  Corp -- HTTPS --> NAT
  NAT --> AVDPlane
  AVDPlane --> AVD
  ER --- ERHUB
  ERHUB <-- "peering<br/>(gw transit)" --> Hub
  Hub <-- peering --> Spoke
  AVD -- "0.0.0.0/0 UDR" --> FW
  AVD -- "PE traffic" --> PE
  PE --- KV
  PE --- SA
  AVD -.diag.-> SSRV
  SA -.diag.-> SSRV
  KV -.diag.-> SSRV
  FW -.diag.-> SSRV
  POL -. assign .-> Spoke
```

## Module dependency graph

```
              ┌─────────────────┐
              │ network-hub     │
              └──────┬──────────┘
                     │
        ┌────────────┼──────────────┐
        ▼            ▼              ▼
 ┌────────────┐ ┌──────────┐  ┌────────────┐
 │ palo-alto- │ │ peering  │  │ network-   │
 │   nva      │ │          │  │   spoke    │
 └──────┬─────┘ └────┬─────┘  └─────┬──────┘
        │            │              │
        │            │         ┌────┴─────┐
        │            │         ▼          ▼
        │            │   ┌──────────┐ ┌────────────┐
        │            │   │ private- │ │ nat-gateway│
        │            │   │   dns    │ └────┬───────┘
        │            │   └────┬─────┘      │
        │            │        │            │
        ▼            ▼        ▼            │
 ┌─────────────────────────────────────┐   │
 │  monitoring  (LAW + Action Group)    │  │
 └──────┬──────────────────────────────┘   │
        │                                  │
        ▼                                  │
 ┌──────────────┐                          │
 │  key-vault   │◄──── CMK ─────┐          │
 └──────┬───────┘                │         │
        │                        │         │
        ▼                        │         │
 ┌──────────────┐       ┌────────┴──────┐  │
 │ avd-storage  │       │ session-hosts │◄─┘
 └──────┬───────┘       └────────┬──────┘
        │                        │
        └─────────┬──────────────┘
                  ▼
          ┌──────────────┐
          │ avd-workload │
          └──────────────┘

        ┌──────────────┐
        │   policy     │ ◄── assigned at subscription scope, last
        └──────────────┘
```

## Network flows

### 1. AVD user → session host

```
User → Internet → AVD Gateway (microsoft.com) → AVD Broker
         → reverse-connect via NAT GW PIP → session host (10.20.64.x)
```
No inbound port is opened on the session host; AVD uses reverse-connect.

### 2. Session host → Internet (general browsing)

```
Session host → UDR 0.0.0.0/0 → pan-vm-01 → URL filtering/inspection → Internet
```

### 3. Session host → AVD control plane / Monitor / Storage / KV

```
Session host → UDR service-tag bypass → Microsoft backbone (no NGFW)
```
This bypass is **mandatory** — without it AVD agent registration, Insights ingestion, FSLogix mount, and KV secret fetch all fail.

### 4. Session host → on-prem

```
Session host → UDR onprem-CIDR → pan-vm-01 → Hub → ERHUB → ER → on-prem
```

## Data flow & sensitive data residency

| Data type | Where stored | Encryption | Network |
|---|---|---|---|
| User FSLogix profiles | Azure Files Premium share | Microsoft-managed (Storage) + CMK option | PE only |
| Session host OS disks | Managed disks (Premium SSD) | CMK via DES + EncryptionAtHost | n/a (host-local) |
| Secrets (PAN authcode, admin pw) | Key Vault (Standard) | KV HSM-backed when Premium | PE only |
| AVD diagnostic logs | Log Analytics Workspace (90-day) | Microsoft-managed | Public endpoint (workspace) — restricted via WS-AAD-only auth |
| Terraform state | Storage Account (bootstrap RG) | Microsoft-managed + customer-controlled key option | Public endpoint with IP allowlist |

## Failure & recovery posture

| Resource | RPO | RTO | Recovery method |
|---|---|---|---|
| Session hosts | n/a (FSLogix profile holds state) | Replace VM ~15 min | `terraform apply` or AVD Session Host Replacer |
| FSLogix Azure Files | ZRS replication (POC: LRS) | minutes | Soft-delete 14 days + snapshot policy |
| Key Vault | Soft-deleted 90 days, purge-protected | minutes | `az keyvault recover` |
| LAW | 90-day retention | n/a | n/a |
| Terraform state | Blob versioning 30 days | minutes | `az storage blob restore` |

DR to a second region (Central US) is **out of POC scope** but the modules are region-agnostic.

## What is intentionally NOT in scope

- Domain Controllers / ADDS / AADDS
- Azure Bastion (use jumpbox in shared services subnet if needed)
- Azure Firewall (Palo Alto is the standard)
- ExpressRoute provisioning (consumed from ERHUB)
- AVD personal pools (multi-session only for POC)
- Application Gateway / WAF (no inbound web apps in POC)
- Backup vault for session-host disks (FSLogix profiles are the unit of recovery)
