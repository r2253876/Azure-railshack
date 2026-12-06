# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
variable "name" { type = string }
variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "address_space" { type = string }
variable "subnets" {
  description = "CIDR ranges for each subnet. appgw may be null when no Application Gateway is used."
  type = object({
    aks               = string
    private_endpoints = string
    postgres          = string
    appgw             = optional(string)
  })
}
variable "allowed_ingress_cidrs" {
  description = "Source ranges allowed to reach ports 80/443 on the cluster (office IP, VPN, App Gateway subnet)."
  type        = list(string)
  default     = []
}
variable "egress_mode" {
  description = "nat = NAT gateway (dev), firewall = route through the hub Azure Firewall (prod)."
  type        = string
  default     = "nat"
  validation {
    condition     = contains(["nat", "firewall"], var.egress_mode)
    error_message = "egress_mode must be nat or firewall."
  }
}
variable "firewall_private_ip" {
  type    = string
  default = null
}
variable "peer_to_hub" {
  type    = bool
  default = false
}
variable "hub_vnet_id" {
  type    = string
  default = null
}
variable "zones" {
  type    = list(string)
  default = ["1"]
}
variable "tags" { type = map(string) }
