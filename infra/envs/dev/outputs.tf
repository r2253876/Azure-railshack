# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
# Non-secret values the pipeline copies into gitops/envs/dev/infra-values.yaml.
output "resource_group" { value = azurerm_resource_group.this.name }
output "aks_name" { value = module.aks.name }
output "acr_login_server" { value = module.acr.login_server }
output "acr_name" { value = module.acr.name }
output "key_vault_name" { value = module.keyvault.name }
output "tenant_id" { value = data.azurerm_client_config.current.tenant_id }
output "app_identity_client_id" { value = module.app_identity.client_id }
output "redis_address" { value = module.redis.address }
output "postgres_fqdn" { value = module.postgres.fqdn }
output "postgres_server_name" { value = module.postgres.name }
output "nat_public_ip" { value = module.network.nat_public_ip }
output "data_subnet_cidrs" { value = ["10.10.4.0/24", "10.10.5.0/24"] }
