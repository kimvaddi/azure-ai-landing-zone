locals {
  tags = merge(var.common_tags, { Module = "session-hosts" })
}

data "azurerm_key_vault_secret" "admin_password" {
  name         = var.admin_password_kv_secret_name
  key_vault_id = var.bootstrap_kv_id
}

resource "azurerm_application_security_group" "session_hosts" {
  name                = "asg-${var.name_prefix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = local.tags
}

resource "azurerm_network_interface" "this" {
  count               = var.host_count
  name                = "nic-${var.name_prefix}-${format("%02d", count.index + 1)}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = local.tags

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_network_interface_application_security_group_association" "this" {
  count                         = var.host_count
  network_interface_id          = azurerm_network_interface.this[count.index].id
  application_security_group_id = azurerm_application_security_group.session_hosts.id
}

resource "azurerm_windows_virtual_machine" "this" {
  count                      = var.host_count
  name                       = "${var.name_prefix}-${format("%02d", count.index + 1)}"
  computer_name              = "${var.computer_name_prefix}${format("%02d", count.index + 1)}"
  resource_group_name        = var.resource_group_name
  location                   = var.location
  size                       = var.vm_size
  admin_username             = var.admin_username
  admin_password             = data.azurerm_key_vault_secret.admin_password.value
  network_interface_ids      = [azurerm_network_interface.this[count.index].id]
  license_type               = "Windows_Client"
  patch_mode                 = "AutomaticByPlatform"
  enable_automatic_updates   = true
  encryption_at_host_enabled = true
  secure_boot_enabled        = true
  vtpm_enabled               = true
  zone                       = var.zones != null ? element(var.zones, count.index) : null
  tags                       = local.tags

  identity { type = "SystemAssigned" }

  os_disk {
    name                   = "osdisk-${var.name_prefix}-${format("%02d", count.index + 1)}"
    caching                = "ReadWrite"
    storage_account_type   = var.os_disk_type
    disk_encryption_set_id = var.disk_encryption_set_id
  }

  dynamic "source_image_reference" {
    for_each = var.custom_image_id == null ? [1] : []
    content {
      publisher = var.marketplace_image.publisher
      offer     = var.marketplace_image.offer
      sku       = var.marketplace_image.sku
      version   = var.marketplace_image.version
    }
  }

  source_image_id = var.custom_image_id

  boot_diagnostics {}
}

# AVD agent + bootloader
resource "azurerm_virtual_machine_extension" "avd_agent" {
  count                      = var.host_count
  name                       = "AVDAgentDsc"
  virtual_machine_id         = azurerm_windows_virtual_machine.this[count.index].id
  publisher                  = "Microsoft.Powershell"
  type                       = "DSC"
  type_handler_version       = "2.73"
  auto_upgrade_minor_version = true

  settings = jsonencode({
    modulesUrl            = "https://wvdportalstorageblob.blob.core.windows.net/galleryartifacts/Configuration_1.0.02790.438.zip"
    configurationFunction = "Configuration.ps1\\AddSessionHost"
    properties = {
      hostPoolName          = var.host_pool_name
      registrationInfoToken = var.host_pool_registration_token
      aadJoin               = true
    }
  })

  protected_settings = jsonencode({
    properties = {
      registrationInfoToken = var.host_pool_registration_token
    }
  })

  depends_on = [azurerm_virtual_machine_extension.aad_join]
}

resource "azurerm_virtual_machine_extension" "aad_join" {
  count                      = var.host_count
  name                       = "AADLoginForWindows"
  virtual_machine_id         = azurerm_windows_virtual_machine.this[count.index].id
  publisher                  = "Microsoft.Azure.ActiveDirectory"
  type                       = "AADLoginForWindows"
  type_handler_version       = "2.0"
  auto_upgrade_minor_version = true

  settings = jsonencode({
    mdmId = var.enable_intune_enrollment ? "0000000a-0000-0000-c000-000000000000" : ""
  })
}

resource "azurerm_virtual_machine_extension" "ama" {
  count                      = var.host_count
  name                       = "AzureMonitorWindowsAgent"
  virtual_machine_id         = azurerm_windows_virtual_machine.this[count.index].id
  publisher                  = "Microsoft.Azure.Monitor"
  type                       = "AzureMonitorWindowsAgent"
  type_handler_version       = "1.10"
  auto_upgrade_minor_version = true
}

resource "azurerm_monitor_data_collection_rule_association" "vm_insights" {
  count                   = var.data_collection_rule_id == null ? 0 : var.host_count
  name                    = "dcra-${azurerm_windows_virtual_machine.this[count.index].name}"
  target_resource_id      = azurerm_windows_virtual_machine.this[count.index].id
  data_collection_rule_id = var.data_collection_rule_id

  depends_on = [azurerm_virtual_machine_extension.ama]
}

resource "azurerm_monitor_diagnostic_setting" "vm" {
  count                      = var.log_analytics_workspace_id == null ? 0 : var.host_count
  name                       = "diag-${azurerm_windows_virtual_machine.this[count.index].name}"
  target_resource_id         = azurerm_windows_virtual_machine.this[count.index].id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  metric { category = "AllMetrics" }
}
