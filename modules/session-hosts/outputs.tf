output "vm_ids" {
  description = "Session host VM resource IDs."
  value       = azurerm_windows_virtual_machine.this[*].id
}

output "vm_names" {
  description = "Session host VM names."
  value       = azurerm_windows_virtual_machine.this[*].name
}

output "application_security_group_id" {
  description = "ASG that all session hosts are members of — use in NSGs."
  value       = azurerm_application_security_group.session_hosts.id
}
