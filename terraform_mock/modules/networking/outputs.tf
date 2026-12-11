output "vnet_id" {
  description = "ID de la Virtual Network"
  value       = azurerm_virtual_network.main.id
}

output "vnet_name" {
  description = "Nombre de la Virtual Network"
  value       = azurerm_virtual_network.main.name
}

output "subnet_aks_nodes_id" {
  description = "ID de la subnet de nodos AKS"
  value       = azurerm_subnet.aks_nodes.id
}

output "subnet_aks_pods_id" {
  description = "ID de la subnet de pods AKS"
  value       = azurerm_subnet.aks_pods.id
}

output "subnet_private_endpoints_id" {
  description = "ID de la subnet de Private Endpoints"
  value       = azurerm_subnet.private_endpoints.id
}

output "subnet_apim_id" {
  description = "ID de la subnet de APIM"
  value       = azurerm_subnet.apim.id
}

output "subnet_functions_id" {
  description = "ID de la subnet de Functions"
  value       = azurerm_subnet.functions.id
}

output "nsg_aks_nodes_id" {
  description = "ID del NSG de nodos AKS"
  value       = azurerm_network_security_group.aks_nodes.id
}

output "nsg_private_endpoints_id" {
  description = "ID del NSG de Private Endpoints"
  value       = azurerm_network_security_group.private_endpoints.id
}

output "nsg_apim_id" {
  description = "ID del NSG de APIM"
  value       = azurerm_network_security_group.apim.id
}
