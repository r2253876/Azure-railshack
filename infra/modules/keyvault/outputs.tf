# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
output "id" { value = azurerm_key_vault.this.id }
output "name" { value = azurerm_key_vault.this.name }
output "uri" { value = azurerm_key_vault.this.vault_uri }
output "ready" {
  description = "Depend on this before writing secrets (waits for RBAC to propagate)."
  value       = time_sleep.rbac.id
}
