output "storage_account_id" {
  description = "FSLogix storage account ID."
  value       = azurerm_storage_account.fslogix.id
}

output "storage_account_name" {
  description = "Storage account name."
  value       = azurerm_storage_account.fslogix.name
}

output "fslogix_share_name" {
  description = "FSLogix file share name."
  value       = azurerm_storage_share.fslogix.name
}

output "fslogix_unc_path" {
  description = "FSLogix UNC path — set on session hosts via GPO/Intune."
  value       = "\\\\${azurerm_storage_account.fslogix.name}.file.core.windows.net\\${azurerm_storage_share.fslogix.name}"
}
