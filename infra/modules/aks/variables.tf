# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
variable "name" { type = string }
variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "tenant_id" { type = string }
variable "kubernetes_version" {
  description = "Minor version, e.g. 1.34. Check: az aks get-versions -l centralindia -o table"
  type        = string
  default     = null
}
variable "sku_tier" {
  description = "Free (dev), Standard (uptime SLA, cost analysis) or Premium (LTS)."
  type        = string
  default     = "Free"
}
variable "subnet_id" { type = string }
variable "route_table_id" {
  type    = string
  default = null
}
variable "zones" {
  type    = list(string)
  default = ["1", "2", "3"]
}
variable "private_cluster" {
  type    = bool
  default = true
}
variable "api_authorized_ip_ranges" {
  description = "Only for public API servers: IP ranges allowed to call the Kubernetes API."
  type        = list(string)
  default     = []
}
variable "admin_group_object_ids" {
  description = "Entra ID groups that get cluster-admin through Azure RBAC."
  type        = list(string)
}
variable "outbound_type" {
  description = "userAssignedNATGateway (dev, NAT gateway) or userDefinedRouting (prod, via firewall)."
  type        = string
  default     = "userAssignedNATGateway"
}
variable "system_pool" {
  type = object({
    vm_size              = string
    min_count            = number
    max_count            = number
    os_disk_size_gb      = optional(number, 64)
    only_critical_addons = optional(bool, true)
  })
}
variable "user_pools" {
  type = map(object({
    vm_size         = string
    min_count       = number
    max_count       = number
    spot            = optional(bool, false)
    os_disk_size_gb = optional(number, 64)
  }))
  default = {}
}
variable "istio_revision" {
  description = "Istio add-on revision. Check: az aks mesh get-revisions -l centralindia -o table"
  type        = string
}
variable "istio_internal_gateway" {
  type    = bool
  default = false
}
variable "istio_external_gateway" {
  type    = bool
  default = false
}
variable "log_analytics_workspace_id" { type = string }
variable "defender_enabled" {
  type    = bool
  default = true
}
variable "acr_id" { type = string }
variable "tags" { type = map(string) }
