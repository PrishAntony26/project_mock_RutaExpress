output "cluster_id" {
  description = "ID del cluster AKS"
  value       = azurerm_kubernetes_cluster.main.id
}

output "cluster_name" {
  description = "Nombre del cluster AKS"
  value       = azurerm_kubernetes_cluster.main.name
}

output "kube_config" {
  description = "Configuración de kubectl"
  value = {
    host                   = azurerm_kubernetes_cluster.main.kube_config[0].host
    client_certificate     = azurerm_kubernetes_cluster.main.kube_config[0].client_certificate
    client_key             = azurerm_kubernetes_cluster.main.kube_config[0].client_key
    cluster_ca_certificate = azurerm_kubernetes_cluster.main.kube_config[0].cluster_ca_certificate
  }
  sensitive = true
}

output "kube_config_raw" {
  description = "Kubeconfig en formato raw"
  value       = azurerm_kubernetes_cluster.main.kube_config_raw
  sensitive   = true
}

output "kubelet_identity_object_id" {
  description = "Object ID de la identidad del kubelet"
  value       = azurerm_kubernetes_cluster.main.kubelet_identity[0].object_id
}

output "ingress_ip" {
  description = "IP del ingress controller (placeholder, se configura después)"
  value       = "10.0.1.100"
}

output "fqdn" {
  description = "FQDN del cluster"
  value       = azurerm_kubernetes_cluster.main.fqdn
}
