# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
variable "subscription_id" { type = string }
variable "dev_subscription_id" {
  description = "Used only to avoid creating a second cost anomaly alert when dev and prod share a subscription."
  type        = string
  default     = ""
}
variable "location" {
  type    = string
  default = "centralindia"
}
variable "dr_location" {
  type    = string
  default = "southindia"
}
variable "owner_email" { type = string }
variable "alert_emails" { type = list(string) }
variable "cost_center" {
  type    = string
  default = "railshack-platform"
}
variable "aks_admin_group_object_id" { type = string }
variable "kubernetes_version" {
  type    = string
  default = null
}
variable "istio_revision" { type = string }
variable "istio_internal_gateway_ip" {
  description = "Private IP of the Istio internal gateway; known after the first apply (two-step go-live)."
  type        = string
  default     = "10.20.3.250"
}
variable "app_host_name" {
  type    = string
  default = "railshack.example.com"
}
variable "tls_certificate_secret_id" {
  type    = string
  default = null
}
variable "firewall_sku" {
  type    = string
  default = "Standard"
}
variable "enable_defender_plans" {
  type    = bool
  default = true
}
variable "regulatory_initiative_display_name" {
  type    = string
  default = null
}
variable "monthly_budget" {
  type    = number
  default = 6000
}
variable "budget_start_date" {
  type    = string
  default = "2026-12-01T00:00:00Z"
}
