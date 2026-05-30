# Tearing down the landing zone

`terraform destroy` is the supported way to remove a deployment. This document
flags every resource that needs special handling — either because Azure soft-
deletes it, because it persists at subscription scope, or because Terraform's
default behaviour is conservative.

> ⚠️ Test destroy in a non-production sub first. The list below assumes the
> defaults shipped in this repo's `providers.tf`. If you've changed the
> `features` block, re-read it before running destroy.

---

## What soft-deletes (and how to purge)

| Resource | Soft-delete window | Default in this repo | To purge immediately |
|---|---|---|---|
| Key Vault | 90 days | **Retained** (`purge_soft_delete_on_destroy = false`) | Set `true` and re-apply, then destroy. Or `az keyvault purge --name <name>` after destroy. |
| Cognitive Account (Azure OpenAI / AI Foundry) | 48 hours | **Retained** (`purge_soft_delete_on_destroy = false`) | Same pattern: flip the feature, apply, destroy. Or `az cognitiveservices account purge`. |
| Recovery Services Vault — protected items | None — but vault won't delete if items exist | **Retained** (`vm_backup_stop_protection_and_retain_data_on_destroy = true`) | See "Backup vault" section below. |
| Recovery Services Vault — soft-deleted RPs | 14 days | **Retained** (`purge_protected_items_from_vault_on_destroy = false`) | Manually disable soft-delete in the portal, then re-destroy. |
| Storage Account (with blob soft-delete) | 7 days | n/a — destroy removes the account | n/a |
| Disk Encryption Set + CMK | Tied to KV soft-delete | n/a | If you purge the KV without purging the DES first, you orphan the key. Destroy DES first. |

---

## Backup vault — the trickiest piece

Recovery Services Vaults will refuse to delete while they hold protected items.
This repo's `providers.tf` defaults to **safety** — protected backups are
retained on destroy. To actually tear the vault down:

```hcl
# Edit environments/prod/providers.tf BEFORE destroy:
provider "azurerm" {
  ...
  features {
    recovery_service {
      vm_backup_stop_protection_and_retain_data_on_destroy = false   # was true
      purge_protected_items_from_vault_on_destroy          = true    # was false
    }
  }
}
```

Then:
```bash
terraform apply      # re-applies provider feature change (no resource diff)
terraform destroy
```

If destroy still fails on the vault, manually disable soft-delete in the
portal (vault → Properties → Security Settings → Soft delete = Disable), then:
```bash
az backup vault backup-properties set \
  --name <vault> \
  --resource-group <rg> \
  --soft-delete-feature-state Disable

# Then disable protection on each protected item:
az backup protection disable \
  --vault-name <vault> \
  --resource-group <rg> \
  --container-name <vm/sa-container-name> \
  --item-name <vm/share-name> \
  --backup-management-type AzureIaasVM \
  --workload-type VM \
  --delete-backup-data true \
  --yes
```

Then re-run `terraform destroy`.

---

## Subscription-scope resources that persist after destroy

These outlive `terraform destroy` because they belong to the subscription, not
the resource group. Removing them is a one-time manual step (or `terraform
import` + destroy):

| Resource | What it is | How to remove |
|---|---|---|
| Marketplace agreement (PANW Flex) | One-time accept per sub | `az vm image terms cancel --publisher paloaltonetworks --offer vmseries-flex --plan byol` |
| Defender for Cloud pricing tiers | Per-resource-type subscription setting | `az security pricing create --name VirtualMachines --tier Free` (and for every other plan) |
| Defender for Cloud security contact | Email recipient | `az security contact delete --name default` |
| Azure Policy subscription-scope assignments | Created by `modules/policy` | Already destroyed by Terraform unless you scope-created any manually. Re-check with `az policy assignment list --scope /subscriptions/<id>`. |
| Microsoft Sentinel onboarding | Onboarding state in LAW | Removed by Terraform when the new `sentinel` module's state is destroyed; if you've used the legacy `azurerm_log_analytics_solution`, that gets removed too. |
| Resource provider registrations | `Microsoft.Insights`, `Microsoft.DesktopVirtualization`, etc. | Not removed (registering an RP doesn't cost anything; leave registered). |

---

## Order of destroy operations

Terraform handles dependency order automatically, but for a clean destroy:

1. Disable backup protection (see "Backup vault" above).
2. Purge any in-flight CMK rotation (rotate to a non-rotating key first if
   needed).
3. `terraform destroy -target=module.session_hosts` (frees the disks first).
4. `terraform destroy` (everything else).
5. Manual: marketplace agreement, Defender plans, any KV/Cognitive accounts in
   soft-delete that you want to purge.

---

## DR / restore from a destroyed state

If you accidentally destroyed something you wanted to keep:

| Resource | Recovery window | Command |
|---|---|---|
| Key Vault (soft-deleted) | 90 days | `az keyvault recover --name <kv>` |
| Cognitive Account | 48 hours | `az cognitiveservices account recover --name <acct> --resource-group <rg> --location <region>` |
| Storage blob (with versioning) | per blob lifecycle policy | `az storage blob restore` |
| VM disks (Trusted Launch w/ EncryptionAtHost) | None — gone | Restore from Recovery Services Vault if you backed up the VM (this repo defaults to ON in prod) |
| FSLogix file share | per file-share backup policy | Restore from RSV; default policy keeps 30 daily RPs |
| Terraform state | 30-day blob version | `az storage blob restore --start-range … --end-range …` |

---

## Cost-down checklist after destroy

Even after a clean destroy, these can keep accruing cost:

- **Soft-deleted Key Vaults** (90-day retention is **free**, but the keys
  themselves still count against your KV quota until purged).
- **Defender for Cloud plans** at subscription scope — destroy clears them in
  this state, but if anything else flipped them on, they stay on.
- **Marketplace agreement** for PANW Flex — no recurring cost, but it stays
  visible in the portal.
- **Log Analytics ingestion** — if the workspace was the destination for any
  diag setting outside this state, ingestion continues. Check
  `az monitor diagnostic-settings list --resource <id>`.
- **NSG flow logs storage account** — if you skipped the flow-logs module's
  storage account in destroy targeting, it keeps growing.

Run this to sanity-check post-destroy:
```bash
az resource list --resource-group rg-<prefix>-<env>-<region_short>-* --output table
```
You should see only the resource groups (which Terraform leaves empty) and
nothing inside them.
