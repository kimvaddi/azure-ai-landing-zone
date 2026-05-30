output "resource_group_name" {
  description = "Spoke RG name."
  value       = azurerm_resource_group.spoke.name
}

output "vnet_id" {
  description = "Spoke VNET resource ID."
  value       = azurerm_virtual_network.spoke.id
}

output "vnet_name" {
  description = "Spoke VNET name."
  value       = azurerm_virtual_network.spoke.name
}

output "subnet_ids" {
  description = "Subnet name → ID."
  value = {
    avd = azurerm_subnet.avd.id
    opm = azurerm_subnet.opm.id
    pe  = azurerm_subnet.pe.id
  }
}

output "route_table_id" {
  description = "Spoke route table ID."
  value       = azurerm_route_table.spoke.id
}
