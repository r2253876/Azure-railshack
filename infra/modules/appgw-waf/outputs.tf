# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
output "public_ip" { value = azurerm_public_ip.this.ip_address }
output "id" { value = azurerm_application_gateway.this.id }
