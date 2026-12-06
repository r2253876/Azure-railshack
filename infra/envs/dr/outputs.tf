# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
output "resource_group" { value = azurerm_resource_group.this.name }
output "aks_name" { value = module.aks.name }
output "key_vault_name" { value = module.keyvault.name }
output "postgres_replica_name" { value = try(azurerm_postgresql_flexible_server.replica[0].name, null) }
