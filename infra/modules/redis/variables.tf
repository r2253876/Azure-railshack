# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
variable "name" { type = string }
variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "resource_group_id" { type = string }
variable "sku_name" {
  type    = string
  default = "Balanced_B0"
}
variable "high_availability" {
  type    = bool
  default = false
}
variable "private_endpoint_subnet_id" { type = string }
variable "private_dns_zone_id" { type = string }
variable "key_vault_id" { type = string }
variable "key_vault_ready" {
  type    = string
  default = null
}
variable "tags" { type = map(string) }
