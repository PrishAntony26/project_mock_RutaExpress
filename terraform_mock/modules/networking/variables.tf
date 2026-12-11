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

variable "vnet_address_space" {
  description = "CIDR para la Virtual Network"
  type        = list(string)
}

variable "subnet_aks_nodes_cidr" {
  description = "CIDR para subnet de nodos AKS"
  type        = string
}

variable "subnet_aks_pods_cidr" {
  description = "CIDR para subnet de pods AKS"
  type        = string
}

variable "subnet_private_endpoints_cidr" {
  description = "CIDR para subnet de Private Endpoints"
  type        = string
}

variable "subnet_apim_cidr" {
  description = "CIDR para subnet de API Management"
  type        = string
}

variable "subnet_functions_cidr" {
  description = "CIDR para subnet de Functions"
  type        = string
}

variable "tags" {
  description = "Tags para los recursos"
  type        = map(string)
  default     = {}
}
