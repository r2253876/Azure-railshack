# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
variable "name" { type = string }
variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "log_retention_days" {
  type    = number
  default = 30
}
variable "daily_quota_gb" {
  type    = number
  default = -1
}
variable "container_logs_basic_plan" {
  type    = bool
  default = true
}
variable "trace_sampling_percentage" {
  type    = number
  default = 100
}
variable "cluster_integration" {
  description = "Connect Prometheus collection and alert rules to the AKS cluster."
  type        = bool
  default     = true
}
variable "aks_cluster_id" {
  type    = string
  default = null
}
variable "aks_cluster_name" {
  type    = string
  default = null
}
variable "alert_emails" {
  type    = list(string)
  default = []
}
variable "key_vault_id" { type = string }
variable "key_vault_ready" {
  type    = string
  default = null
}
variable "tags" { type = map(string) }
