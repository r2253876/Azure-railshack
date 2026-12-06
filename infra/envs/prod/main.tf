# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
# PRODUCTION environment — DRY RUN ONLY for now.
# The pipeline runs "terraform plan" + Infracost for prod and refuses "apply" (see
# .github/workflows/infra.yml). Same shared modules as dev, production-grade settings:
# hub firewall, private cluster, WAF, zone-redundant HA database, Premium registry with
# geo-replication, HSM-backed Key Vault, Defender, Deny-mode policies.
data "azurerm_client_config" "current" {}

resource "random_string" "suffix" {
  length  = 5
  special = false
  upper   = false
}

locals {
  env    = "prod"
  region = "cin"
  name   = "railshack-${local.env}-${local.region}"
  short  = "rs${local.env}${random_string.suffix.result}"
  tags = {
    application   = "railshack"
    environment   = local.env
    owner         = var.owner_email
    "cost-center" = var.cost_center
    managed-by    = "terraform"
    criticality   = "high"
  }
}

resource "azurerm_resource_group" "hub" {
  name     = "rg-railshack-hub-${local.region}"
  location = var.location
  tags     = local.tags
}

resource "azurerm_resource_group" "this" {
  name     = "rg-${local.name}"
  location = var.location
  tags     = local.tags
}

# ---------- Hub: Azure Firewall for all outbound traffic ----------
module "hub" {
  source                     = "../../modules/hub"
  name                       = "railshack-hub-${local.region}"
  location                   = var.location
  resource_group_name        = azurerm_resource_group.hub.name
  address_space              = "10.100.0.0/22"
  firewall_sku               = var.firewall_sku
  spoke_address_spaces       = ["10.20.0.0/16"]
  spoke_vnet_ids             = { prod = module.network.vnet_id }
  log_analytics_workspace_id = module.monitoring.log_analytics_workspace_id
  tags                       = local.tags
}

module "network" {
  source                = "../../modules/network"
  name                  = local.name
  location              = var.location
  resource_group_name   = azurerm_resource_group.this.name
  address_space         = "10.20.0.0/16"
  subnets               = { aks = "10.20.0.0/22", private_endpoints = "10.20.4.0/24", postgres = "10.20.5.0/24", appgw = "10.20.6.0/24" }
  allowed_ingress_cidrs = ["10.20.6.0/24"] # only the Application Gateway may reach the Istio gateway
  egress_mode           = "firewall"
  firewall_private_ip   = module.hub.firewall_private_ip
  peer_to_hub           = true
  hub_vnet_id           = module.hub.vnet_id
  zones                 = ["1", "2", "3"]
  tags                  = local.tags
}

module "dns" {
  source              = "../../modules/private-dns"
  resource_group_name = azurerm_resource_group.this.name
  zones = [
    "privatelink.vaultcore.azure.net",
    "privatelink.redis.azure.net",
    "privatelink.azurecr.io",
    "${local.name}.private.postgres.database.azure.com",
  ]
  vnet_ids = { spoke = module.network.vnet_id, hub = module.hub.vnet_id }
  tags     = local.tags
}

module "monitoring" {
  source                    = "../../modules/monitoring"
  name                      = local.name
  location                  = var.location
  resource_group_name       = azurerm_resource_group.this.name
  log_retention_days        = 90
  daily_quota_gb            = 20
  container_logs_basic_plan = true
  trace_sampling_percentage = 10 # keep 10% of traces: enough to debug, 90% cheaper
  aks_cluster_id            = module.aks.id
  aks_cluster_name          = module.aks.name
  alert_emails              = var.alert_emails
  key_vault_id              = module.keyvault.id
  key_vault_ready           = module.keyvault.ready
  tags                      = local.tags
}

module "acr" {
  source                        = "../../modules/acr"
  name                          = "acr${local.short}"
  location                      = var.location
  resource_group_name           = azurerm_resource_group.this.name
  sku                           = "Premium"
  public_network_access_enabled = false
  geo_replication_locations     = [var.dr_location] # images are already in the DR region
  private_endpoint_enabled      = true
  private_endpoint_subnet_id    = module.network.private_endpoints_subnet_id
  private_dns_zone_id           = module.dns.zone_ids["privatelink.azurecr.io"]
  log_analytics_workspace_id    = module.monitoring.log_analytics_workspace_id
  tags                          = local.tags
}

module "keyvault" {
  source                        = "../../modules/keyvault"
  name                          = "kv-${local.short}"
  location                      = var.location
  resource_group_name           = azurerm_resource_group.this.name
  sku_name                      = "premium" # HSM-backed keys
  public_network_access_enabled = false     # prod apply must run on self-hosted runners inside the VNet
  private_endpoint_subnet_id    = module.network.private_endpoints_subnet_id
  private_dns_zone_id           = module.dns.zone_ids["privatelink.vaultcore.azure.net"]
  secret_readers                = { app = module.app_identity.principal_id }
  log_analytics_workspace_id    = module.monitoring.log_analytics_workspace_id
  tags                          = local.tags
}

module "aks" {
  source                     = "../../modules/aks"
  name                       = local.name
  location                   = var.location
  resource_group_name        = azurerm_resource_group.this.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  kubernetes_version         = var.kubernetes_version
  sku_tier                   = "Standard" # financially backed uptime SLA + cost analysis
  subnet_id                  = module.network.aks_subnet_id
  route_table_id             = module.network.route_table_id
  zones                      = ["1", "2", "3"]
  private_cluster            = true
  admin_group_object_ids     = [var.aks_admin_group_object_id]
  outbound_type              = "userDefinedRouting"
  system_pool                = { vm_size = "Standard_D4ads_v5", min_count = 3, max_count = 4, only_critical_addons = true }
  user_pools                 = { apps = { vm_size = "Standard_D8ads_v5", min_count = 3, max_count = 10, os_disk_size_gb = 128 } }
  istio_revision             = var.istio_revision
  istio_internal_gateway     = true
  istio_external_gateway     = false
  log_analytics_workspace_id = module.monitoring.log_analytics_workspace_id
  defender_enabled           = true
  acr_id                     = module.acr.id
  tags                       = local.tags
  depends_on                 = [module.network, module.hub]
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

module "postgres" {
  source                     = "../../modules/postgres"
  name                       = local.name
  location                   = var.location
  resource_group_name        = azurerm_resource_group.this.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "GP_Standard_D4ds_v5"
  storage_mb                 = 131072
  backup_retention_days      = 35
  geo_redundant_backup       = true # backups copied to South India (paired region) for DR
  high_availability          = true # zone-redundant standby, automatic failover
  zone                       = "1"
  standby_zone               = "2"
  delegated_subnet_id        = module.network.postgres_subnet_id
  private_dns_zone_id        = module.dns.zone_ids["${local.name}.private.postgres.database.azure.com"]
  key_vault_id               = module.keyvault.id
  key_vault_ready            = module.keyvault.ready
  log_analytics_workspace_id = module.monitoring.log_analytics_workspace_id
  tags                       = local.tags
}

module "redis" {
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

resource "random_password" "auth_secret" {
  length  = 48
  special = false
}
resource "azurerm_key_vault_secret" "auth_secret" {
  name         = "auth-secret"
  key_vault_id = module.keyvault.id
  value        = random_password.auth_secret.result
  depends_on   = [module.keyvault]
}

module "waf" {
  source                     = "../../modules/appgw-waf"
  name                       = local.name
  location                   = var.location
  resource_group_name        = azurerm_resource_group.this.name
  subnet_id                  = module.network.appgw_subnet_id
  min_capacity               = 2
  max_capacity               = 10
  backend_ip                 = var.istio_internal_gateway_ip
  host_name                  = var.app_host_name
  certificate_secret_id      = var.tls_certificate_secret_id
  key_vault_id               = module.keyvault.id
  ddos_ip_protection         = true
  log_analytics_workspace_id = module.monitoring.log_analytics_workspace_id
  tags                       = local.tags
}

# Microsoft Defender for Cloud plans (subscription-wide).
resource "azurerm_security_center_subscription_pricing" "plans" {
  for_each      = var.enable_defender_plans ? toset(["Containers", "KeyVaults", "OpenSourceRelationalDatabases", "Arm"]) : toset([])
  tier          = "Standard"
  resource_type = each.value
}

module "finops" {
  source                      = "../../modules/finops"
  name                        = local.name
  location                    = var.location
  resource_group_name         = azurerm_resource_group.this.name
  resource_group_id           = azurerm_resource_group.this.id
  subscription_id             = var.subscription_id
  monthly_budget              = var.monthly_budget
  budget_start_date           = var.budget_start_date
  alert_emails                = var.alert_emails
  action_group_id             = module.monitoring.action_group_id
  create_anomaly_alert        = var.subscription_id != var.dev_subscription_id # one per subscription
  cost_export_enabled         = true
  export_storage_account_name = "stcost${local.short}"
  tags                        = local.tags
}

module "policy" {
  source                             = "../../modules/policy"
  resource_group_id                  = azurerm_resource_group.this.id
  location                           = var.location
  pod_security_effect                = "Deny"
  regulatory_initiative_display_name = var.regulatory_initiative_display_name
}
