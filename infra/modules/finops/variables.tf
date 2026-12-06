# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
variable "name" { type = string }
variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "resource_group_id" { type = string }
variable "subscription_id" { type = string }
variable "monthly_budget" {
  description = "Budget in the billing currency (USD for most pay-as-you-go accounts)."
  type        = number
}
variable "budget_start_date" { type = string }
variable "alert_emails" { type = list(string) }
variable "action_group_id" {
  type    = string
  default = null
}
variable "create_anomaly_alert" {
  type    = bool
  default = true
}
variable "cost_export_enabled" {
  type    = bool
  default = false
}
variable "export_storage_account_name" {
  type    = string
  default = null
}
variable "tags" { type = map(string) }
