output "function_app_names" {
  value = {
    s3_worker      = azurerm_linux_function_app.s3_worker.name
    cqrs_projector = azurerm_linux_function_app.cqrs_projector.name
    api_estado     = azurerm_linux_function_app.api_estado.name
  }
}

output "s3_worker_url" {
  value = "https://${azurerm_linux_function_app.s3_worker.default_hostname}"
}

output "api_estado_url" {
  value = "https://${azurerm_linux_function_app.api_estado.default_hostname}"
}
