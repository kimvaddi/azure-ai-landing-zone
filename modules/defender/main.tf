locals {
  tags = merge(var.common_tags, { Module = "defender" })

  plans = {
    VirtualMachines               = var.enable_servers_p2 ? { tier = "Standard", subplan = "P2" } : null
    StorageAccounts               = var.enable_storage ? { tier = "Standard", subplan = "DefenderForStorageV2" } : null
    KeyVaults                     = var.enable_key_vaults ? { tier = "Standard", subplan = null } : null
    Arm                           = var.enable_arm ? { tier = "Standard", subplan = null } : null
    AppServices                   = var.enable_app_services ? { tier = "Standard", subplan = null } : null
    Containers                    = var.enable_containers ? { tier = "Standard", subplan = null } : null
    CloudPosture                  = var.enable_cspm ? { tier = "Standard", subplan = null } : null
    OpenSourceRelationalDatabases = var.enable_open_source_dbs ? { tier = "Standard", subplan = null } : null
    AI                            = var.enable_ai_services ? { tier = "Standard", subplan = null } : null
  }

  active_plans = { for k, v in local.plans : k => v if v != null }
}

resource "azurerm_security_center_subscription_pricing" "this" {
  for_each      = local.active_plans
  tier          = each.value.tier
  resource_type = each.key
  subplan       = each.value.subplan
}

resource "azurerm_security_center_contact" "this" {
  count               = var.security_contact_email == null ? 0 : 1
  name                = "default"
  email               = var.security_contact_email
  phone               = var.security_contact_phone
  alert_notifications = true
  alerts_to_admins    = true
}

resource "azurerm_security_center_auto_provisioning" "this" {
  count          = var.enable_auto_provisioning ? 1 : 0
  auto_provision = "On"
}

resource "azurerm_security_center_setting" "mcas" {
  count        = var.enable_mcas_integration ? 1 : 0
  setting_name = "MCAS"
  enabled      = true
}

resource "azurerm_security_center_setting" "wdatp" {
  count        = var.enable_wdatp_integration ? 1 : 0
  setting_name = "WDATP"
  enabled      = true
}
