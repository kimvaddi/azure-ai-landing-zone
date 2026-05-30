locals {
  rg_name   = "rg-cto-${var.environment}-${var.location_short}-spoke"
  vnet_name = "vnet-cto-${var.environment}-${var.location_short}-spoke"
  rt_name   = "rt-cto-${var.environment}-${var.location_short}-spoke"
  tags      = merge(var.common_tags, { Module = "network-spoke" })

  service_tag_bypasses = {
    "bypass-avd-control"   = "WindowsVirtualDesktop"
    "bypass-azure-cloud"   = "AzureCloud.${var.region_service_tag_suffix}"
    "bypass-azure-monitor" = "AzureMonitor"
    "bypass-storage"       = "Storage.${var.region_service_tag_suffix}"
    "bypass-keyvault"      = "AzureKeyVault.${var.region_service_tag_suffix}"
    "bypass-aad"           = "AzureActiveDirectory"
  }
}

resource "azurerm_resource_group" "spoke" {
  name     = local.rg_name
  location = var.location
  tags     = local.tags
}

resource "azurerm_virtual_network" "spoke" {
  name                = local.vnet_name
  location            = azurerm_resource_group.spoke.location
  resource_group_name = azurerm_resource_group.spoke.name
  address_space       = [var.spoke_vnet_cidr]
  dns_servers         = var.dns_servers
  tags                = local.tags
}

resource "azurerm_subnet" "avd" {
  name                 = "AVD-SNET"
  resource_group_name  = azurerm_resource_group.spoke.name
  virtual_network_name = azurerm_virtual_network.spoke.name
  address_prefixes     = [var.subnet_cidrs.avd]
}

resource "azurerm_subnet" "opm" {
  name                 = "OPM-SNET"
  resource_group_name  = azurerm_resource_group.spoke.name
  virtual_network_name = azurerm_virtual_network.spoke.name
  address_prefixes     = [var.subnet_cidrs.opm]
}

resource "azurerm_subnet" "pe" {
  name                              = "PE-SNET"
  resource_group_name               = azurerm_resource_group.spoke.name
  virtual_network_name              = azurerm_virtual_network.spoke.name
  address_prefixes                  = [var.subnet_cidrs.pe]
  private_endpoint_network_policies = "Disabled"
}

# Route table — forces 0/0 to NGFW with service-tag bypasses
resource "azurerm_route_table" "spoke" {
  name                          = local.rt_name
  location                      = azurerm_resource_group.spoke.location
  resource_group_name           = azurerm_resource_group.spoke.name
  bgp_route_propagation_enabled = false
  tags                          = local.tags
}

resource "azurerm_route" "default" {
  name                   = "default-to-nva"
  resource_group_name    = azurerm_resource_group.spoke.name
  route_table_name       = azurerm_route_table.spoke.name
  address_prefix         = "0.0.0.0/0"
  next_hop_type          = "VirtualAppliance"
  next_hop_in_ip_address = var.next_hop_ip
}

resource "azurerm_route" "service_tag_bypass" {
  for_each            = local.service_tag_bypasses
  name                = each.key
  resource_group_name = azurerm_resource_group.spoke.name
  route_table_name    = azurerm_route_table.spoke.name
  address_prefix      = each.value
  next_hop_type       = "Internet"
}

resource "azurerm_route" "to_ERHUB" {
  count                  = length(var.ERHUB_cidrs)
  name                   = "to-ERHUB-${count.index}"
  resource_group_name    = azurerm_resource_group.spoke.name
  route_table_name       = azurerm_route_table.spoke.name
  address_prefix         = var.ERHUB_cidrs[count.index]
  next_hop_type          = "VirtualAppliance"
  next_hop_in_ip_address = var.next_hop_ip
}

resource "azurerm_route" "to_onprem" {
  count                  = length(var.onprem_cidrs)
  name                   = "to-onprem-${count.index}"
  resource_group_name    = azurerm_resource_group.spoke.name
  route_table_name       = azurerm_route_table.spoke.name
  address_prefix         = var.onprem_cidrs[count.index]
  next_hop_type          = "VirtualAppliance"
  next_hop_in_ip_address = var.next_hop_ip
}

resource "azurerm_subnet_route_table_association" "avd" {
  subnet_id      = azurerm_subnet.avd.id
  route_table_id = azurerm_route_table.spoke.id
}

resource "azurerm_subnet_route_table_association" "opm" {
  subnet_id      = azurerm_subnet.opm.id
  route_table_id = azurerm_route_table.spoke.id
}
# PE-SNET intentionally has NO UDR — would break PE flows

# NSGs
resource "azurerm_network_security_group" "avd" {
  name                = "nsg-avd-snet"
  location            = azurerm_resource_group.spoke.location
  resource_group_name = azurerm_resource_group.spoke.name
  tags                = local.tags

  security_rule {
    name                       = "AllowVnetInbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = "VirtualNetwork"
  }

  security_rule {
    name                       = "AllowAVDControlOut"
    priority                   = 110
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "WindowsVirtualDesktop"
  }

  security_rule {
    name                       = "AllowAzureCloudOut"
    priority                   = 120
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "AzureCloud.${var.region_service_tag_suffix}"
  }

  security_rule {
    name                       = "AllowStorageOut"
    priority                   = 130
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "445"
    source_address_prefix      = "*"
    destination_address_prefix = "Storage.${var.region_service_tag_suffix}"
  }

  security_rule {
    name                       = "AllowKVOut"
    priority                   = 140
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "AzureKeyVault.${var.region_service_tag_suffix}"
  }

  security_rule {
    name                       = "AllowMonitorOut"
    priority                   = 150
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "AzureMonitor"
  }

  security_rule {
    name                       = "AllowAADOut"
    priority                   = 160
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "AzureActiveDirectory"
  }

  security_rule {
    name                       = "AllowDNSOut"
    priority                   = 170
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Udp"
    source_port_range          = "*"
    destination_port_range     = "53"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "DenyAllInbound"
    priority                   = 4000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "DenyAllOutbound"
    priority                   = 4000
    direction                  = "Outbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_network_security_group" "opm" {
  name                = "nsg-opm-snet"
  location            = azurerm_resource_group.spoke.location
  resource_group_name = azurerm_resource_group.spoke.name
  tags                = local.tags

  security_rule {
    name                       = "AllowVnetInbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = "VirtualNetwork"
  }

  security_rule {
    name                       = "DenyAllInbound"
    priority                   = 4000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_network_security_group" "pe" {
  name                = "nsg-pe-snet"
  location            = azurerm_resource_group.spoke.location
  resource_group_name = azurerm_resource_group.spoke.name
  tags                = local.tags

  security_rule {
    name                       = "AllowVnetInbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = "VirtualNetwork"
  }

  security_rule {
    name                       = "DenyAllInbound"
    priority                   = 4000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "avd" {
  subnet_id                 = azurerm_subnet.avd.id
  network_security_group_id = azurerm_network_security_group.avd.id
}

resource "azurerm_subnet_network_security_group_association" "opm" {
  subnet_id                 = azurerm_subnet.opm.id
  network_security_group_id = azurerm_network_security_group.opm.id
}

resource "azurerm_subnet_network_security_group_association" "pe" {
  subnet_id                 = azurerm_subnet.pe.id
  network_security_group_id = azurerm_network_security_group.pe.id
}

# NSG flow logs
resource "azurerm_network_watcher_flow_log" "avd" {
  count                     = var.enable_nsg_flow_logs && var.network_watcher_name != null ? 1 : 0
  name                      = "fl-${azurerm_network_security_group.avd.name}"
  network_watcher_name      = var.network_watcher_name
  resource_group_name       = var.network_watcher_resource_group_name
  network_security_group_id = azurerm_network_security_group.avd.id
  storage_account_id        = var.flow_logs_storage_account_id
  enabled                   = true
  version                   = 2

  retention_policy {
    enabled = true
    days    = 30
  }

  traffic_analytics {
    enabled               = true
    workspace_id          = var.log_analytics_workspace_workspace_id
    workspace_region      = var.location
    workspace_resource_id = var.log_analytics_workspace_id
    interval_in_minutes   = 10
  }
}

resource "azurerm_monitor_diagnostic_setting" "spoke_vnet" {
  count                      = var.log_analytics_workspace_id == null ? 0 : 1
  name                       = "diag-${local.vnet_name}"
  target_resource_id         = azurerm_virtual_network.spoke.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log { category = "VMProtectionAlerts" }
  metric { category = "AllMetrics" }
}
