locals {
  tags                 = merge(var.common_tags, { Module = "flow-logs" })
  network_watcher_name = coalesce(var.network_watcher_name, "NetworkWatcher_${replace(lower(var.location), " ", "")}")
  network_watcher_rg   = coalesce(var.network_watcher_resource_group_name, "NetworkWatcherRG")
}

data "azurerm_network_watcher" "this" {
  name                = local.network_watcher_name
  resource_group_name = local.network_watcher_rg
}

# Dedicated storage account for flow log records. Flow Logs write via Shared Key,
# so this account intentionally keeps shared_access_key_enabled = true. Public
# network access stays on because the Network Watcher service writes from a
# Microsoft-managed range that isn't in any service tag we can scope to.
resource "azurerm_storage_account" "flow_logs" {
  name                              = var.storage_account_name
  location                          = var.location
  resource_group_name               = var.resource_group_name
  account_tier                      = "Standard"
  account_replication_type          = "LRS"
  account_kind                      = "StorageV2"
  https_traffic_only_enabled        = true
  min_tls_version                   = "TLS1_2"
  allow_nested_items_to_be_public   = false
  public_network_access_enabled     = true
  infrastructure_encryption_enabled = true
  cross_tenant_replication_enabled  = false
  tags                              = local.tags

  blob_properties {
    delete_retention_policy {
      days = 7
    }
  }
}

resource "azurerm_network_watcher_flow_log" "this" {
  for_each = var.nsg_ids

  name                 = "fl-${each.key}"
  network_watcher_name = data.azurerm_network_watcher.this.name
  resource_group_name  = data.azurerm_network_watcher.this.resource_group_name

  network_security_group_id = each.value
  storage_account_id        = azurerm_storage_account.flow_logs.id
  enabled                   = true
  version                   = 2

  retention_policy {
    enabled = true
    days    = var.retention_days
  }

  dynamic "traffic_analytics" {
    for_each = var.enable_traffic_analytics ? [1] : []
    content {
      enabled               = true
      workspace_id          = var.log_analytics_workspace_customer_id
      workspace_region      = var.location
      workspace_resource_id = var.log_analytics_workspace_id
      interval_in_minutes   = var.traffic_analytics_interval_minutes
    }
  }

  tags = local.tags
}
