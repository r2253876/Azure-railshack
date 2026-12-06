# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
# Private DNS zones so names like myvault.vault.azure.net resolve to private IPs inside the VNet.
resource "azurerm_private_dns_zone" "this" {
  for_each            = toset(var.zones)
  name                = each.value
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

locals {
  links = { for pair in setproduct(var.zones, keys(var.vnet_ids)) : "${pair[0]}|${pair[1]}" => { zone = pair[0], vnet = pair[1] } }
}

resource "azurerm_private_dns_zone_virtual_network_link" "this" {
  for_each              = local.links
  name                  = "link-${each.value.vnet}"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.this[each.value.zone].name
  virtual_network_id    = var.vnet_ids[each.value.vnet]
  registration_enabled  = false
  tags                  = var.tags
}
