# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
variable "name" {
  description = "5-50 alphanumeric characters, globally unique."
  type        = string
}
variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "sku" {
  description = "Basic (dev, ~$5/month), Standard or Premium (prod: private endpoint, geo-replication)."
  type        = string
  default     = "Basic"
}
variable "public_network_access_enabled" {
  type    = bool
  default = true
}
variable "geo_replication_locations" {
  type    = list(string)
  default = []
}
variable "private_endpoint_enabled" {
  type    = bool
  default = false
}
variable "private_endpoint_subnet_id" {
  type    = string
  default = null
}
variable "private_dns_zone_id" {
  type    = string
  default = null
}
variable "pushers" {
  description = "Map of a fixed name to a principal id allowed to push images, e.g. { ci = <principal id> }."
  type        = map(string)
  default     = {}
}
variable "log_analytics_workspace_id" { type = string }
variable "tags" { type = map(string) }
