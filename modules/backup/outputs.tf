output "vault_id" {
  description = "Recovery Services Vault resource ID."
  value       = azurerm_recovery_services_vault.this.id
}

output "vault_name" {
  description = "Recovery Services Vault name."
  value       = azurerm_recovery_services_vault.this.name
}

output "vm_policy_id" {
  description = "VM backup policy ID (null if disabled)."
  value       = var.enable_vm_policy ? azurerm_backup_policy_vm.this[0].id : null
}

output "file_share_policy_id" {
  description = "Azure Files backup policy ID (null if disabled)."
  value       = var.enable_file_share_policy ? azurerm_backup_policy_file_share.this[0].id : null
}

output "vault_principal_id" {
  description = "SystemAssigned MI principal ID of the vault — grant it Storage Account Backup Contributor on FSLogix SA before registering a file share."
  value       = azurerm_recovery_services_vault.this.identity[0].principal_id
}
