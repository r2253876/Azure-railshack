# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
# FinOps guard-rails for one environment:
#  - monthly budget with alerts at 50/80/100% actual and 100% forecast
#  - cost anomaly alert (machine-learning based daily anomaly detection), once per subscription
#  - optional daily cost export to a storage account for Power BI / FinOps toolkit reports
resource "azurerm_consumption_budget_resource_group" "monthly" {
  name              = "budget-${var.name}"
  resource_group_id = var.resource_group_id
  amount            = var.monthly_budget
  time_grain        = "Monthly"

  time_period {
    start_date = var.budget_start_date # first day of a month, e.g. 2026-12-01T00:00:00Z
  }

  dynamic "notification" {
    for_each = { "50" = "Actual", "80" = "Actual", "100" = "Actual", "110" = "Forecasted" }
    content {
      enabled        = true
      threshold      = tonumber(notification.key)
      operator       = "GreaterThanOrEqualTo"
      threshold_type = notification.value
      contact_emails = var.alert_emails
      contact_groups = var.action_group_id == null ? [] : [var.action_group_id]
    }
  }

  lifecycle {
    ignore_changes = [time_period] # Azure moves the start date forward by itself
  }
}

resource "azurerm_cost_anomaly_alert" "this" {
  count           = var.create_anomaly_alert ? 1 : 0
  name            = "anomaly-${var.name}"
  display_name    = "RailShack cost anomaly (${var.name})"
  subscription_id = "/subscriptions/${var.subscription_id}"
  email_subject   = "RailShack: unusual Azure spend detected (${var.name})"
  email_addresses = var.alert_emails
}

resource "azurerm_storage_account" "exports" {
  count                           = var.cost_export_enabled ? 1 : 0
  name                            = var.export_storage_account_name
  location                        = var.location
  resource_group_name             = var.resource_group_name
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  shared_access_key_enabled       = false
  tags                            = var.tags
}

resource "azurerm_storage_container" "exports" {
  count              = var.cost_export_enabled ? 1 : 0
  name               = "cost-exports"
  storage_account_id = azurerm_storage_account.exports[0].id
}

resource "azurerm_resource_group_cost_management_export" "daily" {
  count                        = var.cost_export_enabled ? 1 : 0
  name                         = "export-${var.name}-daily"
  resource_group_id            = var.resource_group_id
  recurrence_type              = "Daily"
  recurrence_period_start_date = var.budget_start_date
  recurrence_period_end_date   = "2030-12-31T00:00:00Z"
  export_data_storage_location {
    container_id     = azurerm_storage_container.exports[0].id
    root_folder_path = "railshack/${var.name}"
  }
  export_data_options {
    type       = "AmortizedCost"
    time_frame = "MonthToDate"
  }
}
