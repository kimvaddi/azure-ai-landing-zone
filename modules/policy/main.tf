locals {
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

# --- Custom <your-org> baseline (5 hand-rolled policies) ---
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
  subscription_id      = "/subscriptions/${var.subscription_id}"
  policy_definition_id = azurerm_policy_set_definition.this.id
  display_name         = "<your-org> AVD POC baseline"
  description          = "Assignment of the <your-org> AVD POC baseline initiative."
  location             = var.location
  enforce              = var.enforcement_mode == "Default"

  identity { type = "SystemAssigned" }
}

# --- Microsoft Cloud Security Benchmark (built-in) layered on top ---
# Initiative ID 1f3afdf9-d0c9-4c3d-847f-89da613e70a8 is the Azure built-in MCSB.
data "azurerm_policy_set_definition" "mcsb" {
  count        = var.enable_mcsb_assignment ? 1 : 0
  display_name = "Microsoft cloud security benchmark"
}

resource "azurerm_subscription_policy_assignment" "mcsb" {
  count                = var.enable_mcsb_assignment ? 1 : 0
  name                 = var.mcsb_assignment_name
  subscription_id      = "/subscriptions/${var.subscription_id}"
  policy_definition_id = data.azurerm_policy_set_definition.mcsb[0].id
  display_name         = "Microsoft Cloud Security Benchmark"
  description          = "Built-in MCSB initiative — audits ~250 controls covering identity, network, data protection, logging, posture, and threat detection."
  location             = var.location
  enforce              = false # MCSB is audit-only by design — surfaces findings in Defender for Cloud

  identity { type = "SystemAssigned" }
}
