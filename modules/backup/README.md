# Module: `backup`

Deploys an **Azure Recovery Services Vault** with sensible production defaults and backup
policies for **IaaS VMs** (session hosts) and **Azure Files** (FSLogix profile shares).

## What it deploys

- 1× `azurerm_recovery_services_vault`
  - `sku = Standard`, `storage_mode_type = GeoRedundant` (cross-region restore-able)
  - `soft_delete_enabled = true` (14-day default soft-delete on backup items)
  - `immutability = Unlocked` (can graduate to `Locked` after testing)
  - `SystemAssigned` managed identity (grant it `Storage Account Backup Contributor` on the FSLogix SA before registering a file share)
- 1× `azurerm_backup_policy_vm` (V2 policy)
  - Daily backup at 23:00 (configurable)
  - 30 daily / 12 weekly / 12 monthly retention
- 1× `azurerm_backup_policy_file_share`
  - Daily backup at 22:00 (configurable)
  - 30 daily retention
- N× `azurerm_backup_protected_vm` — one per VM ID in `protected_vm_ids`
- 1× `azurerm_monitor_diagnostic_setting` → LAW (all logs + metrics)

## What's NOT in this module (by design)

- **Azure Files protection registration** — the file share itself must be registered with the
  vault via `azurerm_backup_container_storage_account` + `azurerm_backup_protected_file_share`.
  This is done in the composition root because it cross-couples vault ↔ storage RGs.
- Private endpoints on the vault — vault PEs need a specific subnet config and are deployed
  by the composition when `public_network_access_enabled = false`.

## Required inputs

- `vault_name`, `location`, `resource_group_name`

## Cost (default sizing)

- Vault: free (no charge for the resource itself)
- VM backup: ~$10/VM/month for the first 50 GiB protected + $0.0224/GiB-month over
- Azure Files backup: ~$0.20/GiB-month protected
- GRS storage: 2× the LRS rate
- Defaults for a 2-VM POC: **~$30-50/month** of backup cost

## MCSB mapping

- **BR-1** — Ensure regular automated backups
- **BR-2** — Protect backup and recovery data (soft-delete + immutability)
- **BR-3** — Monitor backups (diag → LAW + Azure Backup alerts)
