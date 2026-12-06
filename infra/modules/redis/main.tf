# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
# Azure Managed Redis (replaces Azure Cache for Redis, which is retiring).
# Created with the AzAPI provider (direct ARM API) because it exposes every setting.
# TLS only (port 10000), Enterprise clustering policy (single endpoint, works with simple clients),
# no public access: reached through a private endpoint.
locals {
  api = "2025-07-01"
}

resource "azapi_resource" "cluster" {
  type      = "Microsoft.Cache/redisEnterprise@${local.api}"
  name      = "redis-${var.name}"
  parent_id = var.resource_group_id
  location  = var.location
  tags      = var.tags
  body = {
    sku = { name = var.sku_name } # e.g. Balanced_B0 (dev), Balanced_B5 (prod)
    properties = {
      minimumTlsVersion   = "1.2"
      highAvailability    = var.high_availability ? "Enabled" : "Disabled"
      publicNetworkAccess = "Disabled"
    }
  }
  response_export_values = ["properties.hostName"]
}

resource "azapi_resource" "database" {
  type      = "Microsoft.Cache/redisEnterprise/databases@${local.api}"
  name      = "default"
  parent_id = azapi_resource.cluster.id
  body = {
    properties = {
      clientProtocol           = "Encrypted"
      port                     = 10000
      clusteringPolicy         = "EnterpriseCluster"
      evictionPolicy           = "AllKeysLRU" # a cache: drop least-recently-used keys when full
      accessKeysAuthentication = "Enabled"
    }
  }
}

resource "azapi_resource_action" "keys" {
  type                   = "Microsoft.Cache/redisEnterprise/databases@${local.api}"
  resource_id            = azapi_resource.database.id
  action                 = "listKeys"
  method                 = "POST"
  response_export_values = ["primaryKey"]
}

resource "azurerm_key_vault_secret" "redis_password" {
  name         = "redis-password"
  key_vault_id = var.key_vault_id
  content_type = "Azure Managed Redis access key"
  value        = azapi_resource_action.keys.output.primaryKey
  depends_on   = [var.key_vault_ready]
}

resource "azurerm_private_endpoint" "this" {
  name                = "pe-redis-${var.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id
  tags                = var.tags
  private_service_connection {
    name                           = "psc-redis-${var.name}"
    private_connection_resource_id = azapi_resource.cluster.id
    subresource_names              = ["redisEnterprise"]
    is_manual_connection           = false
  }
  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [var.private_dns_zone_id]
  }
}
