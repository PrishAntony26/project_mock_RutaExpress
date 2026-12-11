# ============================================
# IoT Hub Module - Telemetría de Vehículos
# ============================================

# IoT Hub
resource "azurerm_iothub" "main" {
  name                = "${var.prefix}-iothub-${var.resource_suffix}"
  resource_group_name = var.resource_group_name
  location            = var.location

  sku {
    name     = var.sku
    capacity = var.capacity
  }

  tags = var.tags
}

# Enrutamiento de mensajes a Service Bus (eventos de telemetría)
resource "azurerm_iothub_route" "telemetry_to_servicebus" {
  resource_group_name = var.resource_group_name
  iothub_name         = azurerm_iothub.main.name
  name                = "telemetry-route"
  source              = "DeviceMessages"
  condition           = "true"
  endpoint_names      = [azurerm_iothub_endpoint_servicebus_topic.telemetry.name]
  enabled             = true
}

# Endpoint de Service Bus Topic
resource "azurerm_iothub_endpoint_servicebus_topic" "telemetry" {
  resource_group_name = var.resource_group_name
  iothub_name         = azurerm_iothub.main.name
  name                = "telemetry-endpoint"
  connection_string   = var.servicebus_connection_str
  entity_path         = var.servicebus_topic_name
}

# Shared Access Policy para devices
resource "azurerm_iothub_shared_access_policy" "devices" {
  name                = "devices-policy"
  resource_group_name = var.resource_group_name
  iothub_name         = azurerm_iothub.main.name

  registry_read   = true
  registry_write  = true
  service_connect = true
  device_connect  = true
}
