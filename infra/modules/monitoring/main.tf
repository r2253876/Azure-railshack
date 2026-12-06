# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
# Observability for one environment:
#  - Log Analytics workspace (container logs, audit logs) with a daily cap (FinOps)
#  - Application Insights (distributed traces from Istio via the OpenTelemetry collector)
#  - Azure Monitor workspace (managed Prometheus) + data collection rule for the AKS cluster
#  - Action group (email) and Prometheus alert rules
resource "azurerm_log_analytics_workspace" "this" {
  name                = "log-${var.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "PerGB2018"
  retention_in_days   = var.log_retention_days
  daily_quota_gb      = var.daily_quota_gb # hard stop for runaway logging cost; -1 = no cap
  tags                = var.tags
}

# Verbose container logs go to the cheaper Basic plan (search for 30 days, lower price per GB).
resource "azurerm_log_analytics_workspace_table" "container_logs" {
  count        = var.container_logs_basic_plan ? 1 : 0
  workspace_id = azurerm_log_analytics_workspace.this.id
  name         = "ContainerLogV2"
  plan         = "Basic"
}

resource "azurerm_application_insights" "this" {
  name                = "appi-${var.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  workspace_id        = azurerm_log_analytics_workspace.this.id
  application_type    = "other"
  sampling_percentage = var.trace_sampling_percentage
  tags                = var.tags
}

resource "azurerm_key_vault_secret" "appinsights" {
  name         = "appinsights-connection-string"
  key_vault_id = var.key_vault_id
  value        = azurerm_application_insights.this.connection_string
  depends_on   = [var.key_vault_ready]
}

resource "azurerm_monitor_workspace" "this" {
  name                = "amw-${var.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_monitor_data_collection_endpoint" "prometheus" {
  name                = "dce-${var.name}-prom"
  location            = var.location
  resource_group_name = var.resource_group_name
  kind                = "Linux"
  tags                = var.tags
}

resource "azurerm_monitor_data_collection_rule" "prometheus" {
  name                        = "dcr-${var.name}-prom"
  location                    = var.location
  resource_group_name         = var.resource_group_name
  data_collection_endpoint_id = azurerm_monitor_data_collection_endpoint.prometheus.id
  kind                        = "Linux"
  tags                        = var.tags
  destinations {
    monitor_account {
      monitor_account_id = azurerm_monitor_workspace.this.id
      name               = "MonitoringAccount1"
    }
  }
  data_flow {
    streams      = ["Microsoft-PrometheusMetrics"]
    destinations = ["MonitoringAccount1"]
  }
  data_sources {
    prometheus_forwarder {
      streams = ["Microsoft-PrometheusMetrics"]
      name    = "PrometheusDataSource"
    }
  }
}

resource "azurerm_monitor_data_collection_rule_association" "prometheus" {
  count                   = var.cluster_integration ? 1 : 0
  name                    = "dcra-${var.name}-prom"
  target_resource_id      = var.aks_cluster_id
  data_collection_rule_id = azurerm_monitor_data_collection_rule.prometheus.id
}

resource "azurerm_monitor_data_collection_rule_association" "prometheus_endpoint" {
  count                       = var.cluster_integration ? 1 : 0
  target_resource_id          = var.aks_cluster_id
  data_collection_endpoint_id = azurerm_monitor_data_collection_endpoint.prometheus.id
}

resource "azurerm_monitor_action_group" "ops" {
  name                = "ag-${var.name}-ops"
  resource_group_name = var.resource_group_name
  short_name          = "rs-ops"
  tags                = var.tags
  dynamic "email_receiver" {
    for_each = var.alert_emails
    content {
      name                    = "email-${email_receiver.key}"
      email_address           = email_receiver.value
      use_common_alert_schema = true
    }
  }
}

# The same alerts the original chart shipped (service down, errors, latency, crash loops),
# now evaluated by Azure Monitor against managed Prometheus.
resource "azurerm_monitor_alert_prometheus_rule_group" "railshack" {
  count               = var.cluster_integration ? 1 : 0
  name                = "prg-${var.name}-railshack"
  location            = var.location
  resource_group_name = var.resource_group_name
  cluster_name        = var.aks_cluster_name
  rule_group_enabled  = true
  interval            = "PT1M"
  scopes              = [azurerm_monitor_workspace.this.id]
  tags                = var.tags

  rule {
    alert      = "RailShackHighErrorRate"
    enabled    = true
    expression = "sum by (destination_workload) (rate(istio_requests_total{reporter=\"destination\",destination_workload_namespace=\"railshack\",response_code=~\"5..\"}[5m])) / sum by (destination_workload) (rate(istio_requests_total{reporter=\"destination\",destination_workload_namespace=\"railshack\"}[5m])) > 0.05"
    for        = "PT5M"
    severity   = 2
    action { action_group_id = azurerm_monitor_action_group.ops.id }
    annotations = { summary = "More than 5% of requests to a RailShack service are failing" }
  }
  rule {
    alert      = "RailShackSlowResponses"
    enabled    = true
    expression = "histogram_quantile(0.95, sum by (le, destination_workload) (rate(istio_request_duration_milliseconds_bucket{reporter=\"destination\",destination_workload_namespace=\"railshack\"}[5m]))) > 1000"
    for        = "PT10M"
    severity   = 3
    action { action_group_id = azurerm_monitor_action_group.ops.id }
    annotations = { summary = "p95 response time above 1 second" }
  }
  rule {
    alert      = "RailShackPodCrashLooping"
    enabled    = true
    expression = "increase(kube_pod_container_status_restarts_total{namespace=\"railshack\"}[15m]) > 3"
    for        = "PT5M"
    severity   = 2
    action { action_group_id = azurerm_monitor_action_group.ops.id }
    annotations = { summary = "A RailShack pod keeps restarting" }
  }
  rule {
    alert      = "RailShackPodsPending"
    enabled    = true
    expression = "sum(kube_pod_status_phase{namespace=\"railshack\",phase=\"Pending\"}) > 0"
    for        = "PT15M"
    severity   = 3
    action { action_group_id = azurerm_monitor_action_group.ops.id }
    annotations = { summary = "Pods cannot be scheduled (capacity or quota)" }
  }
}
