variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "prefix" {
  type = string
}

variable "environment" {
  type = string
}

variable "resource_suffix" {
  type = string
}

variable "sku" {
  type    = string
  default = "Basic"
  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.sku)
    error_message = "SKU must be Basic, Standard, or Premium"
  }
}

variable "aks_kubelet_identity_object_id" {
  type        = string
  description = "Object ID del kubelet identity de AKS para AcrPull role"
}

variable "private_endpoint_subnet_id" {
  type = string
}

variable "vnet_id" {
  type = string
}

variable "replication_locations" {
  type        = list(string)
  default     = []
  description = "Locations for geo-replication (only Premium SKU)"
}

variable "tags" {
  type    = map(string)
  default = {}
}
