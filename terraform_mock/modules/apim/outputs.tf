output "apim_id" {
  value = azurerm_api_management.main.id
}

output "apim_name" {
  value = azurerm_api_management.main.name
}

output "gateway_url" {
  value = azurerm_api_management.main.gateway_url
}

output "portal_url" {
  value = azurerm_api_management.main.portal_url
}

output "public_ip_addresses" {
  value = azurerm_api_management.main.public_ip_addresses
}
