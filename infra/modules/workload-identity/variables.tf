# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
variable "name" { type = string }
variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "oidc_issuer_url" { type = string }
variable "namespace" { type = string }
variable "service_accounts" { type = list(string) }
variable "role_assignments" {
  type    = map(object({ scope = string, role = string }))
  default = {}
}
variable "tags" { type = map(string) }
