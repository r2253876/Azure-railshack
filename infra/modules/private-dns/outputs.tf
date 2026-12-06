# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
output "zone_ids" { value = { for k, z in azurerm_private_dns_zone.this : k => z.id } }
