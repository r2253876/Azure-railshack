# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
output "id" { value = azurerm_kubernetes_cluster.this.id }
output "name" { value = azurerm_kubernetes_cluster.this.name }
output "oidc_issuer_url" { value = azurerm_kubernetes_cluster.this.oidc_issuer_url }
output "node_resource_group" { value = azurerm_kubernetes_cluster.this.node_resource_group }
output "kubelet_object_id" { value = azurerm_kubernetes_cluster.this.kubelet_identity[0].object_id }
output "cluster_identity_principal_id" { value = azurerm_user_assigned_identity.cluster.principal_id }
