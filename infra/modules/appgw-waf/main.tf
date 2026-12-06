# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
# Application Gateway (WAF_v2) in front of the Istio internal ingress gateway (prod).
# Internet -> WAF (OWASP / Microsoft Default Rule Set + bot protection, Prevention mode)
#          -> Istio internal ingress gateway (private IP) -> frontend.
resource "azurerm_public_ip" "this" {
  name                = "pip-agw-${var.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = var.zones
  ddos_protection_mode = var.ddos_ip_protection ? "Enabled" : "VirtualNetworkInherited"
  tags                = var.tags
}

resource "azurerm_web_application_firewall_policy" "this" {
  name                = "wafp-${var.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  policy_settings {
    enabled                     = true
    mode                        = "Prevention"
    request_body_check          = true
    max_request_body_size_in_kb = 128
    file_upload_limit_in_mb     = 10
  }

  managed_rules {
    managed_rule_set {
      type    = "Microsoft_DefaultRuleSet"
      version = "2.1"
    }
    managed_rule_set {
      type    = "Microsoft_BotManagerRuleSet"
      version = "1.1"
    }
  }

  custom_rules {
    name      = "RateLimitPerClientIP"
    priority  = 10
    rule_type = "RateLimitRule"
    action    = "Block"
    rate_limit_duration  = "OneMin"
    rate_limit_threshold = 600
    group_rate_limit_by  = "ClientAddr"
    match_conditions {
      match_variables { variable_name = "RemoteAddr" }
      operator           = "IPMatch"
      negation_condition = true
      match_values       = ["255.255.255.255/32"] # i.e. every client
    }
  }
}

resource "azurerm_user_assigned_identity" "agw" {
  name                = "id-agw-${var.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

# The gateway reads the TLS certificate from Key Vault.
resource "azurerm_role_assignment" "kv" {
  count                = var.certificate_secret_id == null ? 0 : 1
  scope                = var.key_vault_id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.agw.principal_id
}

locals {
  https = var.certificate_secret_id != null
}

resource "azurerm_application_gateway" "this" {
  name                = "agw-${var.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  zones               = var.zones
  firewall_policy_id  = azurerm_web_application_firewall_policy.this.id
  enable_http2        = true
  tags                = var.tags

  sku {
    name = "WAF_v2"
    tier = "WAF_v2"
  }
  autoscale_configuration {
    min_capacity = var.min_capacity
    max_capacity = var.max_capacity
  }
  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.agw.id]
  }
  ssl_policy {
    policy_type = "Predefined"
    policy_name = "AppGwSslPolicy20220101S" # TLS 1.2+ with strong ciphers
  }

  gateway_ip_configuration {
    name      = "gw-ip"
    subnet_id = var.subnet_id
  }
  frontend_ip_configuration {
    name                 = "public"
    public_ip_address_id = azurerm_public_ip.this.id
  }
  frontend_port {
    name = "http"
    port = 80
  }
  frontend_port {
    name = "https"
    port = 443
  }

  backend_address_pool {
    name         = "istio-ingress"
    ip_addresses = [var.backend_ip]
  }
  backend_http_settings {
    name                  = "istio-http"
    cookie_based_affinity = "Disabled"
    port                  = 80
    protocol              = "Http"
    request_timeout       = 30
    probe_name            = "frontend-health"
    host_name             = var.host_name
  }
  probe {
    name                = "frontend-health"
    protocol            = "Http"
    path                = "/healthz"
    host                = var.host_name
    interval            = 15
    timeout             = 10
    unhealthy_threshold = 3
    match { status_code = ["200-399"] }
  }

  dynamic "ssl_certificate" {
    for_each = local.https ? [1] : []
    content {
      name                = "app-cert"
      key_vault_secret_id = var.certificate_secret_id
    }
  }

  http_listener {
    name                           = "http"
    frontend_ip_configuration_name = "public"
    frontend_port_name             = "http"
    protocol                       = "Http"
  }
  dynamic "http_listener" {
    for_each = local.https ? [1] : []
    content {
      name                           = "https"
      frontend_ip_configuration_name = "public"
      frontend_port_name             = "https"
      protocol                       = "Https"
      ssl_certificate_name           = "app-cert"
      host_name                      = var.host_name
    }
  }

  dynamic "redirect_configuration" {
    for_each = local.https ? [1] : []
    content {
      name                 = "http-to-https"
      redirect_type        = "Permanent"
      target_listener_name = "https"
      include_path         = true
      include_query_string = true
    }
  }

  request_routing_rule {
    name                        = "http"
    priority                    = 100
    rule_type                   = "Basic"
    http_listener_name          = "http"
    backend_address_pool_name   = local.https ? null : "istio-ingress"
    backend_http_settings_name  = local.https ? null : "istio-http"
    redirect_configuration_name = local.https ? "http-to-https" : null
  }
  dynamic "request_routing_rule" {
    for_each = local.https ? [1] : []
    content {
      name                       = "https"
      priority                   = 110
      rule_type                  = "Basic"
      http_listener_name         = "https"
      backend_address_pool_name  = "istio-ingress"
      backend_http_settings_name = "istio-http"
    }
  }

  depends_on = [azurerm_role_assignment.kv]
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  name                       = "to-log-analytics"
  target_resource_id         = azurerm_application_gateway.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id
  enabled_log { category = "ApplicationGatewayAccessLog" }
  enabled_log { category = "ApplicationGatewayFirewallLog" }
  enabled_metric { category = "AllMetrics" }
}
