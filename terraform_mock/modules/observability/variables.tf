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

variable "resource_suffix" {
  description = "Sufijo aleatorio para nombres únicos"
  type        = string
}

variable "retention_days" {
  description = "Días de retención de logs"
  type        = number
  default     = 30
}

variable "sampling_percentage" {
  description = "Porcentaje de sampling para Application Insights"
  type        = number
  default     = 100
}

variable "tags" {
  description = "Tags para los recursos"
  type        = map(string)
  default     = {}
}
