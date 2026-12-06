# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
output "resource_group" { value = azurerm_resource_group.this.name }
output "aks_name" { value = module.aks.name }
output "acr_login_server" { value = module.acr.login_server }
output "acr_id" { value = module.acr.id }
output "key_vault_name" { value = module.keyvault.name }
output "app_identity_client_id" { value = module.app_identity.client_id }
output "redis_address" { value = module.redis.address }
output "postgres_server_id" { value = module.postgres.id }
output "postgres_server_name" { value = module.postgres.name }
output "waf_public_ip" { value = module.waf.public_ip }
output "firewall_public_ip" { value = module.hub.firewall_public_ip }
