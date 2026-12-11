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
  default = "Developer"
}

variable "publisher_name" {
  type = string
}

variable "publisher_email" {
  type = string
}

variable "appinsights_instrumentation_key" {
  type      = string
  sensitive = true
}

variable "subnet_id" {
  type = string
}

variable "redis_connection_string" {
  type      = string
  sensitive = true
}

variable "aks_ingress_ip" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
