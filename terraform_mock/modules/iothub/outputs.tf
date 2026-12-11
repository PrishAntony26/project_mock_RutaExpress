output "iothub_id" {
  value = azurerm_iothub.main.id
}

output "iothub_name" {
  value = azurerm_iothub.main.name
}

output "iothub_hostname" {
  value = azurerm_iothub.main.hostname
}

output "iothub_connection_string" {
  value     = "HostName=${azurerm_iothub.main.hostname};SharedAccessKeyName=${azurerm_iothub_shared_access_policy.devices.name};SharedAccessKey=${azurerm_iothub_shared_access_policy.devices.primary_key}"
  sensitive = true
}
