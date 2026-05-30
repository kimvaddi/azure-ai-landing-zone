locals {
  tags = merge(var.common_tags, { Module = "sentinel" })
}

resource "azurerm_sentinel_log_analytics_workspace_onboarding" "this" {
  workspace_id                 = var.log_analytics_workspace_id
  customer_managed_key_enabled = false
}

# --- recommended data connectors ---

resource "azurerm_sentinel_data_connector_microsoft_defender_advanced_threat_protection" "mde" {
  count                      = var.enable_mde_connector ? 1 : 0
  name                       = "mde-connector"
  log_analytics_workspace_id = var.log_analytics_workspace_id
  depends_on                 = [azurerm_sentinel_log_analytics_workspace_onboarding.this]
}

resource "azurerm_sentinel_data_connector_azure_active_directory" "aad" {
  count                      = var.enable_entra_connector ? 1 : 0
  name                       = "entra-id-connector"
  log_analytics_workspace_id = var.log_analytics_workspace_id
  depends_on                 = [azurerm_sentinel_log_analytics_workspace_onboarding.this]
}

resource "azurerm_sentinel_data_connector_azure_security_center" "asc" {
  count                      = var.enable_defender_connector ? 1 : 0
  name                       = "defender-for-cloud-connector"
  log_analytics_workspace_id = var.log_analytics_workspace_id
  depends_on                 = [azurerm_sentinel_log_analytics_workspace_onboarding.this]
}

resource "azurerm_sentinel_data_connector_threat_intelligence" "ti" {
  count                      = var.enable_threat_intel_connector ? 1 : 0
  name                       = "threat-intel-connector"
  log_analytics_workspace_id = var.log_analytics_workspace_id
  depends_on                 = [azurerm_sentinel_log_analytics_workspace_onboarding.this]
}

# --- starter analytic rules ---

resource "azurerm_sentinel_alert_rule_fusion" "fusion" {
  count                      = var.enable_fusion_rule ? 1 : 0
  name                       = "fusion-rule"
  log_analytics_workspace_id = var.log_analytics_workspace_id
  alert_rule_template_guid   = "f71aba3d-28fb-450b-b192-4e76a83015c8"
  enabled                    = true
  depends_on                 = [azurerm_sentinel_log_analytics_workspace_onboarding.this]
}

resource "azurerm_sentinel_alert_rule_ms_security_incident" "defender_for_cloud" {
  count                      = var.enable_defender_incident_rule ? 1 : 0
  name                       = "defender-for-cloud-incidents"
  log_analytics_workspace_id = var.log_analytics_workspace_id
  product_filter             = "Azure Security Center"
  display_name               = "Create incidents based on Microsoft Defender for Cloud alerts"
  severity_filter            = ["High", "Medium", "Low"]
  depends_on                 = [azurerm_sentinel_data_connector_azure_security_center.asc]
}
