# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
output "vnet_id" { value = azurerm_virtual_network.this.id }
output "vnet_name" { value = azurerm_virtual_network.this.name }
output "aks_subnet_id" { value = azurerm_subnet.aks.id }
output "private_endpoints_subnet_id" { value = azurerm_subnet.private_endpoints.id }
output "postgres_subnet_id" { value = azurerm_subnet.postgres.id }
output "appgw_subnet_id" { value = try(azurerm_subnet.appgw[0].id, null) }
output "nat_public_ip" { value = try(azurerm_public_ip.nat[0].ip_address, null) }
output "route_table_id" { value = try(azurerm_route_table.aks[0].id, null) }
