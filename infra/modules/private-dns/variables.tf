# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
variable "resource_group_name" { type = string }
variable "zones" {
  description = "Private DNS zone names, e.g. privatelink.vaultcore.azure.net"
  type        = list(string)
}
variable "vnet_ids" {
  description = "Map of a short name to a VNet id to link the zones to."
  type        = map(string)
}
variable "tags" { type = map(string) }
