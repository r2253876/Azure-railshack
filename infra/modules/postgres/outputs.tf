# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
output "id" { value = azurerm_postgresql_flexible_server.this.id }
output "name" { value = azurerm_postgresql_flexible_server.this.name }
output "fqdn" { value = azurerm_postgresql_flexible_server.this.fqdn }
