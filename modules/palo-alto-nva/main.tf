locals {
  tags = merge(var.common_tags, { Module = "palo-alto-nva", Role = "NGFW" })
}

data "azurerm_key_vault_secret" "auth_code" {
  name         = var.auth_code_kv_secret_name
  key_vault_id = var.bootstrap_kv_id
}

data "azurerm_key_vault_secret" "admin_password" {
  name         = var.admin_password_kv_secret_name
  key_vault_id = var.bootstrap_kv_id
}

resource "azurerm_user_assigned_identity" "panw" {
  name                = "id-${var.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = local.tags
}

resource "azurerm_role_assignment" "panw_kv_secrets_user" {
  scope                = var.bootstrap_kv_id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.panw.principal_id
}

resource "azurerm_public_ip" "mgmt" {
  count               = var.enable_mgmt_public_ip ? 1 : 0
  name                = "pip-${var.name}-mgmt"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = var.zones
  tags                = local.tags
}

resource "azurerm_network_interface" "mgmt" {
  name                = "nic-${var.name}-mgmt"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = local.tags

  ip_configuration {
    name                          = "ipconfig-mgmt"
    subnet_id                     = var.mgmt_subnet_id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.mgmt_ip
    public_ip_address_id          = var.enable_mgmt_public_ip ? azurerm_public_ip.mgmt[0].id : null
  }
}

resource "azurerm_network_interface" "untrust" {
  name                  = "nic-${var.name}-untrust"
  location              = var.location
  resource_group_name   = var.resource_group_name
  ip_forwarding_enabled = true
  tags                  = local.tags

  ip_configuration {
    name                          = "ipconfig-untrust"
    subnet_id                     = var.untrust_subnet_id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.untrust_ip
  }
}

resource "azurerm_network_interface" "trust" {
  name                  = "nic-${var.name}-trust"
  location              = var.location
  resource_group_name   = var.resource_group_name
  ip_forwarding_enabled = true
  tags                  = local.tags

  ip_configuration {
    name                          = "ipconfig-trust"
    subnet_id                     = var.trust_subnet_id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.trust_ip
  }
}

resource "azurerm_marketplace_agreement" "panw" {
  count     = var.accept_marketplace_agreement ? 1 : 0
  publisher = "paloaltonetworks"
  offer     = "vmseries-flex"
  plan      = var.image_sku
}

resource "azurerm_linux_virtual_machine" "panw" {
  name                            = var.name
  location                        = var.location
  resource_group_name             = var.resource_group_name
  size                            = var.vm_size
  admin_username                  = var.admin_username
  admin_password                  = data.azurerm_key_vault_secret.admin_password.value
  disable_password_authentication = false
  zone                            = length(var.zones) > 0 ? var.zones[0] : null
  tags                            = local.tags

  network_interface_ids = [
    azurerm_network_interface.mgmt.id,
    azurerm_network_interface.untrust.id,
    azurerm_network_interface.trust.id,
  ]

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.panw.id]
  }

  os_disk {
    name                 = "osdisk-${var.name}"
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
  }

  plan {
    name      = var.image_sku
    publisher = "paloaltonetworks"
    product   = "vmseries-flex"
  }

  source_image_reference {
    publisher = "paloaltonetworks"
    offer     = "vmseries-flex"
    sku       = var.image_sku
    version   = var.image_version
  }

  boot_diagnostics {}

  custom_data = base64encode(join("\n", [
    "type=dhcp-client",
    "hostname=${var.name}",
    "vm-auth-key=${var.vm_auth_key}",
    "panorama-server=${var.panorama_primary}",
    "panorama-server-2=${var.panorama_secondary}",
    "tplname=${var.panorama_template}",
    "dgname=${var.panorama_device_group}",
    "authcodes=${data.azurerm_key_vault_secret.auth_code.value}",
  ]))

  depends_on = [azurerm_marketplace_agreement.panw]
}

resource "azurerm_monitor_diagnostic_setting" "panw" {
  count                      = var.log_analytics_workspace_id == null ? 0 : 1
  name                       = "diag-${var.name}"
  target_resource_id         = azurerm_linux_virtual_machine.panw.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  metric { category = "AllMetrics" }
}
