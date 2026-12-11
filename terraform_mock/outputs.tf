# ============================================
# Outputs - Mock TO-BE RutaExpress
# ============================================

# ============================================
# ACR Outputs
# ============================================

output "acr_name" {
  description = "Nombre del Azure Container Registry"
  value       = module.acr.acr_name
}

output "acr_login_server" {
  description = "Login server del ACR"
  value       = module.acr.acr_login_server
}

output "acr_admin_username" {
  description = "Admin username del ACR"
  value       = module.acr.acr_admin_username
  sensitive   = true
}

output "acr_admin_password" {
  description = "Admin password del ACR"
  value       = module.acr.acr_admin_password
  sensitive   = true
}

# ============================================
# Networking Outputs
# ============================================

output "vnet_name" {
  description = "Nombre de la Virtual Network"
  value       = module.networking.vnet_name
}

output "vnet_id" {
  description = "ID de la Virtual Network"
  value       = module.networking.vnet_id
}

# ============================================
# AKS Outputs
# ============================================

output "aks_cluster_name" {
  description = "Nombre del cluster AKS"
  value       = module.aks.cluster_name
}

output "aks_cluster_id" {
  description = "ID del cluster AKS"
  value       = module.aks.cluster_id
}

output "aks_kube_config_command" {
  description = "Comando para obtener kubeconfig"
  value       = "az aks get-credentials --resource-group ${data.azurerm_resource_group.main.name} --name ${module.aks.cluster_name}"
}

# ============================================
# Service Bus Outputs
# ============================================

output "servicebus_namespace" {
  description = "Nombre del namespace de Service Bus"
  value       = module.servicebus.namespace_name
}

output "servicebus_queues" {
  description = "Colas creadas en Service Bus"
  value       = var.queue_names
}

output "servicebus_topics" {
  description = "Topics creados en Service Bus"
  value       = var.topic_names
}

# ============================================
# Redis Cache Outputs
# ============================================

output "redis_hostname" {
  description = "Hostname de Redis Cache"
  value       = module.redis.hostname
}

output "redis_port" {
  description = "Puerto SSL de Redis Cache"
  value       = module.redis.ssl_port
}

# ============================================
# Cosmos DB Outputs
# ============================================

output "cosmosdb_account_name" {
  description = "Nombre de la cuenta de Cosmos DB"
  value       = module.cosmosdb.account_name
}

output "cosmosdb_endpoint" {
  description = "Endpoint de Cosmos DB"
  value       = module.cosmosdb.endpoint
}

output "cosmosdb_database_name" {
  description = "Nombre de la base de datos de Cosmos DB"
  value       = module.cosmosdb.database_name
}

output "cosmosdb_container_name" {
  description = "Nombre del container de Cosmos DB"
  value       = module.cosmosdb.container_name
}

# ============================================
# Storage Account Outputs
# ============================================

output "storage_account_name" {
  description = "Nombre del Storage Account"
  value       = module.storage.storage_account_name
}

output "storage_container_name" {
  description = "Nombre del container de blobs"
  value       = module.storage.container_name
}

# ============================================
# IoT Hub Outputs
# ============================================

output "iothub_name" {
  description = "Nombre del IoT Hub"
  value       = module.iothub.iothub_name
}

output "iothub_hostname" {
  description = "Hostname del IoT Hub"
  value       = module.iothub.iothub_hostname
}

# ============================================
# Function Apps Outputs
# ============================================

output "function_app_names" {
  description = "Nombres de las Function Apps desplegadas"
  value       = module.functions.function_app_names
}

output "s3_worker_function_url" {
  description = "URL de la Function s3-worker"
  value       = module.functions.s3_worker_url
}

output "api_estado_function_url" {
  description = "URL de la Function api-estado"
  value       = module.functions.api_estado_url
}

# ============================================
# API Management Outputs
# ============================================

output "apim_name" {
  description = "Nombre de API Management"
  value       = module.apim.apim_name
}

output "apim_gateway_url" {
  description = "URL del gateway de APIM"
  value       = module.apim.gateway_url
}

output "apim_portal_url" {
  description = "URL del portal de desarrolladores"
  value       = module.apim.portal_url
}

# ============================================
# Observability Outputs
# ============================================

output "log_analytics_workspace_name" {
  description = "Nombre del Log Analytics Workspace"
  value       = module.observability.log_analytics_workspace_name
}

output "application_insights_name" {
  description = "Nombre de Application Insights"
  value       = module.observability.appinsights_name
}

output "application_insights_app_id" {
  description = "Application ID de Application Insights"
  value       = module.observability.appinsights_app_id
}

output "application_insights_instrumentation_key" {
  description = "Instrumentation Key de Application Insights"
  value       = module.observability.appinsights_instrumentation_key
  sensitive   = true
}

# ============================================
# Quick Access URLs
# ============================================

output "quick_access" {
  description = "URLs de acceso rápido para testing y monitoreo"
  value = {
    azure_portal          = "https://portal.azure.com/#@/resource${data.azurerm_resource_group.main.id}"
    application_map       = "https://portal.azure.com/#@/resource${module.observability.appinsights_id}/applicationMap"
    live_metrics          = "https://portal.azure.com/#@/resource${module.observability.appinsights_id}/quickPulse"
    logs_analytics        = "https://portal.azure.com/#@/resource${module.observability.log_analytics_workspace_id}/logs"
    apim_portal           = module.apim.portal_url
    apim_gateway          = module.apim.gateway_url
  }
}

# ============================================
# Testing Commands
# ============================================

output "testing_commands" {
  description = "Comandos útiles para testing"
  value = {
    get_aks_credentials = "az aks get-credentials --resource-group ${data.azurerm_resource_group.main.name} --name ${module.aks.cluster_name}"
    list_pods           = "kubectl get pods -n orders"
    view_logs           = "kubectl logs -n orders -l app=api-ingesta --tail=50"
    port_forward_redis  = "kubectl port-forward -n orders svc/redis 6379:6379"
    test_apim_health    = "curl ${module.apim.gateway_url}/health"
  }
}

# ============================================
# Connection Strings (Sensitive)
# ============================================

output "connection_strings" {
  description = "Connection strings para debugging (SENSIBLES - no compartir)"
  value = {
    servicebus = module.servicebus.primary_connection_string
    cosmosdb   = module.cosmosdb.connection_string
    redis      = module.redis.connection_string
    storage    = module.storage.storage_connection_string
  }
  sensitive = true
}

# ============================================
# Resource IDs (para automation)
# ============================================

output "resource_ids" {
  description = "IDs de recursos para scripts de automation"
  value = {
    resource_group_id   = data.azurerm_resource_group.main.id
    aks_id              = module.aks.cluster_id
    servicebus_id       = module.servicebus.namespace_id
    redis_id            = module.redis.redis_id
    cosmosdb_id         = module.cosmosdb.account_id
    storage_id          = module.storage.storage_account_id
    iothub_id           = module.iothub.iothub_id
    apim_id             = module.apim.apim_id
    appinsights_id      = module.observability.appinsights_id
    log_analytics_id    = module.observability.log_analytics_workspace_id
  }
}
