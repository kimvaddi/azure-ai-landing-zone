output "id" {
  description = "Key Vault resource ID."
  value       = azurerm_key_vault.this.id
}

output "name" {
  description = "Key Vault name."
  value       = azurerm_key_vault.this.name
}

output "uri" {
  description = "Key Vault URI."
  value       = azurerm_key_vault.this.vault_uri
}

output "disk_encryption_set_id" {
  description = "Disk Encryption Set ID for CMK-encrypted disks."
  value       = try(azurerm_disk_encryption_set.this[0].id, null)
}

output "storage_cmk_id" {
  description = "Storage CMK key ID."
  value       = try(azurerm_key_vault_key.storage[0].id, null)
}
