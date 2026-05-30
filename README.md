# <your-org> Azure Virtual Desktop – POC Landing Zone (Terraform)

[![Terraform](https://img.shields.io/badge/Terraform-%E2%89%A51.6-7B42BC?logo=terraform)](https://www.terraform.io/)
[![Azure](https://img.shields.io/badge/Azure-Provider%20%E2%89%A53.100-0078D4?logo=microsoftazure)](https://registry.terraform.io/providers/hashicorp/azurerm/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![CI](https://github.com/<your-org>/avd-poc/actions/workflows/terraform-validate.yml/badge.svg)](.github/workflows/terraform-validate.yml)

End-to-end, opinionated Terraform implementation of the **<your-org> Azure POC Environment V2** design:
a hub-and-spoke landing zone hosting Microsoft Entra ID–joined Azure Virtual Desktop (AVD) session hosts, fronted
by a Palo Alto VM-Series NGFW, with private-endpoint-only data services, customer-managed key encryption, central
Log Analytics, diagnostic settings on every supporting resource, Azure Files (Kerberos) for FSLogix, and Azure Policy
enforcement of organisational guardrails.

This repository is intentionally **modular** so other <your-org> teams (and the broader community) can adopt
individual building blocks — for example the Palo Alto NVA pattern or the AVD zero-trust workload — without
swallowing the whole landing zone.

---

## ✨ What this repo deploys

> The diagram below renders on GitHub. If you're reading this in a plain-text
> viewer, expand the **ASCII fallback** at the bottom of this section.

```mermaid
flowchart TB
    %% --- on-prem / ERHUB ---
    subgraph OnPrem["🏢 On-prem &amp; ERHUB (existing)"]
        Corp["Corporate users<br/>(Entra ID joined)"]
        ER["ExpressRoute"]
        ERHUB["ERHUB<br/>Hub VNET"]
    end

    %% --- azure poc sub ---
    subgraph Azure["☁️ POC Subscription — East US"]

        subgraph Hub["🛡️ Hub VNET — 10.20.0.0/20"]
            FW["pan-vm-01<br/>Palo Alto VM-Series NGFW<br/>10.20.0.10"]
            SSRV["Shared services subnet<br/>(jumpbox / AMA / LAW agents)"]
            GW["GatewaySubnet<br/>(future ER/VPN)"]
        end

        subgraph Spoke["🖥️ Spoke VNET — 10.20.64.0/18"]
            AVD["AVD subnet<br/>10.20.64.0/24"]
            OPM["OPM subnet<br/>10.20.65.0/24"]
            PE["PE subnet<br/>10.20.66.0/27"]
        end

        NAT["NAT Gateway<br/>(AVD client egress)"]
        KV["🔐 Key Vault<br/>+ Private Endpoint"]
        SA["💾 Azure Files (FSLogix)<br/>Entra Kerberos + Private Endpoint"]
        AVDP["🖱️ AVD Plane<br/>Workspace · HostPool · DAG · Scaling"]
        SH["Session Hosts<br/>(CMK disks · EncryptionAtHost · TrustedLaunch)"]
        POL["📜 Azure Policy<br/>(assigned to spoke RG)"]
        LAW["📊 Log Analytics Workspace<br/>(central, diag-everywhere)"]
        PDNS["Private DNS zones<br/>privatelink.*"]
    end

    %% --- flows ---
    Corp -->|HTTPS / AVD client| AVDP
    AVDP --> SH
    SH --- AVD
    NAT --- AVD

    ER --- ERHUB
    ERHUB <-->|peering w/ GW transit| Hub
    Hub  <-->|peering| Spoke

    AVD -->|UDR 0/0 with bypasses| FW
    AVD -->|via PE subnet| PE
    PE --- KV
    PE --- SA
    PDNS -.resolves.-> PE

    %% --- diag flows ---
    AVD -.diag.-> LAW
    SA  -.diag.-> LAW
    KV  -.diag.-> LAW
    FW  -.diag.-> LAW
    SH  -.diag.-> LAW
    POL -.assign.-> Spoke

    classDef hub    fill:#fff4e6,stroke:#d97706,stroke-width:1px;
    classDef spoke  fill:#eff6ff,stroke:#2563eb,stroke-width:1px;
    classDef onprem fill:#f3f4f6,stroke:#4b5563,stroke-width:1px;
    class Hub hub;
    class Spoke spoke;
    class OnPrem onprem;
```

See [`docs/architecture.md`](docs/architecture.md) for the deep-dive,
[`docs/networking.md`](docs/networking.md) for the IP / UDR / NSG plan, and
[`docs/components.md`](docs/components.md) for the full bill of materials.
Standalone Mermaid source: [`docs/diagrams/architecture.mmd`](docs/diagrams/architecture.mmd).

> ⚠️ **Before you deploy: read [`docs/assumptions.md`](docs/assumptions.md).**
> 30+ design decisions are baked into the defaults (Entra-only join, single-region,
> single-NVA, audit-mode policy, no backup, etc). If any one of them is wrong for
> your environment, change the variable before applying — not after.

<details>
<summary>ASCII fallback (for terminal/plain-text viewers)</summary>

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│  POC Subscription (East US)                                                     │
│                                                                                 │
│  ┌── Hub VNET (10.20.0.0/20) ──────────────────────────────────────────────┐   │
│  │   • Palo Alto VM-Series NGFW (BYOL) — pan-vm-01 @ 10.20.0.10              │   │
│  │   • Shared services subnet (jumpbox, AMA, central LAW)                    │   │
│  │   • Gateway subnet (future ER/VPN)                                        │   │
│  └───────────────────────────────────────────────────────────────────────────┘   │
│                  │ peering (gateway transit)                                     │
│                  ▼                                                               │
│  ┌── Spoke VNET (10.20.64.0/18) ───────────────────────────────────────────┐   │
│  │   • AVD subnet 10.20.64.0/24   — Entra-ID joined session hosts          │   │
│  │   • OPM subnet 10.20.65.0/24   — on-prem service mocks                  │   │
│  │   • PE  subnet 10.20.66.0/27   — Storage + Key Vault private endpoints  │   │
│  │   • UDR forces 0/0 → pan-vm-01 (with AVD/Monitor/KV/Storage bypasses)     │   │
│  │   • NSGs hardened (deny-all default + minimal allows)                    │   │
│  └───────────────────────────────────────────────────────────────────────────┘   │
│                                                                                 │
│  Workload layer (AVD):  Host pool · Workspace · DAG · Scaling plan ·            │
│                          Azure Files (Entra Kerberos) + PE · Key Vault + PE ·   │
│                          Session hosts (CMK disks, EncryptionAtHost, TLaunch)   │
│                                                                                 │
│  Operations:   Central Log Analytics Workspace · Diagnostic settings on every   │
│                resource · Azure Policy assignments · NAT GW for AVD client      │
│                egress · Private DNS zones for privatelink.*                     │
└─────────────────────────────────────────────────────────────────────────────────┘
        ▲ peering (no GW transit) to ERHUB ER hub for on-prem connectivity
```

</details>

---

## 🚀 Quick start

```bash
# 1. Clone
git clone https://github.com/<your-org>/avd-poc.git
cd avd-poc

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
| ERHUB ER-hub VNET ID (peering target) | `ERHUB_vnet_id` | From the existing ER hub; resource ID |
| Custom AVD image (Compute Gallery) | `image_id` | Run `workload/terraform/customimage` from upstream avdaccelerator first |
| On-prem CIDR ranges (for UDRs / NSGs) | `onprem_cidrs` | From <your-org> Networking team |
| DNS suffix for AVD workspace feed | `avd_public_dns_zone` | A <your-org>-owned subdomain (not `poc.eus.com`) |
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
│   ├── peering/                   ← Hub↔Spoke and Hub↔ERHUB peering
│   ├── palo-alto-nva/             ← pan-vm-01 BYOL Palo Alto VM-Series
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

## 🔒 Security highlights

- **No public IPs** on session hosts, Storage, Key Vault, AVD workspace, or AVD app group.
- **Forced tunnelling** of all session-host egress through Palo Alto pan-vm-01 — with explicit
  service-tag bypass routes for AVD control plane, Azure Monitor, Storage, and Key Vault.
- **Customer-managed keys** (CMK) for all disk encryption + Storage encryption.
- **EncryptionAtHost**, Trusted Launch, Secure Boot, vTPM on every session host.
- **Entra ID only** identity model — no domain controllers in scope.
- **Private endpoints** for Storage, Key Vault, and (optionally) the AVD workspace feed.
- **Azure Policy** assignments deny public IPs on VMs, require UDR on every subnet, and
  enforce HTTPS-only on storage. See [`modules/policy/`](modules/policy/).
- **Conditional Access** posture documented for the AVD enterprise app (out-of-band; not Terraformed).

Full controls inventory in [`docs/security.md`](docs/security.md).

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

- Source design: **Azure POC Environment V2** (<your-org> internal, October 2025)
- Upstream inspiration: <https://github.com/Azure/avdaccelerator> (`workload/terraform/greenfield/zerotrust`)
- Microsoft AVD safe URL list: <https://learn.microsoft.com/azure/virtual-desktop/safe-url-list>
- Cloud Adoption Framework — AVD: <https://learn.microsoft.com/azure/cloud-adoption-framework/scenarios/wvd/>

---

## 📄 Licence

MIT — see [`LICENSE`](LICENSE).
