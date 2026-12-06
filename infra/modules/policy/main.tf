# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
# Azure Policy guard-rails on the environment's resource group (built-in definitions only):
#  - allowed regions (data residency: India)
#  - every resource inherits the cost tags of its resource group (FinOps showback)
#  - Kubernetes pods must meet the "restricted" Pod Security standard (audit in dev, deny in prod)
#  - optional regulatory initiative (e.g. CIS / PCI DSS) for compliance reporting
data "azurerm_policy_definition" "allowed_locations" {
  display_name = "Allowed locations"
}
data "azurerm_policy_definition" "inherit_tag" {
  display_name = "Inherit a tag from the resource group if missing"
}
data "azurerm_policy_set_definition" "pod_security_restricted" {
  display_name = "Kubernetes cluster pod security restricted standards for Linux-based workloads"
}
data "azurerm_policy_set_definition" "regulatory" {
  count        = var.regulatory_initiative_display_name == null ? 0 : 1
  display_name = var.regulatory_initiative_display_name
}

resource "azurerm_resource_group_policy_assignment" "allowed_locations" {
  name                 = "allowed-locations"
  resource_group_id    = var.resource_group_id
  policy_definition_id = data.azurerm_policy_definition.allowed_locations.id
  parameters           = jsonencode({ listOfAllowedLocations = { value = var.allowed_locations } })
}

resource "azurerm_resource_group_policy_assignment" "inherit_tag" {
  for_each             = toset(var.cost_tags)
  name                 = "inherit-tag-${each.value}"
  resource_group_id    = var.resource_group_id
  policy_definition_id = data.azurerm_policy_definition.inherit_tag.id
  location             = var.location
  parameters           = jsonencode({ tagName = { value = each.value } })
  identity { type = "SystemAssigned" }
}

resource "azurerm_role_assignment" "inherit_tag" {
  for_each             = azurerm_resource_group_policy_assignment.inherit_tag
  scope                = var.resource_group_id
  role_definition_name = "Tag Contributor"
  principal_id         = each.value.identity[0].principal_id
}

resource "azurerm_resource_group_policy_assignment" "pod_security" {
  name                 = "aks-pod-security-restricted"
  resource_group_id    = var.resource_group_id
  policy_definition_id = data.azurerm_policy_set_definition.pod_security_restricted.id
  parameters = jsonencode({
    effect             = { value = var.pod_security_effect }
    excludedNamespaces = { value = ["kube-system", "gatekeeper-system", "azure-arc", "aks-istio-system", "aks-istio-ingress", "argocd"] }
  })
}

resource "azurerm_resource_group_policy_assignment" "regulatory" {
  count                = var.regulatory_initiative_display_name == null ? 0 : 1
  name                 = "regulatory-compliance"
  resource_group_id    = var.resource_group_id
  policy_definition_id = data.azurerm_policy_set_definition.regulatory[0].id
  location             = var.location
  identity { type = "SystemAssigned" }
}
