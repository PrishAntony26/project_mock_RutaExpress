output "storage_account_id" {
  value = azurerm_storage_account.main.id
}

output "storage_account_name" {
  value = azurerm_storage_account.main.name
}

output "storage_account_primary_access_key" {
  value     = azurerm_storage_account.main.primary_access_key
  sensitive = true
}

output "storage_connection_string" {
  value     = azurerm_storage_account.main.primary_connection_string
  sensitive = true
}

output "container_name" {
  value = azurerm_storage_container.orders_bulk.name
}

output "eventgrid_topic_id" {
  value = azurerm_eventgrid_system_topic.storage.id
}

output "eventgrid_topic_name" {
  value = azurerm_eventgrid_system_topic.storage.name
}
