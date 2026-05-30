locals {
  tags = merge(var.common_tags, { Module = "avd-storage" })
}

resource "azurerm_storage_account" "fslogix" {
  name                              = var.storage_account_name
  location                          = var.location
  resource_group_name               = var.resource_group_name
  account_kind                      = "FileStorage"
  account_tier                      = "Premium"
  account_replication_type          = "ZRS"
  https_traffic_only_enabled        = true
  min_tls_version                   = "TLS1_2"
  allow_nested_items_to_be_public   = false
  public_network_access_enabled     = false
  shared_access_key_enabled         = false
  default_to_oauth_authentication   = true
  infrastructure_encryption_enabled = true
  cross_tenant_replication_enabled  = false
  tags                              = local.tags

  azure_files_authentication {
    directory_type = "AADKERB"
  }

  network_rules {
    default_action             = "Deny"
    bypass                     = ["AzureServices"]
    virtual_network_subnet_ids = var.allowed_subnet_ids
  }

  dynamic "customer_managed_key" {
    for_each = var.storage_cmk_id == null ? [] : [1]
    content {
      key_vault_key_id          = var.storage_cmk_id
      user_assigned_identity_id = var.storage_cmk_uai_id
    }
  }

  dynamic "identity" {
    for_each = var.storage_cmk_uai_id == null ? [] : [1]
    content {
      type         = "UserAssigned"
      identity_ids = [var.storage_cmk_uai_id]
    }
  }
}

resource "azurerm_storage_share" "fslogix" {
  name                 = var.file_share_name
  storage_account_name = azurerm_storage_account.fslogix.name
  quota                = var.share_quota_gib
  enabled_protocol     = "SMB"
  access_tier          = "Premium"
}

resource "azurerm_private_endpoint" "fslogix" {
  name                = "pe-${var.storage_account_name}-file"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id
  tags                = local.tags

  private_service_connection {
    name                           = "psc-${var.storage_account_name}-file"
    private_connection_resource_id = azurerm_storage_account.fslogix.id
    subresource_names              = ["file"]
    is_manual_connection           = false
  }

  dynamic "private_dns_zone_group" {
    for_each = var.private_dns_zone_ids == null ? [] : [1]
    content {
      name                 = "pdzg-${var.storage_account_name}-file"
      private_dns_zone_ids = var.private_dns_zone_ids
    }
  }
}

# Role assignments — AVD users and admins access the SMB share
resource "azurerm_role_assignment" "users_smb_contrib" {
  count                = var.avd_users_group_object_id == null ? 0 : 1
  scope                = azurerm_storage_account.fslogix.id
  role_definition_name = "Storage File Data SMB Share Contributor"
  principal_id         = var.avd_users_group_object_id
}

resource "azurerm_role_assignment" "admins_smb_elevated" {
  count                = var.avd_admins_group_object_id == null ? 0 : 1
  scope                = azurerm_storage_account.fslogix.id
  role_definition_name = "Storage File Data SMB Share Elevated Contributor"
  principal_id         = var.avd_admins_group_object_id
}

resource "azurerm_monitor_diagnostic_setting" "storage" {
  name                       = "diag-${var.storage_account_name}"
  target_resource_id         = "${azurerm_storage_account.fslogix.id}/fileServices/default"
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log { category = "StorageRead" }
  enabled_log { category = "StorageWrite" }
  enabled_log { category = "StorageDelete" }
  metric { category = "Transaction" }
}
