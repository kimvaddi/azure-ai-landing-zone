# Azure AI Landing Zone (Terraform)

[![Terraform](https://img.shields.io/badge/Terraform-%E2%89%A51.6-7B42BC?logo=terraform)](https://www.terraform.io/)
[![Azure](https://img.shields.io/badge/Azure-Provider%20%E2%89%A53.100-0078D4?logo=microsoftazure)](https://registry.terraform.io/providers/hashicorp/azurerm/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Release](https://img.shields.io/badge/release-v0.2.0-blue)](CHANGELOG.md)
[![CI](https://github.com/<your-org>/azure-ai-landing-zone/actions/workflows/terraform-validate.yml/badge.svg)](.github/workflows/terraform-validate.yml)

An opinionated, **modular Terraform landing zone** for hosting AI proof-of-concept and production
workloads on Azure — with **Azure Virtual Desktop** as the analyst access surface, **Palo Alto VM-Series**
as the inspected egress NVA, **private-endpoint-only** AI services (Azure OpenAI / AI Foundry,
AI Search), **customer-managed key** encryption, **Microsoft Defender for Cloud** + **Sentinel**, and
**Azure Backup** wired in by default. Peers into your existing ExpressRoute hub.

Ships **two compositions** out of the box:

| Composition | Use it for | What's different |
|---|---|---|
| [`environments/poc/`](environments/poc/) | First deployment, customer demo, evaluating the pattern | Single NVA, single-zone hosts, audit-mode policy, no backup/Defender/Sentinel/AI services |
| [`environments/prod/`](environments/prod/) | The production-grade target state | Single hardened NVA (see [`docs/firewall-recommendations.md`](docs/firewall-recommendations.md) for true-HA options), multi-zone hosts, enforced policy, Backup + Defender + Sentinel + AI Foundry + AI Search, AAD-only auth |

Promotion is a `terraform.tfvars` change, not a rewrite — both compositions consume the same modules.

---

## 📑 Table of contents

- [🤔 What is this — and why does it exist?](#-what-is-this--and-why-does-it-exist)
- [🎯 Use cases](#-use-cases-evidence-based)
- [🚫 When NOT to use this repo](#-when-not-to-use-this-repo)
- [✨ Architecture](#-architecture)
- [🚀 Quick start](#-quick-start)
- [📋 What YOU must bring](#-what-you-the-consumer-must-bring)
- [🧩 Repository layout](#-repository-layout)
- [💰 Estimated cost](#-estimated-cost)
- [🔒 Security & compliance posture](#-security--compliance-posture)
- [🛠️ Contributing](#️-contributing)
- [📚 References](#-references)

---

## 🤔 What is this — and why does it exist?

**The short version:** the customer's standard blueprint for spinning up an isolated Azure
subscription to host **AI workloads** (originally Azure AI / OpenAI POCs), accessed by on-prem
corporate users over their existing ExpressRoute via a hardened AVD desktop, with every egress
packet inspected by their standard Palo Alto NVA.

**Why it was built** (sourced directly from the design ADRs in [`docs/architecture.md`](docs/architecture.md),
not invented marketing):

| Driver | Source |
|---|---|
| Billing-isolated subscription for AI workloads, contained away from internal Dev/QA/Prod | Design doc §3.0 |
| Inspected egress through the customer's standard **Palo Alto VM-Series BYOL** (not Azure Firewall) | ADR #4 — customer standard, existing licence entitlement |
| **Entra ID join only** for session hosts — no AD DS, no Entra Domain Services | ADR #6 — modern, blast-radius reduced |
| On-prem reach via peering to the existing **ExpressRoute hub** | ADR #1 |
| **NAT Gateway** for AVD client egress, IP whitelistable at M365 | ADR #10 — design doc requirement |
| **Modular Terraform** (18 modules) for reuse across the customer's other landing zones | ADR #12 — verbatim |

This repo is **not** a generic learning fixture, a workshop kit, or a one-size-fits-all reference.
It is a working, evidence-based implementation of one specific design.

---

## 🎯 Use cases (evidence-based)

These are the use cases the design and code actually support — no more, no less.

### 1. Standing up the customer's AI workload subscription (primary)

The intended outcome: a contained Azure subscription where the customer's data-science and
application teams can deploy AI POCs (Azure OpenAI, AI Foundry, AI Search) and access them from
on-prem desktops via AVD, with the customer's security guardrails (NVA-inspected egress, CMK,
private endpoints, MCSB policy, diagnostic logging) already in place — so every new POC
inherits the controls instead of re-inventing them.

Use `environments/poc/` to bring up the first subscription. Use `environments/prod/` once the
workload is graduating out of POC into a longer-lived production tenancy.

### 2. Reusable building blocks for the customer's other landing zones (secondary)

Per **ADR #12**: each module is standalone (verified — zero cross-module `source = "../"`
references). Teams running other Azure subscriptions can import individual modules without
adopting the whole stack. Strongest candidates for cherry-picking:

- `modules/palo-alto-nva` — the BYOL Palo Alto VM-Series pattern (single-instance; HA is intentionally **not** in this module — see [`docs/firewall-recommendations.md`](docs/firewall-recommendations.md))
- `modules/avd-storage` — FSLogix on Azure Files with **Entra Kerberos** (no AD DS dependency)
- `modules/policy` — the MCSB initiative assignment + custom AVD/AI baseline
- `modules/defender` + `modules/sentinel` — drop-in security plane for any subscription
- `modules/ai-foundry` + `modules/ai-search` — private-endpoint AI services

See [`examples/minimal/`](examples/minimal/) for a working cherry-pick of `monitoring` +
`network-spoke` standalone.

---

## 🚫 When NOT to use this repo

| If you want… | Use instead |
|---|---|
| A stock, vendor-blessed AVD greenfield with no NVA | [Azure/avdaccelerator](https://github.com/Azure/avdaccelerator) `workload/terraform/greenfield/zerotrust` |
| A full enterprise landing zone (multi-sub, mgmt groups, identity sub, connectivity sub) | [Azure/ALZ-Terraform-accelerator](https://github.com/Azure/ALZ-Terraform-accelerator) |
| AD DS / Entra Domain Services joined session hosts | Fork and add an AD module — this design is **Entra-only** by ADR #6 |
| Multi-region active/active | Fork and replicate — single-region by design (see [`docs/assumptions.md`](docs/assumptions.md)) |
| To skip the NVA and let AVD egress straight to Azure | Use `avdaccelerator` — the whole point of this repo is the inspected egress pattern |
| A workshop / lunch-and-learn kit | This isn't that — first-run is **1–3 days** of prerequisites (Palo Alto BYOL auth code, feature registrations, image build, ER hub coordination), not a few hours |

> ⚠️ **Before you deploy: read [`docs/assumptions.md`](docs/assumptions.md).**
> 30+ design decisions are baked into the defaults. If any one of them is wrong for
> your environment, override the variable *before* applying — not after.

---

## ✨ Architecture

> The hero diagram below renders on GitHub. If you're reading this in a plain-text
> viewer, expand the **ASCII fallback** at the bottom of this section.

> **High-level abstract view** — the five logical planes this landing zone deploys
> into a single Azure subscription, rendered in Microsoft Fluent / Azure brand
> colors. For the wire-level diagram (subnets, UDRs, private DNS zones, diag
> flows), see [`docs/architecture.md`](docs/architecture.md).

<p align="center">
  <img src="docs/diagrams/architecture-hero.svg"
       alt="Azure AI Landing Zone — abstract architecture (hub-and-spoke, Palo Alto NGFW, AVD, Azure OpenAI, AI Search, Defender, Sentinel, Backup)"
       width="100%">
</p>

> The **AI Services** band (Azure OpenAI, AI Search) and the Defender / Sentinel /
> Recovery Services Vault tiles in the **Security & Ops** band ship in
> `environments/prod/` only. Everything in the Hub, Spoke, and AVD Workload
> bands ships in both `environments/poc/` and `environments/prod/`.

See [`docs/architecture.md`](docs/architecture.md) for the deep-dive,
[`docs/networking.md`](docs/networking.md) for the IP / UDR / NSG plan, and
[`docs/components.md`](docs/components.md) for the full bill of materials.
Hero diagram source: [`docs/diagrams/architecture-hero.svg`](docs/diagrams/architecture-hero.svg) ·
standalone Mermaid source: [`docs/diagrams/architecture.mmd`](docs/diagrams/architecture.mmd).

<details>
<summary><b>Interactive Mermaid source</b> &nbsp;— editable, re-rendered live by GitHub</summary>

```mermaid
%%{init: {
  'theme': 'base',
  'themeVariables': {
    'fontFamily': '"Segoe UI", system-ui, sans-serif',
    'fontSize': '14px',
    'lineColor': '#605E5C'
  }
}}%%
flowchart TB
    Users(["👥 <b>Corporate users</b><br/>Entra ID joined"])
    OnPrem(["🏢 <b>On-prem &amp; ExpressRoute hub</b><br/><i>customer-supplied</i>"])

    subgraph LZ["☁️ &nbsp;<b>Azure AI Landing Zone Subscription</b>"]
        direction TB

        subgraph Net["🌐 &nbsp;<b>Networking</b> &nbsp;— hub &amp; spoke"]
            Hub["🛡️ <b>Hub VNET</b><br/>Palo Alto NGFW · Shared services"]
            Spoke["🖥️ <b>Spoke VNET</b><br/>AVD · OPM · PE subnets"]
            Hub <-->|peering| Spoke
        end

        subgraph Work["🖱️ &nbsp;<b>AVD Workload</b>"]
            AVD["AVD plane + session hosts<br/><i>CMK · TrustedLaunch · EncryptionAtHost</i>"]
            Data["📁 Azure Files (FSLogix)<br/>🔐 Key Vault<br/><i>behind Private Endpoint</i>"]
        end

        subgraph AI["🧠 &nbsp;<b>AI Services</b> &nbsp;<i>(prod)</i>"]
            AOAI["Azure OpenAI<br/><i>+ PE · AAD-only</i>"]
            Search["🔍 Azure AI Search<br/><i>+ PE · AAD-only</i>"]
        end

        SecOps["📊 &nbsp;<b>Security &amp; Operations</b><br/>Defender for Cloud · Microsoft Sentinel · Recovery Services Vault<br/>Log Analytics Workspace · Azure Policy (MCSB + custom)"]
    end

    Users  -->|"AVD client (HTTPS)"| AVD
    OnPrem ==>|"ExpressRoute<br/>peering · gw transit"| Hub
    Spoke  -->|hosts| AVD
    AVD    -->|via PE subnet| Data
    AVD    -->|via PE subnet| AOAI
    AVD    -->|via PE subnet| Search
    AOAI   -. "AAD: Index Data Reader" .-> Search
    AVD    -. diag .-> SecOps
    Data   -. diag .-> SecOps
    AOAI   -. diag .-> SecOps
    Search -. diag .-> SecOps
    Hub    -. diag .-> SecOps

    %% ===== Microsoft Fluent / Azure brand palette =====
    classDef azureBlue   fill:#0078D4,stroke:#003E6B,color:#FFFFFF,stroke-width:2px
    classDef azureCyan   fill:#00BCF2,stroke:#005C7A,color:#FFFFFF,stroke-width:2px
    classDef msPurple    fill:#5C2D91,stroke:#2E1648,color:#FFFFFF,stroke-width:2px
    classDef defenderRed fill:#E73C49,stroke:#8B1521,color:#FFFFFF,stroke-width:2px
    classDef external    fill:#FAF9F8,stroke:#605E5C,color:#323130,stroke-width:1px

    class Hub,Spoke azureBlue
    class AVD,Data azureCyan
    class AOAI,Search msPurple
    class SecOps defenderRed
    class Users,OnPrem external

    style LZ     fill:#FFFFFF,stroke:#0078D4,stroke-width:3px,color:#0078D4
    style Net    fill:#EFF6FC,stroke:#0078D4,stroke-width:1px,color:#005A9E
    style Work   fill:#E5F8FB,stroke:#00BCF2,stroke-width:1px,color:#003C4D
    style AI     fill:#F3E8F8,stroke:#5C2D91,stroke-width:1px,color:#2E1648
```

</details>

<details>
<summary>ASCII fallback (for terminal/plain-text viewers)</summary>

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│  On-prem & ExpressRoute hub (existing, customer-supplied)                       │
│  Corp users (Entra ID) → ER circuit → ER hub VNET → peering (GW transit) ─┐    │
└────────────────────────────────────────────────────────────────────────────│────┘
                                                                            ▼
┌─────────────────────────────────────────────────────────────────────────────────┐
│  Azure landing-zone subscription                                                │
│  ─────────────────────────────────────────────────────────────────────────────  │
│  POC composition  → 10.10.0.0/16     prod composition → 10.20.0.0/16            │
│                                                                                 │
│  ┌── Hub VNET (/20) ────────────────────────────────────────────────────────┐  │
│  │   • Palo Alto VM-Series NGFW (BYOL) — single instance                    │  │
│  │     (true active/active HA: see docs/firewall-recommendations.md)        │  │
│  │   • Shared services subnet (central LAW + AMA agents)                    │  │
│  │   • GatewaySubnet (reserved — future ER/VPN GW)                          │  │
│  └──────────────────────────────────────────────────────────────────────────┘  │
│                  │ peering                                                      │
│                  ▼                                                              │
│  ┌── Spoke VNET (/18) ──────────────────────────────────────────────────────┐  │
│  │   • AVD subnet   — Entra-ID joined session hosts                         │  │
│  │   • OPM subnet   — on-prem service mocks                                 │  │
│  │   • PE  subnet   — private endpoints for KV / Storage / AOAI / Search    │  │
│  │   • UDR 0/0 → NVA (with AVD / Monitor / KV / Storage bypasses)           │  │
│  │   • NSGs hardened (deny-all default + minimal allows)                    │  │
│  └──────────────────────────────────────────────────────────────────────────┘  │
│                                                                                 │
│  Workload (both):   AVD workspace / host pool / DAG / scaling plan ·            │
│                     FSLogix on Azure Files (Entra Kerberos) + PE ·              │
│                     Key Vault + PE · CMK disks · Trusted Launch · NAT GW        │
│                     for AVD client/portal egress · Private DNS privatelink.*    │
│                                                                                 │
│  AI plane (prod):   Azure OpenAI / AI Foundry + PE + AAD-only ·                 │
│                     Azure AI Search + PE + AAD-only ·                           │
│                     AOAI managed-identity granted Search Index Data Reader      │
│                     on Search (keyless RAG / "on your data")                    │
│                                                                                 │
│  Security (prod):   Microsoft Defender for Cloud (Servers P2 / Storage / KV /   │
│                     ARM / AI Services / Containers plans, sub-scope) ·          │
│                     Microsoft Sentinel on the central LAW (4 connectors +       │
│                     Fusion ML + Defender→Sentinel rule) ·                       │
│                     Azure Policy MCSB + custom baseline (Enforce mode in prod) ·│
│                     Recovery Services Vault protecting session-host VMs +       │
│                     FSLogix file share                                          │
│                                                                                 │
│  Observability:     Central Log Analytics Workspace · diag settings on every    │
│                     resource · VM Insights · NSG flow logs → Traffic Analytics  │
└─────────────────────────────────────────────────────────────────────────────────┘
```

</details>

---

## 🚀 Quick start

```bash
# 1. Clone
git clone https://github.com/<your-org>/azure-ai-landing-zone.git
cd azure-ai-landing-zone

# 2. Read the prerequisites (you must complete these BEFORE terraform apply)
$EDITOR docs/prerequisites.md

# 2b. Read the assumptions baked into the defaults (override anything that's wrong for you)
$EDITOR docs/assumptions.md

# 3. Bootstrap the Terraform backend (creates RG, Storage Account, KV for state)
./scripts/bootstrap-backend.sh   # or scripts/bootstrap-backend.ps1 on Windows

# 4. Register required subscription features and providers
./scripts/register-features.sh   # or scripts/register-features.ps1

# 5. Copy the example tfvars and fill in YOUR values
cd environments/poc
cp terraform.tfvars.example terraform.tfvars
$EDITOR terraform.tfvars         # populate the ~15 required variables

# 6. Init / plan / apply
terraform init -backend-config=backend.hcl
terraform plan -out tfplan
terraform apply tfplan
```

Full step-by-step is in [`docs/deployment-guide.md`](docs/deployment-guide.md).

---

## 📋 What YOU (the consumer) must bring

These are inputs the repo cannot generate for you. Detailed in [`docs/prerequisites.md`](docs/prerequisites.md).

| Input | Where used | How to get it |
|---|---|---|
| Azure Subscription (POC) — Owner role | All modules | Provided by Azure tenant admin |
| Subscription ID | `subscription_id` | `az account show --query id -o tsv` |
| Tenant ID | `tenant_id` | `az account show --query tenantId -o tsv` |
| Entra ID security group for AVD users | `avd_users_group_object_id` | Create in Entra portal; capture object ID |
| Entra ID security group for AVD admins | `avd_admins_group_object_id` | Same as above |
| Object ID of "Azure Virtual Desktop" enterprise app | `avd_enterprise_app_object_id` | `az ad sp show --id 9cdead84-a844-4324-93f2-b2e6bb768d07 --query id -o tsv` |
| Palo Alto VM-Series BYOL licence/auth code | `palo_alto_authcode` (KV secret) | From Palo Alto support portal |
| Palo Alto admin password | `palo_alto_admin_password` (KV secret) | You define |
| Session host local admin password | `session_host_admin_password` (KV secret) | You define |
| ER-hub VNET ID (peering target) | `er_hub_vnet_id` | From your existing ER hub; resource ID |
| Custom AVD image (Compute Gallery) | `image_id` | Run `workload/terraform/customimage` from upstream avdaccelerator first |
| On-prem CIDR ranges (for UDRs / NSGs) | `onprem_cidrs` | From Networking team |
| DNS suffix for AVD workspace feed | `avd_public_dns_zone` | A subdomain you own (e.g. `avd.<your-org>.com`) |
| Operations email distribution list | `alerts_email` | For Azure Monitor action group |

---

## 🧩 Repository layout

```
.
├── README.md                      ← you are here
├── docs/                          ← architecture, ops, variable reference
├── modules/                       ← reusable Terraform modules (one concern each)
│   ├── network-hub/               ← Hub VNET + subnets
│   ├── network-spoke/             ← Spoke VNET + AVD/PE/OPM subnets + UDR + NSGs
│   ├── peering/                   ← Hub↔Spoke and Hub↔ER-hub peering
│   ├── palo-alto-nva/             ← BYOL Palo Alto VM-Series NGFW
│   ├── private-dns/               ← privatelink.* zones + spoke VNET link
│   ├── nat-gateway/               ← NAT GW for AVD client/portal egress
│   ├── monitoring/                ← Log Analytics Workspace + Action Group
│   ├── key-vault/                 ← KV + PE + CMK + diag
│   ├── avd-storage/               ← Azure Files (Entra Kerberos) + PE + diag
│   ├── avd-workload/              ← AVD workspace/host pool/DAG/scaling/insights
│   ├── session-hosts/             ← VMs + ASG + CMK disks + EncryptionAtHost
│   └── policy/                    ← Azure Policy definitions + assignments
├── environments/
│   ├── poc/                       ← Composition root for the POC environment
│   ├── dev/                       ← (stub) future dev environment
│   └── prod/                      ← (stub) future prod promotion
├── examples/                      ← Minimal & full standalone examples
├── scripts/                       ← Bootstrap, prereq, helper scripts
└── .github/                       ← CI workflows, issue/PR templates, CODEOWNERS
```

---

## 💰 Estimated cost

A monthly cost-of-running estimate is maintained in [`docs/cost-estimate.md`](docs/cost-estimate.md).
At default POC sizing (2× `Standard_D4s_v5` multi-session hosts, 1 TiB Premium FS, KV Standard) the
deployment runs **~USD $1,650–$2,100 / month**. Use the
[Azure pricing calculator template](docs/cost-estimate.md#pricing-calculator-template-url) for a per-region quote.

---

## 🔒 Security & compliance posture

The **production composition** (`environments/prod/`) ships these controls **on by default**:

| Domain | Control |
|---|---|
| Network | No public IPs on session hosts, Storage, Key Vault, AVD workspace, AI services, or AVD app group |
| Network | **Palo Alto VM-Series** as inspected egress NVA (single instance — for true active/active HA see [`docs/firewall-recommendations.md`](docs/firewall-recommendations.md)); forced-tunnel egress; service-tag bypass routes for AVD / Monitor / Storage / KV |
| Identity | **Entra ID only** — no AD DS, no Entra Domain Services |
| Identity | Conditional Access posture documented for the AVD enterprise app (out-of-band — not in Terraform) |
| Data | **Customer-managed keys (CMK)** for all disk + Storage encryption; KV with RBAC + PE + purge protection |
| Data | **Private endpoints** for Storage, Key Vault, AI Foundry/OpenAI, AI Search, AVD workspace feed |
| Compute | **EncryptionAtHost**, **Trusted Launch**, Secure Boot, vTPM on every session host; **multi-zone** placement |
| Backup | **Azure Backup** (Recovery Services Vault) covering session hosts + Azure Files (FSLogix profiles) |
| Policy | **MCSB initiative** assigned at subscription scope (Enforce mode in prod) + custom AI/AVD baseline (deny public IPs, require HTTPS storage, require UDR on subnets) |
| Threat | **Microsoft Defender for Cloud** plans: Servers P2, Storage, Key Vault, AI Services, Resource Manager |
| Threat | **Microsoft Sentinel** onboarded on the central LAW with recommended analytic rules |
| Observability | Central **Log Analytics Workspace**, diagnostic settings on every resource, VM Insights on every host, NSG flow logs + Traffic Analytics |

The **POC composition** (`environments/poc/`) ships a deliberately lighter posture (single-zone hosts,
audit-mode policy, no backup/Defender/Sentinel) so the first deployment is cheap and fast to
evaluate. Toggle each control on individually via `terraform.tfvars` to graduate toward prod, or
adopt `environments/prod/` directly.

Full controls inventory in [`docs/security.md`](docs/security.md). Tear-down guidance for either
composition is in [`docs/teardown.md`](docs/teardown.md).

---

## 🛠️ Contributing

PRs welcome. Read [`CONTRIBUTING.md`](CONTRIBUTING.md), then:

```bash
pre-commit install              # installs terraform fmt/validate/tflint hooks
terraform fmt -recursive
terraform validate              # run in each module + environment
```

See [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md) and the
[issue templates](.github/ISSUE_TEMPLATE/) for bug reports and feature requests.

---

## 📚 References

- Source design: **Azure AI POC Environment V2** (internal design reference)
- Upstream inspiration: <https://github.com/Azure/avdaccelerator> (`workload/terraform/greenfield/zerotrust`)
- Microsoft AVD safe URL list: <https://learn.microsoft.com/azure/virtual-desktop/safe-url-list>
- Cloud Adoption Framework — AVD: <https://learn.microsoft.com/azure/cloud-adoption-framework/scenarios/wvd/>
- Azure Landing Zones (ALZ) — when you outgrow this single-sub design: <https://github.com/Azure/ALZ-Terraform-accelerator>
- Microsoft Cloud Security Benchmark (MCSB): <https://learn.microsoft.com/security/benchmark/azure/>
- Azure AI Foundry private networking: <https://learn.microsoft.com/azure/ai-foundry/how-to/configure-private-link>

---

## 📄 Licence

MIT — see [`LICENSE`](LICENSE).
