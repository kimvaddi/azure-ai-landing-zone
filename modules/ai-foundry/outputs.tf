output "id" {
  description = "Cognitive account resource ID."
  value       = azurerm_cognitive_account.this.id
}

output "endpoint" {
  description = "Account endpoint URL (https://<custom-subdomain>.<service>.azure.com/)."
  value       = azurerm_cognitive_account.this.endpoint
}

output "custom_subdomain_name" {
  description = "Custom subdomain (required for private-link DNS resolution)."
  value       = var.custom_subdomain_name
}

output "principal_id" {
  description = "SystemAssigned MI principal ID. Grant it RBAC on downstream resources (AI Search, Storage) for keyless access."
  value       = azurerm_cognitive_account.this.identity[0].principal_id
}

output "private_endpoint_id" {
  description = "Private endpoint resource ID (null if PE was not deployed)."
  value       = var.private_endpoint_subnet_id == null ? null : azurerm_private_endpoint.this[0].id
}

output "model_deployment_ids" {
  description = "Map of deployment name => resource ID."
  value       = { for k, v in azurerm_cognitive_deployment.this : k => v.id }
}
