# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
# DISASTER RECOVERY standby in South India (paired region of Central India) — "pilot light".
# Always on (cheap): network, private DNS, Key Vault, a small AKS cluster with Argo CD,
# and (optionally) a PostgreSQL cross-region read replica.
# At failover: scale AKS up, promote the replica (or geo-restore), create the Redis cache,
# point DNS / Front Door at the DR gateway. Steps are in the runbook, Part J.
data "azurerm_client_config" "current" {}

data "terraform_remote_state" "prod" {
  backend = "azurerm"
  config = {
    resource_group_name  = var.state_resource_group
    storage_account_name = var.state_storage_account
    container_name       = "tfstate"
    key                  = "railshack-prod.tfstate"
    use_azuread_auth     = true
    use_oidc             = true
  }
  # Placeholders let "terraform plan" run before prod exists (dry run).
  defaults = {
    acr_id             = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-placeholder/providers/Microsoft.ContainerRegistry/registries/acrplaceholder"
    postgres_server_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-placeholder/providers/Microsoft.DBforPostgreSQL/flexibleServers/psql-placeholder"
  }
}

resource "random_string" "suffix" {
  length  = 5
  special = false
  upper   = false
}

locals {
  env    = "dr"
  region = "sin" # South India
  name   = "railshack-${local.env}-${local.region}"
  short  = "rs${local.env}${random_string.suffix.result}"
  tags = {
    application   = "railshack"
    environment   = "prod-dr"
    owner         = var.owner_email
    "cost-center" = var.cost_center
    managed-by    = "terraform"
  }
}

resource "azurerm_resource_group" "this" {
  name     = "rg-${local.name}"
  location = var.location
  tags     = local.tags
}

module "network" {
  source                = "../../modules/network"
  name                  = local.name
  location              = var.location
  resource_group_name   = azurerm_resource_group.this.name
  address_space         = "10.30.0.0/16"
  subnets               = { aks = "10.30.0.0/22", private_endpoints = "10.30.4.0/24", postgres = "10.30.5.0/24", appgw = "10.30.6.0/24" }
  allowed_ingress_cidrs = ["10.30.6.0/24"]
  egress_mode           = "nat" # a DR hub firewall can be added the same way as prod
  zones                 = ["1"]
  tags                  = local.tags
}

module "dns" {
  source              = "../../modules/private-dns"
  resource_group_name = azurerm_resource_group.this.name
  zones = [
    "privatelink.vaultcore.azure.net",
    "privatelink.redis.azure.net",
    "${local.name}.private.postgres.database.azure.com",
  ]
  vnet_ids = { spoke = module.network.vnet_id }
  tags     = local.tags
}

module "monitoring" {
  source              = "../../modules/monitoring"
  name                = local.name
  location            = var.location
  resource_group_name = azurerm_resource_group.this.name
  daily_quota_gb      = 2
  aks_cluster_id      = module.aks.id
  aks_cluster_name    = module.aks.name
  alert_emails        = var.alert_emails
  key_vault_id        = module.keyvault.id
  key_vault_ready     = module.keyvault.ready
  tags                = local.tags
}

module "keyvault" {
  source                     = "../../modules/keyvault"
  name                       = "kv-${local.short}"
  location                   = var.location
  resource_group_name        = azurerm_resource_group.this.name
  sku_name                   = "premium"
  private_endpoint_subnet_id = module.network.private_endpoints_subnet_id
  private_dns_zone_id        = module.dns.zone_ids["privatelink.vaultcore.azure.net"]
  secret_readers             = { app = module.app_identity.principal_id }
  log_analytics_workspace_id = module.monitoring.log_analytics_workspace_id
  tags                       = local.tags
}

module "aks" {
  source                     = "../../modules/aks"
  name                       = local.name
  location                   = var.location
  resource_group_name        = azurerm_resource_group.this.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_tier                   = "Standard"
  subnet_id                  = module.network.aks_subnet_id
  zones                      = ["1"]
  private_cluster            = true
  admin_group_object_ids     = [var.aks_admin_group_object_id]
  outbound_type              = "userAssignedNATGateway"
  system_pool                = { vm_size = "Standard_D4ads_v5", min_count = 1, max_count = 3, only_critical_addons = true }
  user_pools                 = { apps = { vm_size = "Standard_D8ads_v5", min_count = var.failover_active ? 3 : 0, max_count = 10, os_disk_size_gb = 128 } }
  istio_revision             = var.istio_revision
  istio_internal_gateway     = true
  log_analytics_workspace_id = module.monitoring.log_analytics_workspace_id
  defender_enabled           = true
  acr_id                     = data.terraform_remote_state.prod.outputs.acr_id
  tags                       = local.tags
}

module "app_identity" {
  source              = "../../modules/workload-identity"
  name                = "${local.name}-app"
  location            = var.location
  resource_group_name = azurerm_resource_group.this.name
  oidc_issuer_url     = module.aks.oidc_issuer_url
  namespace           = "railshack"
  service_accounts    = ["auth", "pnr", "booking-history", "otel-collector"]
  tags                = local.tags
}

# Cross-region read replica: data is copied continuously (typically seconds behind).
# Promote it at failover. Off = rely on geo-restore from geo-redundant backups (RPO < 1 hour).
resource "azurerm_postgresql_flexible_server" "replica" {
  count                         = var.enable_pg_replica ? 1 : 0
  name                          = "psql-${local.name}-replica"
  location                      = var.location
  resource_group_name           = azurerm_resource_group.this.name
  create_mode                   = "Replica"
  source_server_id              = data.terraform_remote_state.prod.outputs.postgres_server_id
  delegated_subnet_id           = module.network.postgres_subnet_id
  private_dns_zone_id           = module.dns.zone_ids["${local.name}.private.postgres.database.azure.com"]
  public_network_access_enabled = false
  sku_name                      = "GP_Standard_D4ds_v5"
  version                       = "16"
  storage_mb                    = 131072
  tags                          = local.tags
  lifecycle {
    ignore_changes = [create_mode, source_server_id] # after promotion the server stands alone
  }
}

# The cache is created only during a failover: Redis is a cache and refills from PostgreSQL.
module "redis" {
  count                      = var.failover_active ? 1 : 0
  source                     = "../../modules/redis"
  name                       = local.name
  location                   = var.location
  resource_group_name        = azurerm_resource_group.this.name
  resource_group_id          = azurerm_resource_group.this.id
  sku_name                   = "Balanced_B5"
  high_availability          = true
  private_endpoint_subnet_id = module.network.private_endpoints_subnet_id
  private_dns_zone_id        = module.dns.zone_ids["privatelink.redis.azure.net"]
  key_vault_id               = module.keyvault.id
  key_vault_ready            = module.keyvault.ready
  tags                       = local.tags
}

module "waf" {
  count                      = var.failover_active ? 1 : 0
  source                     = "../../modules/appgw-waf"
  name                       = local.name
  location                   = var.location
  resource_group_name        = azurerm_resource_group.this.name
  subnet_id                  = module.network.appgw_subnet_id
  zones                      = ["1"]
  backend_ip                 = var.istio_internal_gateway_ip
  host_name                  = var.app_host_name
  log_analytics_workspace_id = module.monitoring.log_analytics_workspace_id
  tags                       = local.tags
}
