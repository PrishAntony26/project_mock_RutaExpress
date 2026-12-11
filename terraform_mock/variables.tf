# ============================================
# Variables Globales
# ============================================

variable "subscription_id" {
  description = "Azure Subscription ID"
  type        = string
  default     = "dae9efe2-426a-42a6-bc31-f93b033c296f"
}

variable "resource_group_name" {
  description = "Nombre del Resource Group existente"
  type        = string
  default     = "rg-prg-arq-multinube"
}

variable "location" {
  description = "Azure region donde se desplegarán los recursos"
  type        = string
  default     = "eastus2"
}

variable "prefix" {
  description = "Prefijo para nombrar recursos (Python Azure Demo Architecture)"
  type        = string
  default     = "pada"
}

variable "environment" {
  description = "Ambiente de despliegue"
  type        = string
  default     = "dev"
}

variable "tags" {
  description = "Tags comunes para todos los recursos"
  type        = map(string)
  default = {
    Project            = "RutaExpress-TO-BE-Mock"
    Environment        = "Development"
    ManagedBy          = "Terraform"
    Owner              = "Architecture-Team"
    CostCenter         = "CC-LOG-001"
    DataClassification = "Internal"
  }
}

# ============================================
# Variables de Networking
# ============================================

variable "vnet_address_space" {
  description = "CIDR para la Virtual Network"
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "subnet_aks_nodes_cidr" {
  description = "CIDR para subnet de nodos AKS"
  type        = string
  default     = "10.0.1.0/24"
}

variable "subnet_aks_pods_cidr" {
  description = "CIDR para subnet de pods AKS (Azure CNI)"
  type        = string
  default     = "10.0.2.0/23"
}

variable "subnet_private_endpoints_cidr" {
  description = "CIDR para subnet de Private Endpoints"
  type        = string
  default     = "10.0.4.0/24"
}

variable "subnet_apim_cidr" {
  description = "CIDR para subnet de API Management"
  type        = string
  default     = "10.0.5.0/24"
}

variable "subnet_functions_cidr" {
  description = "CIDR para subnet de Functions (VNet Integration)"
  type        = string
  default     = "10.0.6.0/24"
}

# ============================================
# Variables de ACR
# ============================================

variable "acr_sku" {
  description = "SKU de Azure Container Registry"
  type        = string
  default     = "Basic"
}

# ============================================
# Variables de AKS
# ============================================

variable "aks_node_count" {
  description = "Número de nodos en el cluster AKS"
  type        = number
  default     = 2
}

variable "aks_node_size" {
  description = "Tamaño de VM para nodos AKS"
  type        = string
  default     = "Standard_D2s_v3"
}

variable "aks_kubernetes_version" {
  description = "Versión de Kubernetes"
  type        = string
  default     = "1.28"
}

# ============================================
# Variables de Service Bus
# ============================================

variable "servicebus_sku" {
  description = "SKU de Service Bus (Basic, Standard, Premium)"
  type        = string
  default     = "Standard"
}

variable "queue_names" {
  description = "Nombres de las colas de Service Bus"
  type        = list(string)
  default     = ["orders-high", "orders-normal", "orders-low"]
}

variable "topic_names" {
  description = "Nombres de los topics de Service Bus"
  type        = list(string)
  default     = ["domain-events", "inventory-events"]
}

# ============================================
# Variables de Redis Cache
# ============================================

variable "redis_sku" {
  description = "SKU de Redis Cache"
  type        = string
  default     = "Basic"
}

variable "redis_capacity" {
  description = "Capacidad de Redis (0=250MB, 1=1GB, 2=2.5GB, etc.)"
  type        = number
  default     = 1
}

# ============================================
# Variables de Cosmos DB
# ============================================

variable "cosmosdb_consistency_level" {
  description = "Nivel de consistencia de Cosmos DB"
  type        = string
  default     = "Session"
}

variable "cosmosdb_throughput" {
  description = "Throughput en RU/s para el container"
  type        = number
  default     = 400
}

# ============================================
# Variables de API Management
# ============================================

variable "apim_sku" {
  description = "SKU de API Management"
  type        = string
  default     = "Developer"
}

variable "apim_publisher_name" {
  description = "Nombre del publicador de APIM"
  type        = string
  default     = "RutaExpress Architecture Team"
}

variable "apim_publisher_email" {
  description = "Email del publicador de APIM"
  type        = string
  default     = "arquitectura@rutaexpress.com"
}

# ============================================
# Variables de Storage Account
# ============================================

variable "storage_account_tier" {
  description = "Tier del Storage Account"
  type        = string
  default     = "Standard"
}

variable "storage_account_replication" {
  description = "Tipo de replicación del Storage Account"
  type        = string
  default     = "LRS"
}

# ============================================
# Variables de IoT Hub
# ============================================

variable "iothub_sku" {
  description = "SKU de IoT Hub"
  type        = string
  default     = "B1"
}

variable "iothub_capacity" {
  description = "Capacidad de IoT Hub (units)"
  type        = number
  default     = 1
}

# ============================================
# Variables de Observabilidad
# ============================================

variable "log_analytics_retention_days" {
  description = "Días de retención de logs en Log Analytics"
  type        = number
  default     = 30
}

variable "application_insights_sampling_percentage" {
  description = "Porcentaje de sampling para Application Insights"
  type        = number
  default     = 100
}

# ============================================
# Variables para Policy as Code
# ============================================

variable "cosmosdb_public_network_access_enabled" {
  description = "Habilitar acceso público a Cosmos DB (deshabilitado en prod por seguridad)"
  type        = bool
  default     = true  # dev/test: true, prod: false
}
