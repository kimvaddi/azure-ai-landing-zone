locals {
  tags = merge(var.common_tags, { Module = "private-dns" })

  zones_default = [
    "privatelink.file.core.windows.net",
    "privatelink.vaultcore.azure.net",
    "privatelink.wvd.microsoft.com",
    "privatelink-global.wvd.microsoft.com",
  ]
  zones = length(var.zones) == 0 ? local.zones_default : var.zones

  links = {
    for pair in setproduct(local.zones, keys(var.vnet_links)) :
    "${pair[0]}|${pair[1]}" => {
      zone     = pair[0]
      link_key = pair[1]
      vnet_id  = var.vnet_links[pair[1]]
    }
  }
}

resource "azurerm_private_dns_zone" "this" {
  for_each            = toset(local.zones)
  name                = each.value
  resource_group_name = var.resource_group_name
  tags                = local.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "this" {
  for_each              = local.links
  name                  = "link-${each.value.link_key}"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.this[each.value.zone].name
  virtual_network_id    = each.value.vnet_id
  registration_enabled  = false
  tags                  = local.tags
}
