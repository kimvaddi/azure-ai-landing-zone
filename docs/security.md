# Security Controls Inventory

This page enumerates the security controls implemented by this repo and maps them to common
control frameworks. Where a control is **out of repo scope**, it's flagged with the
recommended owner.

## Identity

| Control | Implementation | Owner |
|---|---|---|
| Workload identity for deployments | Use SP or managed identity with Owner on POC sub; MFA-exempt for non-interactive | Cloud Platform |
| Just-in-time admin access | Entra PIM on AVD-Admins group | Identity team (out of scope) |
| Conditional Access for AVD app | Require compliant device + trusted location (NAT GW IP) | Identity team (out of scope) |
| RBAC least-privilege | Module `avd-workload`, `avd-storage`, `key-vault` use scoped role assignments — no `Owner` grants | Repo |
| Service principal / MI credentials | Managed identities preferred; no SP secrets in code | Repo |

## Network

| Control | Implementation |
|---|---|
| Hub-and-spoke segmentation | `network-hub` + `network-spoke` modules |
| Forced tunnelling all spoke egress | UDR `0.0.0.0/0 → pan-vm-01` |
| Service-tag bypasses for Azure control planes | UDR routes in `network-spoke` |
| NSG default deny | Every subnet's NSG has explicit `Deny *` at priority 4000 |
| No public IPs on workload | Verified by Azure Policy `deny-public-ip-on-nic` |
| Private endpoints for data services | KV, Storage; Private DNS zones linked |
| ExpressRoute path | Via ER-hub peering with GW transit |
| DDoS Network Protection | Out of POC scope (subscription-level cost ~$3k/mo) — recommend in prod |

## Data protection

| Control | Implementation |
|---|---|
| Encryption at rest (compute) | EncryptionAtHost + CMK via `key-vault` DES |
| Encryption at rest (storage) | CMK via Storage CMK key |
| Encryption in transit | HTTPS-only on storage (Azure Policy), TLS 1.2 minimum on all data services |
| Key rotation | Auto-rotation policy on CMKs (90 days) — set via KV key rotation policy |
| Customer-controlled key lifecycle | Keys in KV with soft-delete + purge-protection |
| Secrets management | All secrets in KV; pulled at apply time via `data` lookups; never in tfvars |
| State file protection | Stored in Storage Account with versioning, soft-delete, RBAC-restricted |

## Compute hardening

| Control | Implementation |
|---|---|
| Trusted Launch (Gen2 + Secure Boot + vTPM) | `session-hosts` module sets `security_type = "TrustedLaunch"`, `secure_boot_enabled = true`, `vtpm_enabled = true` |
| Disk encryption | Per-VM `disk_encryption_set_id` reference + `encryption_at_host_enabled = true` |
| OS patching | Azure Update Manager (recommend; out of repo scope) |
| Endpoint protection | Microsoft Defender for Cloud (subscription-level; recommend enable) |
| Just-in-time VM access | N/A — no inbound to session hosts (AVD reverse-connect) |

## Monitoring & detection

| Control | Implementation |
|---|---|
| Centralised log collection | `monitoring` module creates LAW with 90-day retention |
| Diagnostic settings on every supported resource | Every module emits `azurerm_monitor_diagnostic_setting` |
| AVD Insights | Workspace deployed with AVD-specific solutions |
| Security Insights (Sentinel) | Optional via `enable_security_insights = true` (LA solution) |
| Metric alerts | CPU>90%, Disk<10%, FSLogix mount fail, KV throttle |
| Action group | Email DL + webhook (`var.alerts_email`) |
| Network flow logs | `flow-logs` module — NSG Flow Logs v2 + Traffic Analytics on **every** hub and spoke NSG (6 total), 30-day retention, dedicated storage account |
| Activity Log archival | Subscription-scope diagnostic setting in `monitoring` module ships 8 categories (Administrative, Security, ServiceHealth, Alert, Recommendation, Policy, Autoscale, ResourceHealth) to the LAW |
| LAW internet boundary | `internet_ingestion_enabled` + `internet_query_enabled` toggleable per env; flip both off + deploy an AMPLS for regulated workloads |

## Governance

| Control | Implementation |
|---|---|
| Azure Policy assignments | `policy` module — custom AVD baseline initiative scoped to subscription |
| Microsoft Cloud Security Benchmark (MCSB) | Built-in MCSB initiative layered on top (audit-only by design — findings surface in Defender for Cloud). Toggle via `enable_mcsb_assignment` (default `true`) |
| Mandatory tags | `common_tags` map propagated to every resource |
| Resource naming convention | `<prefix>-<env>-<region>-<role>-<nnn>` (where `<prefix>` defaults to `cto`) enforced by `locals.naming` in each module |
| Cost management | Budget alerts (out of repo scope) — recommend `az consumption budget create` per RG |
| Change auditing | Activity Log diagnostic → LAW; immutable storage tier optional |

## Compliance mappings (informational, not certified)

| Framework | Coverage |
|---|---|
| CIS Microsoft Azure Benchmark v2.0 | ~92% (remaining gaps: Defender for Cloud plan enablement, AMPLS for fully private LAW, JIT VM access) |
| Microsoft Cloud Security Benchmark | Built-in initiative assigned (audit) — covers LT-4 (NW logging), IM-3 (managed identities), DP-5 (CMK at rest), NS-2 (private endpoints), PV-2 (governance baseline) |
| NIST 800-53 rev5 | Aligns with AC-3 (Access Enforcement), SC-7 (Boundary Protection), SC-13 (Cryptographic Protection), AU-2 (Audit Events), AU-12 (Audit Generation — Flow Logs + Activity Log) |
| <your-org> Internal CIP-005 (electronic security perimeter) | Forced tunnelling + NGFW + per-NSG flow logs satisfies perimeter monitoring; document review with InfoSec required |

## Threat model snapshot

| Threat | Vector | Mitigation in repo |
|---|---|---|
| Session-host lateral movement to on-prem | Compromised user session | NSGs + NGFW deny lateral; AVD reverse-connect (no inbound) |
| Storage data exfiltration | Public storage endpoint | PE-only; public access disabled; Storage CMK |
| KV key theft | Public KV access | PE-only; KV firewall default-deny; soft-delete + purge protection |
| State file exposure | Public Storage Account | RBAC-restricted; IP allowlist; KV-stored backend key |
| NGFW bypass via misconfigured UDR | Engineer mistake | Azure Policy `require-udr-on-subnet`; CI checkov scan |
| Public IP on VM (regression) | Engineer mistake | Azure Policy `deny-public-ip-on-nic` |
| Disk encryption regression | Engineer mistake | Azure Policy `enforce-encryption-at-host-vm` |

## Security review checklist (run before every release)

- [ ] `checkov -d .` clean (no HIGH/CRITICAL)
- [ ] `gitleaks detect --no-banner` clean
- [ ] `terraform plan` shows no `azurerm_public_ip` outside allow-list (NAT GW, PAN MGMT bootstrap)
- [ ] All diagnostic settings stream to the central LAW
- [ ] All KV/storage resources have a PE
- [ ] All VMs have `encryption_at_host_enabled = true`
- [ ] Policy initiative is assigned and showing 100% compliance after a `Now` evaluation cycle

## Audit history

| Date | Reviewer | Findings closed |
|---|---|---|
| 2025-01 | Internal (Copilot CLI security pass) | Storage hardening trio (`infrastructure_encryption_enabled`, `default_to_oauth_authentication`, `cross_tenant_replication_enabled = false`); KV `enabled_for_template_deployment = false`, `sku_name = premium` default; LAW internet toggles exposed; subscription-scope **Activity Log** diag added; built-in **MCSB initiative** assigned alongside custom baseline; **`flow-logs`** module added covering all 6 hub + spoke NSGs (was previously a stub on AVD NSG only); **Storage CMK** wired via dedicated UAI + role grant |
