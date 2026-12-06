# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
variable "name" { type = string }
variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "tenant_id" { type = string }
variable "postgres_version" {
  type    = string
  default = "16"
}
variable "sku_name" {
  description = "B_Standard_B1ms / B_Standard_B2s (dev, burstable), GP_Standard_D4ds_v5 (prod)."
  type        = string
}
variable "storage_mb" {
  type    = number
  default = 32768
}
variable "backup_retention_days" {
  type    = number
  default = 7
}
variable "geo_redundant_backup" {
  type    = bool
  default = false
}
variable "high_availability" {
  type    = bool
  default = false
}
variable "zone" {
  type    = string
  default = "1"
}
variable "standby_zone" {
  type    = string
  default = "2"
}
variable "delegated_subnet_id" { type = string }
variable "private_dns_zone_id" { type = string }
variable "admin_login" {
  type    = string
  default = "railshackadmin"
}
variable "database_name" {
  type    = string
  default = "railshack"
}
variable "key_vault_id" { type = string }
variable "key_vault_ready" {
  type    = string
  default = null
}
variable "log_analytics_workspace_id" { type = string }
variable "tags" { type = map(string) }
