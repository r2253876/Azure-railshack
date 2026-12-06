# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
# DEV environment ("basic dev"): same shared modules as prod, smaller and cheaper settings.
# Differences from prod are deliberate FinOps choices and are listed in the runbook.
data "azurerm_client_config" "current" {}

resource "random_string" "suffix" {
  length  = 5
  special = false
  upper   = false
}

locals {
  env    = "dev"
  region = "cin" # Central India
  name   = "railshack-${local.env}-${local.region}"
  short  = "rs${local.env}${random_string.suffix.result}" # for globally unique names (KV, ACR)
  tags = {
    application   = "railshack"
    environment   = local.env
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
  address_space         = "10.10.0.0/16"
  subnets               = { aks = "10.10.0.0/22", private_endpoints = "10.10.4.0/24", postgres = "10.10.5.0/24" }
  allowed_ingress_cidrs = var.admin_ip_ranges # dev has no WAF: only your office / VPN IPs can open the app
  egress_mode           = "nat"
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
  source                    = "../../modules/monitoring"
  name                      = local.name
  location                  = var.location
  resource_group_name       = azurerm_resource_group.this.name
  log_retention_days        = 30
  daily_quota_gb            = 2 # FinOps: dev can never ingest more than 2 GB of logs a day
  container_logs_basic_plan = true
  trace_sampling_percentage = 100
  aks_cluster_id            = module.aks.id
  aks_cluster_name          = module.aks.name
  alert_emails              = [var.owner_email]
  key_vault_id              = module.keyvault.id
  key_vault_ready           = module.keyvault.ready
  tags                      = local.tags
}

module "acr" {
  source                     = "../../modules/acr"
  name                       = "acr${local.short}"
  location                   = var.location
  resource_group_name        = azurerm_resource_group.this.name
  sku                        = "Basic" # FinOps: ~$5/month; prod uses Premium
  pushers                    = { ci = data.azurerm_client_config.current.object_id }
  log_analytics_workspace_id = module.monitoring.log_analytics_workspace_id
  tags                       = local.tags
}

module "keyvault" {
  source                        = "../../modules/keyvault"
  name                          = "kv-${local.short}"
  location                      = var.location
  resource_group_name           = azurerm_resource_group.this.name
  sku_name                      = "standard"
  public_network_access_enabled = true # firewall still denies everyone except admin_ip_ranges + the pipeline runner
  allowed_ip_ranges             = concat(var.admin_ip_ranges, var.runner_ip == "" ? [] : ["${var.runner_ip}/32"])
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
  sku_tier                   = "Free" # FinOps: no uptime SLA needed in dev
  subnet_id                  = module.network.aks_subnet_id
  zones                      = ["1", "2", "3"]
  private_cluster            = false # dev: public API, but only from admin_ip_ranges and only with Entra ID login
  api_authorized_ip_ranges   = var.admin_ip_ranges
  admin_group_object_ids     = [var.aks_admin_group_object_id]
  outbound_type              = "userAssignedNATGateway"
  system_pool                = { vm_size = "Standard_D4ads_v5", min_count = 1, max_count = 2, only_critical_addons = false }
  user_pools                 = { spot = { vm_size = "Standard_D4ads_v5", min_count = 0, max_count = 3, spot = true } }
  istio_revision             = var.istio_revision
  istio_external_gateway     = true # dev: public Istio gateway, locked to admin_ip_ranges by the subnet NSG
  istio_internal_gateway     = false
  log_analytics_workspace_id = module.monitoring.log_analytics_workspace_id
  defender_enabled           = false # FinOps: Defender sensor on in prod; free CSPM still scans dev
  acr_id                     = module.acr.id
  tags                       = local.tags
  depends_on                 = [module.network]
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
  sku_name                   = "B_Standard_B1ms" # FinOps: burstable, can be stopped at night
  storage_mb                 = 32768
  backup_retention_days      = 7
  geo_redundant_backup       = false
  high_availability          = false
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
  sku_name                   = "Balanced_B0" # smallest size, no replica (it is only a cache)
  high_availability          = false
  private_endpoint_subnet_id = module.network.private_endpoints_subnet_id
  private_dns_zone_id        = module.dns.zone_ids["privatelink.redis.azure.net"]
  key_vault_id               = module.keyvault.id
  key_vault_ready            = module.keyvault.ready
  tags                       = local.tags
}

# Token signing key for the auth service (replaces the Helm-generated Kubernetes Secret).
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

module "finops" {
  source               = "../../modules/finops"
  name                 = local.name
  location             = var.location
  resource_group_name  = azurerm_resource_group.this.name
  resource_group_id    = azurerm_resource_group.this.id
  subscription_id      = var.subscription_id
  monthly_budget       = var.monthly_budget
  budget_start_date    = var.budget_start_date
  alert_emails         = [var.owner_email]
  action_group_id      = module.monitoring.action_group_id
  create_anomaly_alert = true
  cost_export_enabled  = false
  tags                 = local.tags
}

module "policy" {
  source              = "../../modules/policy"
  resource_group_id   = azurerm_resource_group.this.id
  location            = var.location
  pod_security_effect = "Audit" # report only in dev
}
