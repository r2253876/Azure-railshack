# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
variable "name" { type = string }
variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "subnet_id" { type = string }
variable "zones" {
  type    = list(string)
  default = ["1", "2", "3"]
}
variable "min_capacity" {
  type    = number
  default = 1
}
variable "max_capacity" {
  type    = number
  default = 5
}
variable "backend_ip" {
  description = "Private IP of the Istio internal ingress gateway (kubectl get svc -n aks-istio-ingress)."
  type        = string
}
variable "host_name" { type = string }
variable "certificate_secret_id" {
  description = "Key Vault secret id of the TLS certificate (PFX). null = HTTP only."
  type        = string
  default     = null
}
variable "key_vault_id" {
  type    = string
  default = null
}
variable "ddos_ip_protection" {
  type    = bool
  default = true
}
variable "log_analytics_workspace_id" { type = string }
variable "tags" { type = map(string) }
