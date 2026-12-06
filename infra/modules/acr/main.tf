# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
# Azure Container Registry. Admin user off, anonymous pull off, Entra ID sign-in only.
# Premium (prod) adds private endpoint, geo-replication to the DR region and retention policies.
resource "azurerm_container_registry" "this" {
  name                          = var.name
  location                      = var.location
  resource_group_name           = var.resource_group_name
  sku                           = var.sku
  admin_enabled                 = false
  anonymous_pull_enabled        = false
  public_network_access_enabled = var.public_network_access_enabled
  zone_redundancy_enabled       = var.sku == "Premium"
  data_endpoint_enabled         = var.sku == "Premium"
  tags                          = var.tags

  dynamic "georeplications" {
    for_each = var.sku == "Premium" ? var.geo_replication_locations : []
    content {
      location                = georeplications.value
      zone_redundancy_enabled = true
      tags                    = var.tags
    }
  }

  dynamic "retention_policy" {
    for_each = var.sku == "Premium" ? [1] : []
    content {
      days = 30 # untagged manifests are deleted after 30 days (FinOps)
    }
  }
}

resource "azurerm_private_endpoint" "this" {
  count               = var.sku == "Premium" && var.private_endpoint_enabled ? 1 : 0
  name                = "pe-${var.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id
  tags                = var.tags
  private_service_connection {
    name                           = "psc-${var.name}"
    private_connection_resource_id = azurerm_container_registry.this.id
    subresource_names              = ["registry"]
    is_manual_connection           = false
  }
  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [var.private_dns_zone_id]
  }
}

# CI (GitHub Actions identity) may push images.
resource "azurerm_role_assignment" "push" {
  for_each             = var.pushers
  scope                = azurerm_container_registry.this.id
  role_definition_name = "AcrPush"
  principal_id         = each.value
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  name                       = "to-log-analytics"
  target_resource_id         = azurerm_container_registry.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id
  enabled_log { category_group = "audit" }
  enabled_metric { category = "AllMetrics" }
}
