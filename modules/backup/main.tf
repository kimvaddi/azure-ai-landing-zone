locals {
  tags = merge(var.common_tags, { Module = "backup" })
}

resource "azurerm_recovery_services_vault" "this" {
  name                          = var.vault_name
  location                      = var.location
  resource_group_name           = var.resource_group_name
  sku                           = "Standard"
  soft_delete_enabled           = true
  cross_region_restore_enabled  = var.cross_region_restore_enabled
  public_network_access_enabled = var.public_network_access_enabled
  storage_mode_type             = var.storage_mode_type
  immutability                  = var.immutability_mode
  tags                          = local.tags

  identity {
    type = "SystemAssigned"
  }
}

# --- IaaS VM backup policy ---
resource "azurerm_backup_policy_vm" "this" {
  count               = var.enable_vm_policy ? 1 : 0
  name                = "${var.vault_name}-vm-policy"
  resource_group_name = var.resource_group_name
  recovery_vault_name = azurerm_recovery_services_vault.this.name
  policy_type         = "V2"
  timezone            = var.timezone

  backup {
    frequency = "Daily"
    time      = var.vm_backup_time
  }

  retention_daily {
    count = var.vm_retention_daily
  }

  retention_weekly {
    count    = var.vm_retention_weekly
    weekdays = ["Sunday"]
  }

  retention_monthly {
    count    = var.vm_retention_monthly
    weekdays = ["Sunday"]
    weeks    = ["First"]
  }

  instant_restore_retention_days = var.vm_instant_restore_retention_days
}

# --- Azure Files backup policy (FSLogix profiles) ---
resource "azurerm_backup_policy_file_share" "this" {
  count               = var.enable_file_share_policy ? 1 : 0
  name                = "${var.vault_name}-files-policy"
  resource_group_name = var.resource_group_name
  recovery_vault_name = azurerm_recovery_services_vault.this.name
  timezone            = var.timezone

  backup {
    frequency = "Daily"
    time      = var.file_share_backup_time
  }

  retention_daily {
    count = var.file_share_retention_daily
  }
}

# --- protect VMs ---
resource "azurerm_backup_protected_vm" "this" {
  for_each            = var.enable_vm_policy ? toset(var.protected_vm_ids) : toset([])
  resource_group_name = var.resource_group_name
  recovery_vault_name = azurerm_recovery_services_vault.this.name
  source_vm_id        = each.value
  backup_policy_id    = azurerm_backup_policy_vm.this[0].id
}

# --- diagnostics ---
resource "azurerm_monitor_diagnostic_setting" "this" {
  count                          = var.log_analytics_workspace_id == null ? 0 : 1
  name                           = "diag-${var.vault_name}"
  target_resource_id             = azurerm_recovery_services_vault.this.id
  log_analytics_workspace_id     = var.log_analytics_workspace_id
  log_analytics_destination_type = "Dedicated"

  enabled_log { category_group = "allLogs" }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
