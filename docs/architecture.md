# Architecture

## Design source

This implementation began as a realisation of an internal Azure POC design (V2) for an isolated
**AI workload subscription**, and has since been generalised into a reusable
**Azure AI Landing Zone** pattern with two compositions:

- `environments/poc/` — minimum-viable subscription for first deployment / customer demo
- `environments/prod/` — production-grade target state (Backup + Defender + Sentinel + AI Foundry + AI Search, AAD-only auth, multi-zone hosts, enforce-mode policy)

## Architecture decisions (ADRs in brief)

| # | Decision | Rationale |
|---|---|---|
| 1 | Hub-and-spoke topology in a **single dedicated subscription** | One subscription per landing zone instance; isolated from internal Dev/QA/Prod. |
| 2 | **East US** region by default | Latency to US user base; matches initial POC design. Region is parameterised — pick any region where Azure OpenAI is GA for your model selection. |
| 3 | CIDR `10.10.0.0/16` (POC) / `10.20.0.0/16` (prod) — Hub `/20`, Spoke `/18`, PE `/27` | Allocation from Networking team. Two non-overlapping ranges so both compositions can coexist in the same tenant. |
| 4 | **Palo Alto VM-Series BYOL** as the NGFW (vs Azure Firewall) | Customer standard; existing license entitlement; team familiarity. For true active/active HA see [`firewall-recommendations.md`](firewall-recommendations.md). |
| 5 | **Forced tunnelling** of session-host egress through PAN with explicit AVD/Monitor/KV/Storage **bypass routes** | Compliance + visibility; bypasses prevent AVD control-plane outages. |
| 6 | **Entra ID join only** for session hosts (no ADDS / no AADDS) | Verbatim from design; reduces blast radius; aligns with modern AVD pattern. |
| 7 | **Azure Files with Entra Kerberos** for FSLogix | Native zero-trust; matches identity model; no DC dependency. |
| 8 | **Customer-managed keys** for all disk + storage encryption | Compliance posture; KV-backed; CMK rotation policy enforceable. |
| 9 | **Private endpoints only** (no service endpoints, no public network access on data services) | Zero-trust data plane. Extends to AI Foundry / AI Search in prod. |
| 10 | **NAT Gateway** for AVD client/portal egress, IP whitelisted at M365 trusted network L3 | Design requirement; preserves identity-context-aware policies. |
| 11 | **Central Log Analytics workspace** in shared services subnet | Single pane of glass; cross-resource KQL; AVD Insights + Sentinel reuse it. |
| 12 | **Modular Terraform** (18 modules) rather than monolithic | Reuse across other landing zones; independent module CI; clearer ownership. |
| 13 | **AI services (Azure OpenAI + AI Search) private-endpoint only**, AAD-only auth, AOAI MI pre-wired with `Search Index Data Reader` on AI Search | Keyless on-your-data / RAG out of the box; no API keys to rotate or leak. |

## Logical architecture

```mermaid
flowchart TB
  subgraph OnPrem["On-prem & ER hub"]
    Corp["Corporate users"]
    ER["ExpressRoute"]
    ERHUB["ER Hub VNET"]
  end

  subgraph Azure["Azure — Landing Zone Subscription"]
    subgraph Hub["Hub VNET"]
      FW["Palo Alto VM-Series<br/>(single instance)"]
      SSRV["Shared Svcs subnet<br/>LAW · AMA"]
      GW["GatewaySubnet<br/>(future)"]
    end
    subgraph Spoke["Spoke VNET"]
      AVD["AVD subnet"]
      OPM["OPM subnet"]
      PE["PE subnet"]
    end
    NAT["NAT Gateway<br/>(AVD client egress)"]
    KV["Key Vault + PE"]
    SA["Azure Files + PE<br/>(FSLogix)"]
    AVDPlane["AVD Service Objects<br/>Workspace · HostPool · DAG · Scaling"]
    POL["Azure Policy<br/>MCSB + custom"]
    PDNS["Private DNS zones<br/>privatelink.*"]
    FLOW["NSG Flow Logs<br/>+ Traffic Analytics"]
    RSV["Recovery Services Vault<br/>(prod)"]
    DEF["Defender for Cloud<br/>(prod, sub-scope)"]
    SENT["Microsoft Sentinel<br/>(prod, on LAW)"]
    AOAI["Azure OpenAI<br/>+ PE (prod)"]
    SRCH["Azure AI Search<br/>+ PE (prod)"]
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
  PE --- AOAI
  PE --- SRCH
  PDNS -. "resolves<br/>privatelink.*" .-> PE
  AOAI -. "AAD: Search Index Data Reader" .-> SRCH
  AVD -.diag.-> SSRV
  SA -.diag.-> SSRV
  KV -.diag.-> SSRV
  FW -.diag.-> SSRV
  AOAI -.diag.-> SSRV
  SRCH -.diag.-> SSRV
  FLOW -. "NSG logs" .-> SSRV
  POL -. assign .-> Spoke
  RSV -. protects .-> AVD
  RSV -. protects .-> SA
  DEF -. monitors .-> Azure
  SENT -. ingests .-> SSRV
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
 │  monitoring  (LAW + Action Group)   │   │
 └──┬─────────┬────────────────┬───────┘   │
    │         │                │           │
    ▼         ▼                ▼           │
 ┌──────┐  ┌────────┐    ┌──────────┐      │
 │flow- │  │sentinel│    │ defender │      │
 │ logs │  │ (prod) │    │  (prod)  │      │
 └──────┘  └────────┘    └──────────┘      │
                                           │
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

 ┌──────────────┐  ┌──────────────┐  ┌──────────────┐
 │   policy     │  │   backup     │  │  ai-foundry  │
 │ (sub scope)  │  │   (prod)     │  │   (prod)     │
 └──────────────┘  └──────────────┘  └──────┬───────┘
                                            │ Search Index Data Reader
                                            ▼
                                     ┌──────────────┐
                                     │  ai-search   │
                                     │   (prod)     │
                                     └──────────────┘
```

## Network flows

### 1. AVD user → session host

```
User → Internet → AVD Gateway (microsoft.com) → AVD Broker
         → reverse-connect via NAT GW PIP → session host (10.x.64.x)
```
No inbound port is opened on the session host; AVD uses reverse-connect.

### 2. Session host → Internet (general browsing)

```
Session host → UDR 0.0.0.0/0 → Palo Alto → URL filtering/inspection → Internet
```

### 3. Session host → AVD control plane / Monitor / Storage / KV / AI services

```
Session host → UDR service-tag bypass → Microsoft backbone (no NGFW)
                                     → private endpoint in spoke (Storage/KV/AOAI/Search)
```
This bypass is **mandatory** — without it AVD agent registration, Insights ingestion, FSLogix mount, KV secret fetch, and AOAI calls all fail.

### 4. Session host → on-prem

```
Session host → UDR onprem-CIDR → Palo Alto → Hub → ER Hub → ER → on-prem
```

### 5. AI inference / RAG flow (prod)

```
Session host (Python/.NET/PowerShell, AAD token)
       → privatelink.openai.azure.com → AOAI
                                          │ on-your-data
                                          ▼
                                   privatelink.search.windows.net → AI Search
                                   (AOAI MI auths via Search Index Data Reader)
```
See [`ai-workloads.md`](ai-workloads.md) for code samples.

## Data flow & sensitive data residency

| Data type | Where stored | Encryption | Network |
|---|---|---|---|
| User FSLogix profiles | Azure Files Premium share | Microsoft-managed (Storage) + CMK option | PE only |
| Session host OS disks | Managed disks (Premium SSD) | CMK via DES + EncryptionAtHost | n/a (host-local) |
| Secrets (PAN authcode, admin pw) | Key Vault (Standard/Premium) | KV HSM-backed when Premium | PE only |
| AVD diagnostic logs | Log Analytics Workspace | Microsoft-managed | Public endpoint (workspace) — restricted via WS-AAD-only auth + IP query controls |
| Sentinel incidents / hunting tables | Same LAW | Microsoft-managed (CMK option future) | Same as LAW |
| AI prompts + completions (prod) | Azure OpenAI ephemeral processing | Microsoft-managed (CMK option via module input) | PE only |
| AI Search indexes (prod) | Azure AI Search storage | Microsoft-managed (CMK option future) | PE only |
| Backup recovery points (prod) | Recovery Services Vault | Microsoft-managed | Vault-managed |
| Terraform state | Storage Account (bootstrap RG) | Microsoft-managed + customer-controlled key option | Public endpoint with IP allowlist |

## Failure & recovery posture

| Resource | RPO | RTO | Recovery method |
|---|---|---|---|
| Session hosts | n/a (FSLogix profile holds state) | Replace VM ~15 min | `terraform apply` or AVD Session Host Replacer; prod additionally has daily VM backup via RSV |
| FSLogix Azure Files | Soft-delete 14 days + share snapshots; prod adds daily Azure Files backup (RPO 24h) | minutes | Soft-delete restore, snapshot mount, or `Restore-AzRecoveryServicesBackupItem` |
| Key Vault | Soft-deleted 90 days, purge-protected | minutes | `az keyvault recover` |
| LAW | 30d (POC) / 365d (prod) retention | n/a | Re-ingestion not possible — sized for compliance lookback |
| AI Foundry / OpenAI account | Soft-delete 48h | minutes | `az cognitiveservices account recover` |
| Recovery Services Vault | Vault soft-delete (default 14d on the vault itself) | n/a | Restore from secondary region (cross-region restore enabled in prod) |
| Terraform state | Blob versioning 30 days | minutes | `az storage blob restore` |

See [`teardown.md`](teardown.md) for the inverse — how to safely `terraform destroy` given the
soft-delete posture above.

DR to a second region (e.g. Central US) is **out of LZ-template scope** but the modules are
region-agnostic — a second composition pinned to a different region is the recommended approach.

## What is intentionally NOT in scope (in this repo)

- Domain Controllers / ADDS / AADDS
- Azure Bastion (use jumpbox in shared services subnet if needed)
- Azure Firewall as the standard NGFW (Palo Alto is the customer standard — but see [`firewall-recommendations.md`](firewall-recommendations.md) for HA discussion)
- ExpressRoute provisioning (consumed from a pre-existing ER hub)
- AVD personal pools (multi-session only)
- Application Gateway / WAF (no inbound web apps in scope)
- Multi-region active/active (build a second composition in a second region instead)
- Multi-subscription ALZ management groups (use [Azure/ALZ-Terraform-accelerator](https://github.com/Azure/ALZ-Terraform-accelerator) for that layer)

