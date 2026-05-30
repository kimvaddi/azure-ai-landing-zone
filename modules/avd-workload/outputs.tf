output "workspace_id" {
  description = "AVD workspace ID."
  value       = azurerm_virtual_desktop_workspace.this.id
}

output "host_pool_id" {
  description = "AVD host pool ID."
  value       = azurerm_virtual_desktop_host_pool.this.id
}

output "host_pool_name" {
  description = "Host pool name."
  value       = azurerm_virtual_desktop_host_pool.this.name
}

output "host_pool_registration_token" {
  description = "Host pool registration token — pass to session-hosts module."
  value       = azurerm_virtual_desktop_host_pool_registration_info.this.token
  sensitive   = true
}

output "desktop_application_group_id" {
  description = "Default desktop application group ID."
  value       = azurerm_virtual_desktop_application_group.desktop.id
}
