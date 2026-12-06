# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
# Hub network for production: Azure Firewall inspects and filters ALL outbound traffic from
# the AKS spoke. Only the FQDNs AKS and RailShack need are allowed; everything else is denied
# and logged.
resource "azurerm_virtual_network" "hub" {
  name                = "vnet-${var.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = [var.address_space]
  tags                = var.tags
}

resource "azurerm_subnet" "firewall" {
  name                 = "AzureFirewallSubnet" # name required by Azure
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [cidrsubnet(var.address_space, 4, 0)]
}

resource "azurerm_public_ip" "firewall" {
  name                = "pip-afw-${var.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1", "2", "3"]
  tags                = var.tags
}

resource "azurerm_firewall_policy" "this" {
  name                     = "afwp-${var.name}"
  location                 = var.location
  resource_group_name      = var.resource_group_name
  sku                      = var.firewall_sku
  threat_intelligence_mode = "Deny"
  dns {
    proxy_enabled = true
  }
  dynamic "intrusion_detection" {
    for_each = var.firewall_sku == "Premium" ? [1] : []
    content {
      mode = "Deny"
    }
  }
  tags = var.tags
}

resource "azurerm_firewall_policy_rule_collection_group" "aks" {
  name               = "aks-egress"
  firewall_policy_id = azurerm_firewall_policy.this.id
  priority           = 200

  network_rule_collection {
    name     = "aks-network"
    priority = 100
    action   = "Allow"
    rule {
      name                  = "ntp"
      protocols             = ["UDP"]
      source_addresses      = var.spoke_address_spaces
      destination_addresses = ["*"]
      destination_ports     = ["123"]
    }
    rule {
      name                  = "azure-monitor"
      protocols             = ["TCP"]
      source_addresses      = var.spoke_address_spaces
      destination_addresses = ["AzureMonitor"]
      destination_ports     = ["443"]
    }
  }

  application_rule_collection {
    name     = "aks-fqdn"
    priority = 200
    action   = "Allow"
    rule {
      name                  = "aks-required"
      source_addresses      = var.spoke_address_spaces
      destination_fqdn_tags = ["AzureKubernetesService"]
      protocols {
        type = "Https"
        port = 443
      }
      protocols {
        type = "Http"
        port = 80
      }
    }
    rule {
      name             = "railshack-required"
      source_addresses = var.spoke_address_spaces
      destination_fqdns = [
        "github.com", "*.github.com", "raw.githubusercontent.com", # Argo CD reads the Git repo
        "*.in.applicationinsights.azure.com", "*.applicationinsights.azure.com",
        "*.monitor.azure.com", "*.ods.opinsights.azure.com", "*.oms.opinsights.azure.com",
        "login.microsoftonline.com", "*.vault.azure.net", "*.azurecr.io", "*.blob.core.windows.net",
        "quay.io", "*.quay.io", "ghcr.io", "pkg-containers.githubusercontent.com", # Argo CD images
      ]
      protocols {
        type = "Https"
        port = 443
      }
    }
  }
}

resource "azurerm_firewall" "this" {
  name                = "afw-${var.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku_name            = "AZFW_VNet"
  sku_tier            = var.firewall_sku
  firewall_policy_id  = azurerm_firewall_policy.this.id
  zones               = ["1", "2", "3"]
  tags                = var.tags
  ip_configuration {
    name                 = "config"
    subnet_id            = azurerm_subnet.firewall.id
    public_ip_address_id = azurerm_public_ip.firewall.id
  }
}

resource "azurerm_virtual_network_peering" "to_spoke" {
  for_each                  = var.spoke_vnet_ids
  name                      = "peer-to-${each.key}"
  resource_group_name       = var.resource_group_name
  virtual_network_name      = azurerm_virtual_network.hub.name
  remote_virtual_network_id = each.value
  allow_forwarded_traffic   = true
}

resource "azurerm_monitor_diagnostic_setting" "firewall" {
  name                           = "to-log-analytics"
  target_resource_id             = azurerm_firewall.this.id
  log_analytics_workspace_id     = var.log_analytics_workspace_id
  log_analytics_destination_type = "Dedicated"
  enabled_log { category_group = "allLogs" }
  enabled_metric { category = "AllMetrics" }
}
