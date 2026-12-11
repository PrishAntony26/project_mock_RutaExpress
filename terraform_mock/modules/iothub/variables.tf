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
  default = "B1"
}

variable "capacity" {
  type    = number
  default = 1
}

variable "servicebus_connection_str" {
  type      = string
  sensitive = true
}

variable "servicebus_topic_name" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
