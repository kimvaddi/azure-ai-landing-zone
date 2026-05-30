output "zone_ids" {
  description = "Zone name → resource ID."
  value       = { for k, v in azurerm_private_dns_zone.this : k => v.id }
}

output "zone_names" {
  description = "List of zone names created."
  value       = keys(azurerm_private_dns_zone.this)
}
