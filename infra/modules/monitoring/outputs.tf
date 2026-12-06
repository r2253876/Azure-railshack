# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
output "log_analytics_workspace_id" { value = azurerm_log_analytics_workspace.this.id }
output "monitor_workspace_id" { value = azurerm_monitor_workspace.this.id }
output "application_insights_id" { value = azurerm_application_insights.this.id }
output "action_group_id" { value = azurerm_monitor_action_group.ops.id }
