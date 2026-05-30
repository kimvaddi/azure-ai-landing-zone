output "workspace_id" {
  description = "LAW resource ID Sentinel is onboarded onto."
  value       = azurerm_sentinel_log_analytics_workspace_onboarding.this.workspace_id
}

output "connectors_enabled" {
  description = "Map of connector name => enabled."
  value = {
    mde            = var.enable_mde_connector
    entra_id       = var.enable_entra_connector
    defender_cloud = var.enable_defender_connector
    threat_intel   = var.enable_threat_intel_connector
  }
}
