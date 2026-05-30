output "id" {
  description = "Search service resource ID."
  value       = azurerm_search_service.this.id
}

output "name" {
  description = "Search service name."
  value       = azurerm_search_service.this.name
}

output "endpoint" {
  description = "Search service endpoint URL."
  value       = "https://${azurerm_search_service.this.name}.search.windows.net"
}

output "principal_id" {
  description = "SystemAssigned MI principal ID. Grant it Storage Blob Data Reader on document SAs for keyless indexing."
  value       = azurerm_search_service.this.identity[0].principal_id
}

output "private_endpoint_id" {
  description = "Private endpoint resource ID (null if PE was not deployed)."
  value       = var.private_endpoint_subnet_id == null ? null : azurerm_private_endpoint.this[0].id
}
