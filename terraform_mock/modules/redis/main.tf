# ============================================
# Redis Cache Module - con Private Endpoint
# ============================================

# Redis Cache
resource "azurerm_redis_cache" "main" {
  name                = "${var.prefix}-redis-${var.resource_suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  capacity            = var.capacity
  family              = var.sku == "Premium" ? "P" : "C"
  sku_name            = var.sku
  enable_non_ssl_port = false
  minimum_tls_version = "1.2"

  redis_configuration {
    maxmemory_policy = "allkeys-lru"
  }

  tags = var.tags
}

# Private Endpoint para Redis
resource "azurerm_private_endpoint" "redis" {
  name                = "${var.prefix}-pe-redis-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "redis-private-connection"
    private_connection_resource_id = azurerm_redis_cache.main.id
    is_manual_connection           = false
    subresource_names              = ["redisCache"]
  }

  private_dns_zone_group {
    name                 = "redis-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.redis.id]
  }

  tags = var.tags
}

# Private DNS Zone para Redis
resource "azurerm_private_dns_zone" "redis" {
  name                = "privatelink.redis.cache.windows.net"
  resource_group_name = var.resource_group_name

  tags = var.tags
}

# Link de DNS Zone a VNet
resource "azurerm_private_dns_zone_virtual_network_link" "redis" {
  name                  = "redis-dns-link"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.redis.name
  virtual_network_id    = var.vnet_id
  registration_enabled  = false

  tags = var.tags
}

# ============================================
# Policy as Code - Module Level Validations
# ============================================

# Policy: Redis debe usar TLS 1.2 mínimo
resource "null_resource" "validate_redis_tls" {
  lifecycle {
    precondition {
      condition     = azurerm_redis_cache.main.minimum_tls_version == "1.2"
      error_message = "REDIS POLICY VIOLATION: TLS 1.2 es el mínimo requerido (compliance PCI-DSS)."
    }

    precondition {
      condition     = azurerm_redis_cache.main.enable_non_ssl_port == false
      error_message = "REDIS POLICY VIOLATION: Puerto no-SSL debe estar deshabilitado (security hardening)."
    }
  }
}

# Policy: Redis Premium debe tener zona redundancy en prod
resource "null_resource" "validate_redis_ha" {
  lifecycle {
    precondition {
      condition     = var.environment != "prod" || (var.sku == "Premium" && var.capacity >= 2)
      error_message = "REDIS POLICY VIOLATION: Producción requiere SKU Premium con capacity >= 2 para alta disponibilidad."
    }
  }
}
