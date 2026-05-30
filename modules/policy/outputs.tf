output "initiative_id" {
  description = "Policy initiative (policy set) ID."
  value       = azurerm_policy_set_definition.this.id
}

output "assignment_id" {
  description = "Subscription policy assignment ID."
  value       = azurerm_subscription_policy_assignment.this.id
}

output "definition_ids" {
  description = "Map of policy name → policy definition ID."
  value       = { for k, v in azurerm_policy_definition.this : k => v.id }
}

output "mcsb_assignment_id" {
  description = "Built-in MCSB initiative assignment ID (null when disabled)."
  value       = try(azurerm_subscription_policy_assignment.mcsb[0].id, null)
}
