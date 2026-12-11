# ============================================
# RutaExpress TO-BE Architecture Mock
# ============================================

# Data source para obtener el resource group existente
data "azurerm_resource_group" "main" {
  name = var.resource_group_name
}

# Generar sufijo aleatorio para recursos que requieren nombres únicos
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

locals {
  resource_suffix = random_string.suffix.result
  common_tags = merge(
    var.tags,
    {
      DeployedAt = timestamp()
    }
  )
}

# ============================================
# Módulo de Observabilidad (primero, otros lo necesitan)
# ============================================

module "observability" {
  source = "./modules/observability"

  resource_group_name = data.azurerm_resource_group.main.name
  location            = var.location
  prefix              = var.prefix
  environment         = var.environment
  resource_suffix     = local.resource_suffix
  retention_days      = var.log_analytics_retention_days
  sampling_percentage = var.application_insights_sampling_percentage
  tags                = local.common_tags
}

# ============================================
# Módulo de Networking
# ============================================

module "networking" {
  source = "./modules/networking"

  resource_group_name             = data.azurerm_resource_group.main.name
  location                        = var.location
  prefix                          = var.prefix
  environment                     = var.environment
  vnet_address_space              = var.vnet_address_space
  subnet_aks_nodes_cidr           = var.subnet_aks_nodes_cidr
  subnet_aks_pods_cidr            = var.subnet_aks_pods_cidr
  subnet_private_endpoints_cidr   = var.subnet_private_endpoints_cidr
  subnet_apim_cidr                = var.subnet_apim_cidr
  subnet_functions_cidr           = var.subnet_functions_cidr
  tags                            = local.common_tags
}

# ============================================
# Módulo de ACR
# ============================================

module "acr" {
  source = "./modules/acr"

  resource_group_name        = data.azurerm_resource_group.main.name
  location                   = var.location
  prefix                     = var.prefix
  environment                = var.environment
  resource_suffix            = local.resource_suffix
  sku                        = var.acr_sku
  aks_kubelet_identity_object_id = "placeholder" # Se actualiza después de crear AKS
  private_endpoint_subnet_id = module.networking.subnet_private_endpoints_id
  vnet_id                    = module.networking.vnet_id
  tags                       = local.common_tags

  depends_on = [module.networking]
}

# ============================================
# Módulo de AKS
# ============================================

module "aks" {
  source = "./modules/aks"

  resource_group_name       = data.azurerm_resource_group.main.name
  location                  = var.location
  prefix                    = var.prefix
  environment               = var.environment
  node_count                = var.aks_node_count
  node_size                 = var.aks_node_size
  kubernetes_version        = var.aks_kubernetes_version
  vnet_subnet_id            = module.networking.subnet_aks_nodes_id
  pod_subnet_id             = module.networking.subnet_aks_pods_id
  log_analytics_workspace_id = module.observability.log_analytics_workspace_id
  acr_id                    = module.acr.acr_id
  tags                      = local.common_tags

  depends_on = [module.networking, module.observability, module.acr]
}

# ============================================
# Módulo de Service Bus
# ============================================

module "servicebus" {
  source = "./modules/servicebus"

  resource_group_name        = data.azurerm_resource_group.main.name
  location                   = var.location
  prefix                     = var.prefix
  environment                = var.environment
  resource_suffix            = local.resource_suffix
  sku                        = var.servicebus_sku
  queue_names                = var.queue_names
  topic_names                = var.topic_names
  private_endpoint_subnet_id = module.networking.subnet_private_endpoints_id
  vnet_id                    = module.networking.vnet_id
  tags                       = local.common_tags

  depends_on = [module.networking]
}

# ============================================
# Módulo de Redis Cache
# ============================================

module "redis" {
  source = "./modules/redis"

  resource_group_name        = data.azurerm_resource_group.main.name
  location                   = var.location
  prefix                     = var.prefix
  environment                = var.environment
  resource_suffix            = local.resource_suffix
  sku                        = var.redis_sku
  capacity                   = var.redis_capacity
  private_endpoint_subnet_id = module.networking.subnet_private_endpoints_id
  vnet_id                    = module.networking.vnet_id
  tags                       = local.common_tags

  depends_on = [module.networking]
}

# ============================================
# Módulo de Cosmos DB
# ============================================

module "cosmosdb" {
  source = "./modules/cosmosdb"

  resource_group_name        = data.azurerm_resource_group.main.name
  location                   = var.location
  prefix                     = var.prefix
  environment                = var.environment
  resource_suffix            = local.resource_suffix
  consistency_level          = var.cosmosdb_consistency_level
  throughput                 = var.cosmosdb_throughput
  private_endpoint_subnet_id = module.networking.subnet_private_endpoints_id
  vnet_id                    = module.networking.vnet_id
  tags                       = local.common_tags

  depends_on = [module.networking]
}

# ============================================
# Módulo de Storage Account
# ============================================

module "storage" {
  source = "./modules/storage"

  resource_group_name        = data.azurerm_resource_group.main.name
  location                   = var.location
  prefix                     = var.prefix
  environment                = var.environment
  resource_suffix            = local.resource_suffix
  account_tier               = var.storage_account_tier
  replication_type           = var.storage_account_replication
  private_endpoint_subnet_id = module.networking.subnet_private_endpoints_id
  vnet_id                    = module.networking.vnet_id
  tags                       = local.common_tags

  depends_on = [module.networking]
}

# ============================================
# Módulo de IoT Hub
# ============================================

module "iothub" {
  source = "./modules/iothub"

  resource_group_name       = data.azurerm_resource_group.main.name
  location                  = var.location
  prefix                    = var.prefix
  environment               = var.environment
  resource_suffix           = local.resource_suffix
  sku                       = var.iothub_sku
  capacity                  = var.iothub_capacity
  servicebus_connection_str = module.servicebus.primary_connection_string
  servicebus_topic_name     = "domain-events"
  tags                      = local.common_tags

  depends_on = [module.servicebus]
}

# ============================================
# Módulo de Function Apps
# ============================================

module "functions" {
  source = "./modules/functions"

  resource_group_name              = data.azurerm_resource_group.main.name
  location                         = var.location
  prefix                           = var.prefix
  environment                      = var.environment
  resource_suffix                  = local.resource_suffix
  storage_account_name             = module.storage.storage_account_name
  storage_account_access_key       = module.storage.storage_account_primary_access_key
  storage_connection_string        = module.storage.storage_connection_string
  servicebus_connection_string     = module.servicebus.primary_connection_string
  cosmosdb_endpoint                = module.cosmosdb.endpoint
  cosmosdb_key                     = module.cosmosdb.primary_key
  cosmosdb_database_name           = module.cosmosdb.database_name
  cosmosdb_container_name          = module.cosmosdb.container_name
  appinsights_connection_string    = module.observability.appinsights_connection_string
  appinsights_instrumentation_key  = module.observability.appinsights_instrumentation_key
  subnet_id                        = module.networking.subnet_functions_id
  tags                             = local.common_tags

  depends_on = [
    module.storage,
    module.servicebus,
    module.cosmosdb,
    module.observability,
    module.networking
  ]
}

# ============================================
# Módulo de API Management
# ============================================

module "apim" {
  source = "./modules/apim"

  resource_group_name           = data.azurerm_resource_group.main.name
  location                      = var.location
  prefix                        = var.prefix
  environment                   = var.environment
  resource_suffix               = local.resource_suffix
  sku                           = var.apim_sku
  publisher_name                = var.apim_publisher_name
  publisher_email               = var.apim_publisher_email
  appinsights_instrumentation_key = module.observability.appinsights_instrumentation_key
  subnet_id                     = module.networking.subnet_apim_id
  redis_connection_string       = module.redis.connection_string
  aks_ingress_ip                = module.aks.ingress_ip
  tags                          = local.common_tags

  depends_on = [
    module.networking,
    module.observability,
    module.redis,
    module.aks
  ]
}

# ============================================
# Despliegue de Microservicios en AKS
# ============================================

# Namespace para los microservicios
resource "kubernetes_namespace" "orders" {
  metadata {
    name = "orders"
    labels = {
      name        = "orders"
      environment = var.environment
    }
  }

  depends_on = [module.aks]
}

# ConfigMap con configuración compartida
resource "kubernetes_config_map" "app_config" {
  metadata {
    name      = "app-config"
    namespace = kubernetes_namespace.orders.metadata[0].name
  }

  data = {
    ENVIRONMENT                       = var.environment
    SERVICEBUS_CONNECTION_STRING      = module.servicebus.primary_connection_string
    REDIS_HOST                        = module.redis.hostname
    REDIS_PORT                        = "6380"
    REDIS_SSL                         = "true"
    COSMOSDB_ENDPOINT                 = module.cosmosdb.endpoint
    COSMOSDB_DATABASE_NAME            = module.cosmosdb.database_name
    COSMOSDB_CONTAINER_NAME           = module.cosmosdb.container_name
    APPLICATIONINSIGHTS_CONNECTION_STRING = module.observability.appinsights_connection_string
    LOG_LEVEL                         = "INFO"
  }

  depends_on = [
    module.servicebus,
    module.redis,
    module.cosmosdb,
    module.observability
  ]
}

# Secret con claves sensibles
resource "kubernetes_secret" "app_secrets" {
  metadata {
    name      = "app-secrets"
    namespace = kubernetes_namespace.orders.metadata[0].name
  }

  data = {
    REDIS_PASSWORD    = module.redis.primary_access_key
    COSMOSDB_KEY      = module.cosmosdb.primary_key
    SERVICEBUS_KEY    = module.servicebus.primary_key
  }

  type = "Opaque"

  depends_on = [
    module.redis,
    module.cosmosdb,
    module.servicebus
  ]
}

# ============================================
# Outputs Informativos
# ============================================

output "summary" {
  description = "Resumen del despliegue"
  value = {
    resource_group        = data.azurerm_resource_group.main.name
    location              = var.location
    acr_login_server      = module.acr.acr_login_server
    aks_cluster_name      = module.aks.cluster_name
    apim_gateway_url      = module.apim.gateway_url
    appinsights_app_id    = module.observability.appinsights_app_id
    storage_account_name  = module.storage.storage_account_name
    cosmosdb_account_name = module.cosmosdb.account_name
    redis_hostname        = module.redis.hostname
    iothub_name           = module.iothub.iothub_name
  }
}
