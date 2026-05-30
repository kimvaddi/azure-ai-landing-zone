locals {
  tags = merge(var.common_tags, { Module = "ai-foundry" })
}

resource "azurerm_cognitive_account" "this" {
  name                               = var.account_name
  location                           = var.location
  resource_group_name                = var.resource_group_name
  kind                               = var.kind
  sku_name                           = var.sku_name
  custom_subdomain_name              = var.custom_subdomain_name
  public_network_access_enabled      = var.public_network_access_enabled
  local_auth_enabled                 = var.local_auth_enabled
  outbound_network_access_restricted = var.outbound_network_access_restricted
  tags                               = local.tags

  identity {
    type = "SystemAssigned"
  }

  network_acls {
    default_action = "Deny"
    ip_rules       = var.allowed_ip_rules
    dynamic "virtual_network_rules" {
      for_each = var.allowed_subnet_ids
      content {
        subnet_id                            = virtual_network_rules.value
        ignore_missing_vnet_service_endpoint = false
      }
    }
  }

  dynamic "customer_managed_key" {
    for_each = var.cmk_key_vault_key_id == null ? [] : [1]
    content {
      key_vault_key_id   = var.cmk_key_vault_key_id
      identity_client_id = var.cmk_identity_client_id
    }
  }
}

# --- private endpoint ---
resource "azurerm_private_endpoint" "this" {
  count               = var.private_endpoint_subnet_id == null ? 0 : 1
  name                = "pe-${var.account_name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id
  tags                = local.tags

  private_service_connection {
    name                           = "psc-${var.account_name}"
    private_connection_resource_id = azurerm_cognitive_account.this.id
    is_manual_connection           = false
    subresource_names              = ["account"]
  }

  dynamic "private_dns_zone_group" {
    for_each = var.private_dns_zone_ids == null ? [] : [1]
    content {
      name                 = "default"
      private_dns_zone_ids = var.private_dns_zone_ids
    }
  }
}

# --- model deployments (optional) ---
# NOTE: azurerm 3.x uses the `scale {}` block (with `type` for the SKU name like "Standard").
# The `sku {}` block is azurerm 4.x only. Keep `scale {}` until the repo upgrades.
resource "azurerm_cognitive_deployment" "this" {
  for_each             = var.model_deployments
  name                 = each.key
  cognitive_account_id = azurerm_cognitive_account.this.id
  rai_policy_name      = lookup(each.value, "rai_policy_name", null)

  model {
    format  = each.value.format
    name    = each.value.name
    version = each.value.version
  }

  scale {
    type     = each.value.scale_type
    capacity = each.value.capacity
  }
}

# --- diagnostics ---
resource "azurerm_monitor_diagnostic_setting" "this" {
  count                      = var.log_analytics_workspace_id == null ? 0 : 1
  name                       = "diag-${var.account_name}"
  target_resource_id         = azurerm_cognitive_account.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log { category = "Audit" }
  enabled_log { category = "RequestResponse" }
  enabled_log { category = "Trace" }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
