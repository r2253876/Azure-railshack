# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
variable "name" { type = string }
variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "address_space" {
  type    = string
  default = "10.100.0.0/22"
}
variable "firewall_sku" {
  description = "Standard, or Premium (TLS inspection + IDPS, recommended for payment workloads)."
  type        = string
  default     = "Standard"
}
variable "spoke_address_spaces" { type = list(string) }
variable "spoke_vnet_ids" {
  type    = map(string)
  default = {}
}
variable "log_analytics_workspace_id" { type = string }
variable "tags" { type = map(string) }
