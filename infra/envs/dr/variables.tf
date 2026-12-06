# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
variable "subscription_id" { type = string }
variable "location" {
  type    = string
  default = "southindia"
}
variable "state_resource_group" {
  type    = string
  default = "rg-railshack-tfstate-cin"
}
variable "state_storage_account" { type = string }
variable "owner_email" { type = string }
variable "alert_emails" { type = list(string) }
variable "cost_center" {
  type    = string
  default = "railshack-platform"
}
variable "aks_admin_group_object_id" { type = string }
variable "istio_revision" { type = string }
variable "istio_internal_gateway_ip" {
  type    = string
  default = "10.30.3.250"
}
variable "app_host_name" {
  type    = string
  default = "railshack.example.com"
}
variable "enable_pg_replica" {
  description = "true = warm standby database (faster recovery, ~$400/month more)."
  type        = bool
  default     = false
}
variable "failover_active" {
  description = "Set to true ONLY during a real failover or a DR drill: scales up AKS, creates Redis and the WAF."
  type        = bool
  default     = false
}
