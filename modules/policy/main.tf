locals {
  tags = merge(var.common_tags, { Module = "policy" })

  definition_files = fileset("${path.module}/definitions", "*.json")
  definitions      = { for f in local.definition_files : trimsuffix(f, ".json") => jsondecode(file("${path.module}/definitions/${f}")) }
}

resource "azurerm_policy_definition" "this" {
  for_each     = local.definitions
  name         = each.key
  policy_type  = "Custom"
  mode         = lookup(each.value, "mode", "All")
  display_name = each.value.properties.displayName
  description  = each.value.properties.description
  policy_rule  = jsonencode(each.value.properties.policyRule)
  parameters   = jsonencode(lookup(each.value.properties, "parameters", {}))
  metadata = jsonencode({
    category = lookup(each.value.properties.metadata, "category", "<your-org>")
    version  = lookup(each.value.properties.metadata, "version", "1.0.0")
  })
}

resource "azurerm_policy_set_definition" "this" {
  name         = var.initiative_name
  policy_type  = "Custom"
  display_name = "<your-org> AVD POC baseline"
  description  = "Baseline policies for the <your-org> AVD POC landing zone."
  metadata = jsonencode({
    category = "<your-org>"
    version  = "1.0.0"
  })

  dynamic "policy_definition_reference" {
    for_each = azurerm_policy_definition.this
    content {
      policy_definition_id = policy_definition_reference.value.id
      reference_id         = policy_definition_reference.key
    }
  }
}

resource "azurerm_subscription_policy_assignment" "this" {
  name                 = var.assignment_name
  subscription_id      = var.subscription_id
  policy_definition_id = azurerm_policy_set_definition.this.id
  display_name         = "<your-org> AVD POC baseline"
  description          = "Assignment of the <your-org> AVD POC baseline initiative."
  location             = var.location
  enforce              = var.enforcement_mode == "Default"

  identity { type = "SystemAssigned" }
}
