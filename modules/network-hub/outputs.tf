output "resource_group_name" {
  description = "Hub resource group name."
  value       = azurerm_resource_group.hub.name
}

output "vnet_id" {
  description = "Hub VNET resource ID."
  value       = azurerm_virtual_network.hub.id
}

output "vnet_name" {
  description = "Hub VNET name."
  value       = azurerm_virtual_network.hub.name
}

output "subnet_ids" {
  description = "Map of subnet name → resource ID."
  value = {
    fw      = azurerm_subnet.fw.id
    mgmt    = azurerm_subnet.mgmt.id
    ssrv    = azurerm_subnet.ssrv.id
    gateway = azurerm_subnet.gateway.id
  }
}

output "nsg_ids" {
  description = "Logical name => NSG resource ID for the hub subnets."
  value = {
    fw   = azurerm_network_security_group.fw.id
    mgmt = azurerm_network_security_group.mgmt.id
    ssrv = azurerm_network_security_group.ssrv.id
  }
}
