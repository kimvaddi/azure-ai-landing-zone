locals {
  tags = merge(var.common_tags, { Module = "avd-workload" })
}

resource "azurerm_virtual_desktop_workspace" "this" {
  name                          = var.workspace_name
  resource_group_name           = var.resource_group_name
  location                      = var.location
  friendly_name                 = var.workspace_friendly_name
  description                   = "AVD workspace for ${var.environment}"
  public_network_access_enabled = var.public_network_access_enabled
  tags                          = local.tags
}

resource "time_rotating" "token" {
  rotation_days = 25
}

resource "azurerm_virtual_desktop_host_pool" "this" {
  name                     = var.host_pool_name
  resource_group_name      = var.resource_group_name
  location                 = var.location
  friendly_name            = var.host_pool_friendly_name
  type                     = "Pooled"
  load_balancer_type       = "BreadthFirst"
  maximum_sessions_allowed = var.max_sessions_per_host
  preferred_app_group_type = "Desktop"
  start_vm_on_connect      = true
  validate_environment     = false
  custom_rdp_properties    = var.custom_rdp_properties
  tags                     = local.tags
}

resource "azurerm_virtual_desktop_host_pool_registration_info" "this" {
  hostpool_id     = azurerm_virtual_desktop_host_pool.this.id
  expiration_date = time_rotating.token.rotation_rfc3339
}

resource "azurerm_virtual_desktop_application_group" "desktop" {
  name                         = var.dag_name
  resource_group_name          = var.resource_group_name
  location                     = var.location
  type                         = "Desktop"
  host_pool_id                 = azurerm_virtual_desktop_host_pool.this.id
  friendly_name                = "Desktop"
  description                  = "Full desktop application group"
  default_desktop_display_name = var.desktop_display_name
  tags                         = local.tags
}

resource "azurerm_virtual_desktop_workspace_application_group_association" "this" {
  workspace_id         = azurerm_virtual_desktop_workspace.this.id
  application_group_id = azurerm_virtual_desktop_application_group.desktop.id
}

resource "azurerm_role_assignment" "users_desktop" {
  count                = var.avd_users_group_object_id == null ? 0 : 1
  scope                = azurerm_virtual_desktop_application_group.desktop.id
  role_definition_name = "Desktop Virtualization User"
  principal_id         = var.avd_users_group_object_id
}

resource "azurerm_role_assignment" "avd_sp_vm_contrib" {
  count                = var.avd_enterprise_app_object_id == null || var.session_host_resource_group_id == null ? 0 : 1
  scope                = var.session_host_resource_group_id
  role_definition_name = "Virtual Machine Contributor"
  principal_id         = var.avd_enterprise_app_object_id
}

resource "azurerm_virtual_desktop_scaling_plan" "this" {
  count               = var.enable_scaling_plan ? 1 : 0
  name                = var.scaling_plan_name
  resource_group_name = var.resource_group_name
  location            = var.location
  friendly_name       = "Business hours scaling plan"
  time_zone           = var.scaling_plan_time_zone
  tags                = local.tags

  dynamic "schedule" {
    for_each = var.scaling_plan_schedules
    content {
      name                                 = schedule.value.name
      days_of_week                         = schedule.value.days_of_week
      ramp_up_start_time                   = schedule.value.ramp_up_start_time
      ramp_up_load_balancing_algorithm     = "BreadthFirst"
      ramp_up_minimum_hosts_percent        = schedule.value.ramp_up_minimum_hosts_percent
      ramp_up_capacity_threshold_percent   = schedule.value.ramp_up_capacity_threshold_percent
      peak_start_time                      = schedule.value.peak_start_time
      peak_load_balancing_algorithm        = "BreadthFirst"
      ramp_down_start_time                 = schedule.value.ramp_down_start_time
      ramp_down_load_balancing_algorithm   = "DepthFirst"
      ramp_down_minimum_hosts_percent      = schedule.value.ramp_down_minimum_hosts_percent
      ramp_down_force_logoff_users         = false
      ramp_down_wait_time_minutes          = 30
      ramp_down_notification_message       = "Your session will be logged off in 30 minutes."
      ramp_down_capacity_threshold_percent = schedule.value.ramp_down_capacity_threshold_percent
      ramp_down_stop_hosts_when            = "ZeroSessions"
      off_peak_start_time                  = schedule.value.off_peak_start_time
      off_peak_load_balancing_algorithm    = "DepthFirst"
    }
  }

  host_pool {
    hostpool_id          = azurerm_virtual_desktop_host_pool.this.id
    scaling_plan_enabled = true
  }
}

resource "azurerm_monitor_diagnostic_setting" "workspace" {
  count                      = var.log_analytics_workspace_id == null ? 0 : 1
  name                       = "diag-${azurerm_virtual_desktop_workspace.this.name}"
  target_resource_id         = azurerm_virtual_desktop_workspace.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log { category = "Checkpoint" }
  enabled_log { category = "Error" }
  enabled_log { category = "Management" }
  enabled_log { category = "Feed" }
}

resource "azurerm_monitor_diagnostic_setting" "host_pool" {
  count                      = var.log_analytics_workspace_id == null ? 0 : 1
  name                       = "diag-${azurerm_virtual_desktop_host_pool.this.name}"
  target_resource_id         = azurerm_virtual_desktop_host_pool.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log { category = "Checkpoint" }
  enabled_log { category = "Error" }
  enabled_log { category = "Management" }
  enabled_log { category = "Connection" }
  enabled_log { category = "HostRegistration" }
  enabled_log { category = "AgentHealthStatus" }
}

resource "azurerm_monitor_diagnostic_setting" "dag" {
  count                      = var.log_analytics_workspace_id == null ? 0 : 1
  name                       = "diag-${azurerm_virtual_desktop_application_group.desktop.name}"
  target_resource_id         = azurerm_virtual_desktop_application_group.desktop.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log { category = "Checkpoint" }
  enabled_log { category = "Error" }
  enabled_log { category = "Management" }
}
