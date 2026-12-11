output "log_analytics_workspace_id" {
  description = "ID del Log Analytics Workspace"
  value       = azurerm_log_analytics_workspace.main.id
}

output "log_analytics_workspace_name" {
  description = "Nombre del Log Analytics Workspace"
  value       = azurerm_log_analytics_workspace.main.name
}

output "appinsights_id" {
  description = "ID de Application Insights"
  value       = azurerm_application_insights.main.id
}

output "appinsights_name" {
  description = "Nombre de Application Insights"
  value       = azurerm_application_insights.main.name
}

output "appinsights_app_id" {
  description = "Application ID de Application Insights"
  value       = azurerm_application_insights.main.app_id
}

output "appinsights_instrumentation_key" {
  description = "Instrumentation Key de Application Insights"
  value       = azurerm_application_insights.main.instrumentation_key
  sensitive   = true
}

output "appinsights_connection_string" {
  description = "Connection String de Application Insights"
  value       = azurerm_application_insights.main.connection_string
  sensitive   = true
}
