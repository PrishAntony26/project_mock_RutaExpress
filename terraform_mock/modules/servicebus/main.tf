# ============================================
# Service Bus Module - Namespace, Queues, Topics
# ============================================

# Service Bus Namespace
resource "azurerm_servicebus_namespace" "main" {
  name                = "${var.prefix}-sb-${var.resource_suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = var.sku
  capacity            = var.sku == "Premium" ? 1 : 0

  tags = var.tags
}

# ============================================
# Queues (para priorización de pedidos)
# ============================================

resource "azurerm_servicebus_queue" "queues" {
  for_each = toset(var.queue_names)

  name         = each.value
  namespace_id = azurerm_servicebus_namespace.main.id

  # Configuración de la cola
  max_size_in_megabytes                = 1024
  default_message_ttl                  = "P14D" # 14 días
  dead_lettering_on_message_expiration = true
  enable_partitioning                  = false
  max_delivery_count                   = 10

  # Lock duration para processing
  lock_duration = "PT5M" # 5 minutos
}

# ============================================
# Topics (para eventos de dominio)
# ============================================

resource "azurerm_servicebus_topic" "topics" {
  for_each = toset(var.topic_names)

  name         = each.value
  namespace_id = azurerm_servicebus_namespace.main.id

  max_size_in_megabytes = 1024
  default_message_ttl   = "P7D" # 7 días
  enable_partitioning   = false
}

# Subscription para topic domain-events (consumida por CQRS projector)
resource "azurerm_servicebus_subscription" "domain_events_cqrs" {
  name               = "cqrs-projector-sub"
  topic_id           = azurerm_servicebus_topic.topics["domain-events"].id
  max_delivery_count = 10
  lock_duration      = "PT5M"
}

# Subscription para topic domain-events (consumida por saga orchestrator)
resource "azurerm_servicebus_subscription" "domain_events_saga" {
  name               = "saga-orchestrator-sub"
  topic_id           = azurerm_servicebus_topic.topics["domain-events"].id
  max_delivery_count = 10
  lock_duration      = "PT5M"

  # Filtro para eventos de picking
  rule {
    name   = "PickingEvents"
    filter_type = "SqlFilter"
    sql_filter  = "EventType = 'PickingCompletado' OR EventType = 'PickingParcial'"
  }
}

# Subscription para inventory-events (consumida por portal/CRM)
resource "azurerm_servicebus_subscription" "inventory_events" {
  name               = "external-systems-sub"
  topic_id           = azurerm_servicebus_topic.topics["inventory-events"].id
  max_delivery_count = 10
  lock_duration      = "PT5M"
}

# ============================================
# Private Endpoint (para conexión segura desde AKS)
# ============================================

resource "azurerm_private_endpoint" "servicebus" {
  name                = "${var.prefix}-pe-sb-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "sb-private-connection"
    private_connection_resource_id = azurerm_servicebus_namespace.main.id
    is_manual_connection           = false
    subresource_names              = ["namespace"]
  }

  private_dns_zone_group {
    name                 = "sb-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.servicebus.id]
  }

  tags = var.tags
}

# Private DNS Zone para Service Bus
resource "azurerm_private_dns_zone" "servicebus" {
  name                = "privatelink.servicebus.windows.net"
  resource_group_name = var.resource_group_name

  tags = var.tags
}

# Link de DNS Zone a VNet
resource "azurerm_private_dns_zone_virtual_network_link" "servicebus" {
  name                  = "sb-dns-link"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.servicebus.name
  virtual_network_id    = var.vnet_id
  registration_enabled  = false

  tags = var.tags
}
