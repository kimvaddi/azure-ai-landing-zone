locals {
  tags = merge(var.common_tags, { Module = "monitoring" })
}

resource "azurerm_resource_group" "monitoring" {
  count    = var.create_resource_group ? 1 : 0
  name     = var.resource_group_name
  location = var.location
  tags     = local.tags
}

resource "azurerm_log_analytics_workspace" "this" {
  name                       = var.workspace_name
  location                   = var.location
  resource_group_name        = var.resource_group_name
  sku                        = "PerGB2018"
  retention_in_days          = var.retention_in_days
  daily_quota_gb             = var.daily_quota_gb
  internet_ingestion_enabled = var.internet_ingestion_enabled
  internet_query_enabled     = var.internet_query_enabled
  tags                       = local.tags

  depends_on = [azurerm_resource_group.monitoring]
}

# Subscription Activity Log → LAW. Captures Administrative / Security / ServiceHealth /
# Alert / Recommendation / Policy / Autoscale / ResourceHealth — MCSB LT-3 / CIS 5.x.
resource "azurerm_monitor_diagnostic_setting" "activity_log" {
  count                      = var.subscription_id == null ? 0 : 1
  name                       = "diag-activity-log-${var.workspace_name}"
  target_resource_id         = "/subscriptions/${var.subscription_id}"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.this.id

  enabled_log { category = "Administrative" }
  enabled_log { category = "Security" }
  enabled_log { category = "ServiceHealth" }
  enabled_log { category = "Alert" }
  enabled_log { category = "Recommendation" }
  enabled_log { category = "Policy" }
  enabled_log { category = "Autoscale" }
  enabled_log { category = "ResourceHealth" }
}

resource "azurerm_log_analytics_solution" "avd_insights" {
  count                 = var.enable_avd_insights ? 1 : 0
  solution_name         = "AzureVirtualDesktopInsights"
  location              = var.location
  resource_group_name   = var.resource_group_name
  workspace_resource_id = azurerm_log_analytics_workspace.this.id
  workspace_name        = azurerm_log_analytics_workspace.this.name

  plan {
    publisher = "Microsoft"
    product   = "OMSGallery/AzureVirtualDesktopInsights"
  }
}

resource "azurerm_log_analytics_solution" "change_tracking" {
  count                 = var.enable_change_tracking ? 1 : 0
  solution_name         = "ChangeTracking"
  location              = var.location
  resource_group_name   = var.resource_group_name
  workspace_resource_id = azurerm_log_analytics_workspace.this.id
  workspace_name        = azurerm_log_analytics_workspace.this.name

  plan {
    publisher = "Microsoft"
    product   = "OMSGallery/ChangeTracking"
  }
}

resource "azurerm_log_analytics_solution" "security_insights" {
  count                 = var.enable_security_insights ? 1 : 0
  solution_name         = "SecurityInsights"
  location              = var.location
  resource_group_name   = var.resource_group_name
  workspace_resource_id = azurerm_log_analytics_workspace.this.id
  workspace_name        = azurerm_log_analytics_workspace.this.name

  plan {
    publisher = "Microsoft"
    product   = "OMSGallery/SecurityInsights"
  }
}

# Data Collection Rule for AMA on session hosts
resource "azurerm_monitor_data_collection_rule" "vm_insights" {
  count               = var.enable_vm_insights_dcr ? 1 : 0
  name                = "dcr-${var.workspace_name}-vminsights"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = local.tags

  destinations {
    log_analytics {
      workspace_resource_id = azurerm_log_analytics_workspace.this.id
      name                  = "law-dest"
    }
  }

  data_flow {
    streams      = ["Microsoft-Perf", "Microsoft-Event"]
    destinations = ["law-dest"]
  }

  data_sources {
    performance_counter {
      name                          = "perfCounterDataSource"
      streams                       = ["Microsoft-Perf"]
      sampling_frequency_in_seconds = 60
      counter_specifiers = [
        "\\Processor Information(_Total)\\% Processor Time",
        "\\Memory\\Available Bytes",
        "\\LogicalDisk(_Total)\\Free Megabytes",
        "\\Network Interface(*)\\Bytes Total/sec",
      ]
    }

    windows_event_log {
      name           = "eventLogsDataSource"
      streams        = ["Microsoft-Event"]
      x_path_queries = ["Application!*[System[(Level=1 or Level=2 or Level=3)]]", "System!*[System[(Level=1 or Level=2 or Level=3)]]"]
    }
  }
}

resource "azurerm_monitor_action_group" "ops" {
  name                = "ag-${var.workspace_name}-ops"
  resource_group_name = var.resource_group_name
  short_name          = substr(replace(var.workspace_name, "-", ""), 0, 12)
  tags                = local.tags

  email_receiver {
    name                    = "ops-email"
    email_address           = var.alerts_email
    use_common_alert_schema = true
  }
}

# Sample alert rules. Module consumer should extend or override.
resource "azurerm_monitor_metric_alert" "vm_cpu_high" {
  for_each            = toset(var.alert_target_vm_ids)
  name                = "alert-cpu-high-${substr(sha1(each.value), 0, 8)}"
  resource_group_name = var.resource_group_name
  scopes              = [each.value]
  severity            = 3
  description         = "CPU > 85% for 15m"
  window_size         = "PT15M"
  frequency           = "PT5M"
  tags                = local.tags

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "Percentage CPU"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 85
  }

  action {
    action_group_id = azurerm_monitor_action_group.ops.id
  }
}
