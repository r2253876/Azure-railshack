# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
variable "resource_group_id" { type = string }
variable "location" { type = string }
variable "allowed_locations" {
  type    = list(string)
  default = ["centralindia", "southindia"]
}
variable "cost_tags" {
  type    = list(string)
  default = ["environment", "cost-center", "owner", "application"]
}
variable "pod_security_effect" {
  description = "Audit (dev: report only) or Deny (prod: block non-compliant pods)."
  type        = string
  default     = "Audit"
}
variable "regulatory_initiative_display_name" {
  description = "e.g. \"CIS Microsoft Azure Foundations Benchmark v2.0.0\" or a PCI DSS initiative; null = none."
  type        = string
  default     = null
}
