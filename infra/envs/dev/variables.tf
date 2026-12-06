# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
variable "subscription_id" { type = string }
variable "location" {
  type    = string
  default = "centralindia"
}
variable "owner_email" { type = string }
variable "cost_center" {
  type    = string
  default = "railshack-platform"
}
variable "admin_ip_ranges" {
  description = "Your office / home / VPN public IP ranges in CIDR form, e.g. [\"203.0.113.10/32\"]."
  type        = list(string)
}
variable "runner_ip" {
  description = "Set by the pipeline: the GitHub runner's public IP (allowed into Key Vault during apply)."
  type        = string
  default     = ""
}
variable "aks_admin_group_object_id" {
  description = "Object ID of the Entra ID group whose members administer the cluster."
  type        = string
}
variable "kubernetes_version" {
  type    = string
  default = null # null = AKS default version
}
variable "istio_revision" {
  description = "Check the newest one with: az aks mesh get-revisions -l centralindia -o table"
  type        = string
}
variable "monthly_budget" {
  type    = number
  default = 400
}
variable "budget_start_date" {
  type    = string
  default = "2026-12-01T00:00:00Z"
}
