# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
variable "name" {
  description = "3-24 characters, globally unique."
  type        = string
}
variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "sku_name" {
  type    = string
  default = "standard"
}
variable "public_network_access_enabled" {
  description = "true only while GitHub-hosted runners must reach the vault (dev). The firewall still denies everyone else."
  type        = bool
  default     = false
}
variable "allowed_ip_ranges" {
  type    = list(string)
  default = []
}
variable "private_endpoint_subnet_id" { type = string }
variable "private_dns_zone_id" { type = string }
variable "secret_readers" {
  description = "Map of a fixed name to a principal id that may read secrets, e.g. { app = <principal id> }."
  type        = map(string)
  default     = {}
}
variable "log_analytics_workspace_id" { type = string }
variable "tags" { type = map(string) }
