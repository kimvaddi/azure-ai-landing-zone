output "vm_id" {
  description = "PAN-OS VM resource ID."
  value       = azurerm_linux_virtual_machine.panw.id
}

output "trust_ip" {
  description = "Trust interface private IP — used as the spoke UDR next hop."
  value       = azurerm_network_interface.trust.private_ip_address
}

output "mgmt_ip" {
  description = "MGMT interface private IP."
  value       = azurerm_network_interface.mgmt.private_ip_address
}

output "user_assigned_identity_principal_id" {
  description = "Principal ID of the UAMI used by the NVA."
  value       = azurerm_user_assigned_identity.panw.principal_id
}
