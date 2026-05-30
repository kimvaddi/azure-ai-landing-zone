# 📋 Assumptions baked into this deployment

> **Read this BEFORE you run `terraform apply`.** These are design decisions and defaults
> we made so the POC works out-of-the-box. If any one of them doesn't match your
> environment or your security posture, override the corresponding variable or stop and
> open a discussion before applying.
>
> _Companion docs:_
> [`prerequisites.md`](prerequisites.md) — things **you must do** before deploying.
> [`architecture.md`](architecture.md) — the deep-dive on **what** gets built.
> This doc — **why** it's built the way it is, and what you'd need to change.

---

## 1. Scope & topology

| # | Assumption | Why we picked this | How to override |
|---|---|---|---|
| 1.1 | **Single Azure subscription**, single tenant. | POC blast-radius containment. | Split into multiple `environments/` folders, each with its own backend + state. |
| 1.2 | **Single region** — default `eastus`. No second region. No paired-region DR. | POC. | Change `location` + `location_short` + `region_service_tag_suffix` together (all three must match). Add a second `environments/<region>/` for a DR pair. |
| 1.3 | **Hub-and-spoke** with one hub VNET and one spoke VNET — no Virtual WAN, no Azure Firewall, no Network Manager. | Matches existing existing PAN-in-Azure pattern. | Out-of-scope for this repo. Use Azure Landing Zones (ALZ) for a multi-region / VWAN topology. |
| 1.4 | **Peering to an existing ER hub VNET is _optional_** (`er_hub_vnet_id = null` skips it). | Repo must deploy standalone for testing. | Provide all four `er_hub_*` variables to wire on-prem reach. |
| 1.5 | **No ER/VPN gateway** is deployed by this repo. `GatewaySubnet` is reserved in the hub for a future gateway. | The landing zone reaches on-prem via the existing ER hub's existing ER circuit. | Deploy `azurerm_virtual_network_gateway` manually into the reserved `GatewaySubnet` post-apply. |
| 1.6 | **One AVD pool** with one session-host subnet (`10.10.64.0/24`). No multi-pod / AZ split. | POC sizing. | Add more spoke subnets and a second pool by extending `modules/avd-workload` and `modules/session-hosts`. |
| 1.7 | **CIDR `10.10.0.0/16`** is assumed free and non-overlapping with on-prem, the ER hub, and other Azure subscriptions. | Reserved with Networking team. | Change `hub_vnet_cidr` / `spoke_vnet_cidr` + all the `*_subnet_cidrs` together. |

---

## 2. Identity

| # | Assumption | Why we picked this | How to override |
|---|---|---|---|
| 2.1 | **Entra ID join** for session hosts. **No AD DS, no Entra Domain Services.** | Simplifies POC, avoids domain controllers. | Out-of-scope. Switch to hybrid-join requires AD DS connectivity over the spoke and major changes to `modules/session-hosts`. |
| 2.2 | **FSLogix uses Entra Kerberos** for SMB to Azure Files (no Active Directory). | Consequence of 2.1. | Requires GA tenant feature flag. If not available, deploy AD DS into the hub and switch to AD-joined storage. |
| 2.3 | **No Group Policy.** Hardening is via marketplace image baseline only. Intune assumed available for ongoing config. | No domain controllers. | Configure Intune device policies separately. Repo does **not** create them. |
| 2.4 | Two **Entra security groups** (`AVD-Users`, `AVD-Admins`) **must exist** before apply, and their object IDs go in `terraform.tfvars`. | RBAC needs the IDs at plan time. | Create them via `az ad group create` (see `docs/prerequisites.md` §1). |
| 2.5 | Deployer needs **Owner** RBAC on the target subscription. Contributor alone is not enough. | Creates RBAC role assignments, Disk Encryption Sets, and subscription-scope policy assignments. | Run as an SP with Owner. Do **not** loosen the model. |
| 2.6 | **MFA must be disabled** for the deployment principal, OR you use a service principal / federated identity. | Interactive MFA breaks AAD writes in CLI/Terraform. | Use an SP with a client secret or OIDC federation from GitHub Actions / ADO. |
| 2.7 | The **"Azure Virtual Desktop" enterprise app** is already provisioned in the tenant, and you've captured its object ID into `avd_enterprise_app_object_id`. | Required for the RBAC grant on the session-host RG. | Run `./scripts/get-avd-sp-objectid.sh` once per tenant. |

---

## 3. Compute & image

| # | Assumption | Why we picked this | How to override |
|---|---|---|---|
| 3.1 | **Default image = Win11 23H2 multi-session + Microsoft 365 Apps** from the marketplace. | Fastest path to a working session host. | Build a custom image with `Azure/avdaccelerator/workload/terraform/customimage`, set `rdsh_custom_image_id` to the gallery version ID. |
| 3.2 | **2 session hosts** of size `Standard_D4s_v5`. Sized for ~5–10 simultaneous POC users. **Not** a production sizing. | POC. | `rdsh_count`, `rdsh_vm_size`. Production sizing needs a separate capacity exercise. |
| 3.3 | **Trusted Launch + EncryptionAtHost + Customer-Managed-Key (CMK) disks** are enabled on session hosts. | Defense-in-depth, regulatory alignment. | Requires `EncryptionAtHost` feature **registered** at the subscription level (15+ min). Cannot use VM sizes that don't support TL/EaH (older Av2/Dv2 etc). |
| 3.4 | **No backup of session hosts.** They are treated as cattle — destroy and re-create. | Profiles live on FSLogix; OS is ephemeral. | Add Azure Backup separately if you need OS-disk recovery. |

---

## 4. Storage & FSLogix profiles

| # | Assumption | Why we picked this | How to override |
|---|---|---|---|
| 4.1 | **Azure Files _Premium_** tier for FSLogix shares. Not Standard, not NetApp. | Latency for FSLogix. | Standard works but adds ~30–50 ms profile-load latency. Set tier in `modules/avd-storage`. |
| 4.2 | **Premium minimum provisioned size = 100 GiB**, so the floor is ~$15/month per share even with zero users. | Azure Files Premium pricing model. | Use Standard for ultra-low usage POCs. |
| 4.3 | The storage-account name template is `st<prefix><env><eus>fsl<rand>` (max 24 chars total). | Azure naming rule. | `prefix` ≤ 4 chars, lowercase alphanumeric only. Uppercase or symbols break the deploy. |
| 4.4 | **No backup of FSLogix profiles.** Destroying the storage account = user profiles gone. | POC. | Add an Azure Files snapshot policy or Backup Vault before going to pilot. |
| 4.5 | **One profile share per pool.** No separate `O365 Container` split. | Simplifies layout. | Add a second share in `modules/avd-storage` if you split Office cache. |

---

## 5. Networking

| # | Assumption | Why we picked this | How to override |
|---|---|---|---|
| 5.1 | **UDR `0.0.0.0/0` → Palo Alto trust IP** on AVD subnet, with **service-tag bypasses** for `WindowsVirtualDesktop`, `AzureMonitor`, `Storage.<region>`, `AzureActiveDirectory`. | Avoids hairpinning AVD plane / AAD auth / monitoring through the firewall. | Edit `modules/network-spoke/main.tf` UDR rules. |
| 5.2 | `region_service_tag_suffix` **MUST exactly match the region** you deploy to (e.g. `EastUS`, `EastUS2`, `WestEurope`). | Service-tag names are case-sensitive and not derived from `location`. | Set it together with `location` whenever you change region. |
| 5.3 | **NAT Gateway is enabled** by default for AVD client egress (so client traffic does NOT traverse Palo Alto). | Avoids saturating PAN with AVD reverse-connect traffic. | `enable_nat_gateway = false` to disable. |
| 5.4 | **Single NAT GW + single Public IP** = ~64K simultaneous SNAT flows max. Fine for ≤ 1,000 users. | POC. | Add more PIPs to the NAT GW or move to a Standard LB with outbound rules. |
| 5.5 | **Private DNS zones** (`privatelink.file.core.windows.net`, `privatelink.vaultcore.azure.net`, `privatelink.wvd.microsoft.com`) are created **in the spoke RG** and linked to the spoke VNET. | POC. | If your org already runs a **central** PDNS hub (DINE policy etc), set `enable_private_dns_zones = false` and let the central policy do the linking — otherwise you get duplicate-zone conflicts. |
| 5.6 | NSGs default to **deny-all** with minimal explicit allows (AVD service tags, intra-spoke, mgmt CIDRs only). | Least privilege. | Loosen by editing `modules/network-hub` / `modules/network-spoke` NSG rules. |

---

## 6. Palo Alto VM-Series

| # | Assumption | Why we picked this | How to override |
|---|---|---|---|
| 6.1 | **BYOL** licensing — not PAYG. You supply the auth code. | Aligns with enterprise license agreement. | Switch to `vmseries-flex / bundle1` / `bundle2` (PAYG). Edit `modules/palo-alto-nva`. |
| 6.2 | **Single VM, no HA pair, in both POC _and_ prod compositions.** The firewall is a **single point of failure** for east-west / north-south traffic. | PAN-OS active/active behind ILB has well-documented asymmetric-flow issues and needs custom session-sync — operationally complex enough that we recommend a different product for true HA. | For true active/active HA, switch to **Azure Firewall Premium** — see [`firewall-recommendations.md`](firewall-recommendations.md). |
| 6.3 | **`Standard_DS3_v2`** = the minimum size supported by VM-Series (POC default). Will throttle at sustained >1 Gbps. | POC. | Prod composition defaults to `Standard_D8_v5`. Override `palo_alto_vm_size` for higher throughput. |
| 6.4 | The `Microsoft.OperationalInsights` marketplace agreement for `paloaltonetworks / vmseries-flex / byol` is **NOT yet accepted** on the sub. We accept it on your behalf. | First-time deploys need it accepted. | If already accepted (e.g. the POC composition accepted it and you're now applying the prod composition into the same sub), set `palo_alto_accept_marketplace_agreement = false` in the second composition to avoid cross-state ownership. The acceptance is subscription-scope and only needs to be owned by one state. |
| 6.5 | **Terraform builds the VM only — it does NOT push initial PAN-OS config** (zones, rules, NAT, security profiles). | Out of Terraform scope. | After apply, SSH/HTTPS into the management IP and apply your Panorama template or local config. |

---

## 7. Secrets & bootstrap state

| # | Assumption | Why we picked this | How to override |
|---|---|---|---|
| 7.1 | A **bootstrap Key Vault** (separate from the workload KV) exists **before** `terraform plan`. | Plan reads 3 secrets from it. | `pwsh scripts/bootstrap-backend.ps1` creates it. |
| 7.2 | **Three KV secrets are pre-seeded** with these exact names: `panw-authcode`, `panw-admin-password`, `sh-admin-password`. | Plan reads them via `data "azurerm_key_vault_secret"`. Plan fails if any is missing. | Override the names via `palo_alto_authcode_kv_secret_name`, `palo_alto_admin_password_kv_secret_name`, `session_host_admin_password_kv_secret_name`. |
| 7.3 | The **deployer's egress IP is in the bootstrap KV's `network_acls`** (or trusted-service bypass is on). | Required to read the secrets during plan. | Add your IP / build agent IP to the bootstrap KV ACL, or run from an Azure VM with trusted-service exception. |
| 7.4 | Terraform remote state lives in the **same bootstrap storage account** that `bootstrap-backend.ps1` creates. | Self-bootstrapping. | Point `backend.hcl` at any existing storage account if your org has a central state store. |

---

## 8. Monitoring, alerting, policy

| # | Assumption | Why we picked this | How to override |
|---|---|---|---|
| 8.1 | **One central Log Analytics Workspace** for all diag logs (no per-workload split). | Simplicity. | Provision more LAWs and rewire `log_analytics_workspace_id` per module. |
| 8.2 | LAW retention = **90 days**; daily ingestion cap = **5 GB**. Estimated cost ~$10–15/mo. | POC bounds runaway cost. | `law_retention_days`, `law_daily_quota_gb`. Production: ≥1 yr retention, no cap. |
| 8.3 | **Microsoft Sentinel is OFF in the POC composition** (`enable_sentinel = false`). The **prod composition** onboards Sentinel onto the central LAW by default and ships starter analytic rules + 4 data connectors (MDE / Entra / Defender for Cloud / TI). | POC keeps cost low; prod treats Sentinel as baseline. | POC: flip `enable_sentinel = true` in `environments/poc/terraform.tfvars` — but be aware POC's `monitoring` module owns the legacy onboarding solution. Prod hardcodes `enable_security_insights = false` on monitoring and lets the `sentinel` module own the modern onboarding. |
| 8.4 | **Application Insights is NOT deployed.** | No application code in scope. | Add separately if you instrument an app. |
| 8.5 | **Microsoft Defender for Cloud** is OFF in the POC composition (`environments/poc/` does not use the `defender` module). The **prod composition** (`environments/prod/`) enables Defender plans at sub-scope by default (Servers P2, Storage, KV, ARM, CSPM, AI Services + MDE integration). | Each Defender plan is a subscription-scoped paid SKU — POC defers cost; prod treats it as baseline posture. | POC: enable post-deploy at sub/MG scope outside this repo, or add the `defender` module. Prod: flip individual `defender_enable_*` vars to `false` to cost-tune. |
| 8.6 | Azure Policy assignments default to **`enforcementMode = "DoNotEnforce"`** (audit-only). | Avoid breaking running workloads on first deploy. | Set `policy_enforcement_mode = "Default"` after compliance review. |
| 8.7 | Policy is assigned at **subscription scope** — it touches every RG in the sub, not just AVD. | Catches drift in adjacent resource groups. | Assign at RG scope instead by editing `modules/policy/main.tf`. Be aware adjacent RGs lose the guardrails. |
| 8.8 | We assume **no conflicting Initiative is already assigned** at MG or sub scope. | Avoids duplicate evaluation. | Inspect with `az policy assignment list --scope /subscriptions/<id>` before applying. |

---

## 9. Naming, tagging, conventions

| # | Assumption | Why we picked this | How to override |
|---|---|---|---|
| 9.1 | Naming pattern is `<type>-<prefix>-<env>-<region_short>[-<rand>]` (KV/SA add a 4-char random suffix to avoid global collisions). | Aligns with CAF naming. | Refactor `locals` blocks in `environments/poc/main.tf` and modules — non-trivial. |
| 9.2 | `prefix` is **lowercase alphanumeric, ≤ 4 chars**. KV/storage names break otherwise. | Azure naming constraints (24-char cap, no special chars on storage). | Stay within the constraint. There is **no validation block** enforcing it yet — bad input fails the apply, not the plan. |
| 9.3 | All resources get a base set of tags (`Environment`, `Region`) merged with `var.common_tags`. **Policy resources do NOT carry tags** (Azure Policy resources don't accept the `tags` argument). | Azure platform limitation. | n/a — accepted reality. |

---

## 10. Out of scope for the POC composition (the things `environments/poc/` deliberately does NOT do)

These are intentionally NOT in `environments/poc/`. Most are in `environments/prod/` — adopt
prod or selectively add the relevant modules to your own composition.

- ❌ **Backup / Recovery Services Vault** for session hosts or FSLogix. → _Shipped in prod via `modules/backup`._
- ❌ **Defender for Cloud** plan enablement. → _Shipped in prod via `modules/defender` (Servers P2, Storage, KV, ARM, CSPM, AI Services)._
- ❌ **Microsoft Sentinel** onboarding + analytic rules + connectors. → _Shipped in prod via `modules/sentinel`._
- ❌ **Azure OpenAI / AI Foundry** + private endpoint + model deployments. → _Shipped in prod via `modules/ai-foundry`._
- ❌ **Azure AI Search** + private endpoint, with AOAI MI pre-wired for RAG. → _Shipped in prod via `modules/ai-search`._
- ❌ CI/CD pipeline — GitHub Actions workflow files in `.github/workflows/` are templates; you must wire your own OIDC federation and approval gates.
- ❌ Intune device policy or app deployment for the session hosts.
- ❌ AVD app group **applications** (we deploy the desktop application group, not per-app RemoteApps).
- ❌ Image hardening — relies on the marketplace baseline. Bring your own custom image for STIG/CIS hardening.
- ❌ A second region or DR pair. (Modules are region-agnostic — build a second composition in another region.)
- ❌ Cost-management budgets / alerts on the subscription.
- ❌ DDoS Network Protection on public IPs (standard infra DDoS only — costs ~$3K/mo to enable Network plan).

---

## 11. Production overrides — what `environments/prod/` changes vs `environments/poc/`

The prod composition is intended as a credible production starting point. It re-uses the same
modules, but composes more of them and flips defaults to a production posture. Key deltas
(see `environments/prod/variables.tf` for the full list):

| Domain | POC default | Prod default | Notes |
|---|---|---|---|
| CIDR | `10.10.0.0/16` | `10.20.0.0/16` | Non-overlapping so both can coexist in the same tenant peered to the same ER hub. |
| Session hosts | 2 hosts, no zones | 4 hosts spread across zones `["1","2","3"]` | Tolerates a single-AZ outage. |
| Policy | `DoNotEnforce` (audit) | `Default` (enforce) | Run POC first to find non-compliant adjacent resources. |
| LAW retention | 90 days | 365 days | Adjust per compliance lookback requirement. |
| LAW daily cap | 5 GB | -1 (no cap) | Don't lose security signal to a cap. |
| Key Vault SKU | `standard` | `premium` (HSM-backed) | Premium needed for FIPS 140-2 L3 / HYOK paths. |
| Defender for Cloud | Not deployed | Servers P2, Storage, KV, ARM, CSPM, AI Services + MDE integration ON | Each is subscription-scope paid. |
| Sentinel | OFF | ON, with 4 connectors + 2 starter analytic rules | Monitoring module's `enable_security_insights` is forced to `false` in prod so the sentinel module owns onboarding (no dual-write). |
| Backup | Not deployed | RSV + daily VM backup + daily FSLogix file-share backup | File-share registration is wired in prod main.tf with a 60s RBAC-propagation wait. |
| AI Foundry (Azure OpenAI) | Not deployed | Standard S0, PE-only, AAD-only auth, `gpt-4o` + `text-embedding-3-large` deployments | Override `model_deployments` for your model mix. |
| AI Search | Not deployed | Standard SKU, 3 replicas, PE-only, AAD-only auth, semantic search free tier | AOAI MI granted `Search Index Data Reader` for keyless on-your-data RAG. |
| Marketplace agreement | Accepts PANW marketplace agreement | `accept_marketplace_agreement = true` — but **set to `false` if POC already accepted it in the same sub** | The agreement is subscription-scope and must only be owned by one state. See assumption 6.4 above. |
| Provider features | KV: soft-delete safe | + RSV: `vm_backup_stop_protection_and_retain_data_on_destroy = true`, `purge_protected_items_from_vault_on_destroy = false`; Cognitive: `purge_soft_delete_on_destroy = false` | Default-safe — see `docs/teardown.md` for the destroy ritual. |

When promoting an existing POC to prod, the recommended approach is to build a fresh prod
composition in parallel (different RGs / different CIDR), validate, cut over user groups via
DNS or Entra group membership, then destroy POC. Do **not** try to mutate the POC state into
the prod posture in place — too many resources have replace-on-change attributes.

---

_Last updated when this doc was written. Re-validate after any change to topology or
identity defaults._
