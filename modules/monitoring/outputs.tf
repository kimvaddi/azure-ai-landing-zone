output "workspace_id" {
  description = "LAW resource ID — pass to other modules for diag settings."
  value       = azurerm_log_analytics_workspace.this.id
}

output "workspace_customer_id" {
  description = "LAW customer/workspace ID (GUID) — for traffic analytics + agents."
  value       = azurerm_log_analytics_workspace.this.workspace_id
}

output "workspace_primary_shared_key" {
  description = "LAW primary shared key."
  value       = azurerm_log_analytics_workspace.this.primary_shared_key
  sensitive   = true
}

output "action_group_id" {
  description = "Operations action group ID for wiring more alerts."
  value       = azurerm_monitor_action_group.ops.id
}

output "data_collection_rule_id" {
  description = "VM Insights DCR ID (null if disabled)."
  value       = try(azurerm_monitor_data_collection_rule.vm_insights[0].id, null)
}
