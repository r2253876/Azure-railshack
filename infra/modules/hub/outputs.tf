# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
output "vnet_id" { value = azurerm_virtual_network.hub.id }
output "firewall_private_ip" { value = azurerm_firewall.this.ip_configuration[0].private_ip_address }
output "firewall_public_ip" { value = azurerm_public_ip.firewall.ip_address }
