# Environment: `prod` — Production-Grade Azure AI Landing Zone

A self-contained, deployable composition root that brings up a **production-grade
Azure AI Landing Zone**: hub-and-spoke network, single Palo Alto VM-Series NVA,
multi-zone AVD analyst desktops, FSLogix, Key Vault, central Log Analytics,
**Azure Backup**, **Defender for Cloud**, **Microsoft Sentinel**, **Azure OpenAI
(AI Foundry)**, and **Azure AI Search** — all with private endpoints, CMK
encryption, and enforced policy.

This is the target state of the repo. Use [`environments/poc/`](../poc/) if you
want a deliberately lighter first-deployment posture.

---

## What this composition deploys (delta from POC)

| Capability | POC | **Prod (this composition)** |
|---|---|---|
| Session hosts | 2 single-zone | **4 across 3 zones**, scaling plan |
| Policy | `DoNotEnforce` (audit) | **`Default` (enforce)** |
| Sentinel | Off | **On** (modern onboarding, MDE/Entra/Defender connectors, Fusion rule) |
| Defender for Cloud | Not enabled | **Servers P2, Storage, KV, ARM, CSPM, AI Services** |
| Backup | None | **RSV (GeoRedundant) + VM + Azure Files share** |
| Azure OpenAI | None | **Private-endpoint AI Foundry + GPT-4o + embedding-3-large** |
| Azure AI Search | None | **Standard SKU, PE, 3 replicas, semantic ranker free** |
| LAW retention | 90 days | **365 days, no daily cap** |
| Key Vault SKU | Premium | Premium |
| Flow logs | On | On, 90-day retention |
| NVA size | `Standard_DS3_v2` | **`Standard_D8_v5`** |
| CIDR | `10.10.0.0/16` | `10.20.0.0/16` (so POC + prod can coexist in one tenant peered to the same ER hub) |

---

## ⚠️ Read before you apply

1. **Single NVA is a single point of failure.** This composition deploys ONE
   Palo Alto VM-Series. Active/active behind ILB is unsafe for stateful firewalls
   (asymmetric flow risk). For true HA, switch to Azure Firewall Premium — see
   [`docs/firewall-recommendations.md`](../../docs/firewall-recommendations.md).
2. **Defender for Cloud plans are subscription-scoped and PAID.** Defaults flip
   on Servers P2, Storage, Key Vault, ARM, CSPM, and AI Services — expect
   ~$15-30/server/mo and ~$10/storage account/mo. Tune via the `defender_enable_*`
   variables.
3. **Marketplace agreement.** If you already accepted the PANW Flex agreement in
   this subscription (e.g. by deploying `environments/poc/` first), set
   `palo_alto_accept_marketplace_agreement = false` or `terraform import` the
   existing agreement. Two states cannot both own it.
4. **Azure OpenAI region matrix.** Default `eastus` supports GPT-4o and embedding
   models, but check the [model availability table](https://learn.microsoft.com/azure/ai-services/openai/concepts/models)
   if you change region or model.
5. **`local_auth_enabled = false`** for both AI Foundry and AI Search by default —
   all traffic is AAD-authenticated. If your client tooling uses API keys, either
   flip the variable or migrate to AAD.
6. **AAD propagation race.** FSLogix share backup registration uses a `time_sleep`
   to wait 60s after the RBAC grant. If your tenant has slow propagation, you
   may need to retry the apply.

---

## Quick start

```bash
# 0. Prerequisites — see ../../docs/prerequisites.md
#    - Bootstrap Key Vault + 3 secrets seeded
#    - Entra groups created (AVD users + admins)
#    - AVD enterprise app object ID captured
#    - Subscription registered with required RPs

cd environments/prod

# 1. Customize
cp terraform.tfvars.example terraform.tfvars   # if you have one; otherwise create manually
$EDITOR terraform.tfvars

# 2. Plan & apply
terraform init -backend-config=../../backend.hcl
terraform plan -out tfplan
terraform apply tfplan
```

Minimum `terraform.tfvars` (all other variables have prod-appropriate defaults):

```hcl
subscription_id              = "00000000-0000-0000-0000-000000000000"
tenant_id                    = "00000000-0000-0000-0000-000000000000"
avd_users_group_object_id    = "<from az ad group show -g 'AI-LZ-Prod-Users'>"
avd_admins_group_object_id   = "<from az ad group show -g 'AI-LZ-Prod-Admins'>"
avd_enterprise_app_object_id = "<scripts/get-avd-sp-objectid.sh>"
bootstrap_kv_id              = "/subscriptions/.../providers/Microsoft.KeyVault/vaults/kv-bootstrap-xxxx"
alerts_email                 = "ops@example.com"
security_contact_email       = "secops@example.com"
```

---

## What this composition exposes (outputs)

| Output | Use it for |
|---|---|
| `ai_foundry_endpoint` | Configure SDK clients (`AzureOpenAI(endpoint=…)`) |
| `ai_search_endpoint` | Configure SDK clients (`SearchClient(endpoint=…)`) |
| `model_deployment_ids` | Reference deployments in app code (`deployment="gpt-4o"`) |
| `recovery_vault_id` | Wire app-level RPO/RTO docs |
| `host_pool_id` / `workspace_id` | Targets for AVD client config |
| `palo_alto_trust_ip` | Confirm spoke UDR next-hop matches |

Consume them from a session host: see [`docs/ai-workloads.md`](../../docs/ai-workloads.md).

---

## Cost estimate (East US, list pricing)

| Component | Monthly |
|---|---|
| Palo Alto VM-Series (D8_v5 + Premium disk, BYOL) | ~$415 |
| 4× Standard_D4s_v5 session hosts | ~$700 |
| FSLogix Azure Files Premium 2 TiB | ~$330 |
| LAW (10 GB/day, 365-day retention) | ~$300 |
| Recovery Services Vault (GRS, 4 VMs + 1 share) | ~$60 |
| Defender for Cloud (5 servers P2 + 2 storage + KV + ARM + CSPM + AI) | ~$200 |
| Sentinel (10 GB/day) | ~$250 |
| AI Search standard, 3 replicas, 1 partition | ~$750 |
| Azure OpenAI (PAYG — token usage, not provisioned) | usage-based |
| NAT GW + PIP | ~$35 |
| Key Vault Premium + flow-log storage + misc | ~$30 |
| **Total fixed** (excluding AOAI tokens) | **~$3,070** |

AOAI cost depends entirely on token throughput — see
[OpenAI pricing](https://azure.microsoft.com/pricing/details/cognitive-services/openai-service/).

---

## How to tear this down safely

See [`docs/teardown.md`](../../docs/teardown.md). The short version:

1. `terraform destroy` won't delete protected backup items by default (provider
   feature `vm_backup_stop_protection_and_retain_data_on_destroy = true`). To
   permanently delete, set it to `false` and re-apply first.
2. Key Vault and Cognitive account stay in **soft-delete** for 90 days. To fully
   purge, set `purge_soft_delete_on_destroy = true` BEFORE destroy.
3. Defender plans stay on at subscription scope. Run `terraform destroy` clears
   them in this state, but if anything else enabled them they re-enable.
4. Marketplace agreement persists at subscription scope. Safe to leave.

