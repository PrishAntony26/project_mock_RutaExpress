variable "resource_group_name" {
  description = "Nombre del Resource Group"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "prefix" {
  description = "Prefijo para nombrar recursos"
  type        = string
}

variable "environment" {
  description = "Ambiente (dev, staging, prod)"
  type        = string
}

variable "node_count" {
  description = "Número de nodos en el cluster"
  type        = number
  default     = 2
}

variable "node_size" {
  description = "Tamaño de VM para los nodos"
  type        = string
  default     = "Standard_D2s_v3"
}

variable "kubernetes_version" {
  description = "Versión de Kubernetes"
  type        = string
  default     = "1.28"
}

variable "vnet_subnet_id" {
  description = "ID de la subnet para los nodos"
  type        = string
}

variable "pod_subnet_id" {
  description = "ID de la subnet para los pods (Azure CNI)"
  type        = string
}

variable "log_analytics_workspace_id" {
  description = "ID del Log Analytics Workspace"
  type        = string
}

variable "acr_id" {
  description = "ID del Azure Container Registry (opcional)"
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags para los recursos"
  type        = map(string)
  default     = {}
}
