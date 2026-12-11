# ============================================
# Cosmos DB Module - SQL API para CQRS
# ============================================

# Cosmos DB Account
resource "azurerm_cosmosdb_account" "main" {
  name                = "${var.prefix}-cosmos-${var.resource_suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  offer_type          = "Standard"
  kind                = "GlobalDocumentDB"

  consistency_policy {
    consistency_level       = var.consistency_level
    max_interval_in_seconds = 10
    max_staleness_prefix    = 200
  }

  geo_location {
    location          = var.location
    failover_priority = 0
  }

  capabilities {
    name = "EnableServerless"
  }

  tags = var.tags
}

# Database
resource "azurerm_cosmosdb_sql_database" "main" {
  name                = "rutaexpress-db"
  resource_group_name = azurerm_cosmosdb_account.main.resource_group_name
  account_name        = azurerm_cosmosdb_account.main.name
}

# Container para order-view (CQRS read model)
resource "azurerm_cosmosdb_sql_container" "order_view" {
  name                = "order-view"
  resource_group_name = azurerm_cosmosdb_account.main.resource_group_name
  account_name        = azurerm_cosmosdb_account.main.name
  database_name       = azurerm_cosmosdb_sql_database.main.name
  partition_key_path  = "/customerId"

  indexing_policy {
    indexing_mode = "consistent"

    included_path {
      path = "/*"
    }

    excluded_path {
      path = "/\"_etag\"/?"
    }
  }

  default_ttl = -1 # Sin TTL, datos permanentes
}

# Private Endpoint para Cosmos DB
resource "azurerm_private_endpoint" "cosmosdb" {
  name                = "${var.prefix}-pe-cosmos-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "cosmos-private-connection"
    private_connection_resource_id = azurerm_cosmosdb_account.main.id
    is_manual_connection           = false
    subresource_names              = ["Sql"]
  }

  private_dns_zone_group {
    name                 = "cosmos-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.cosmosdb.id]
  }

  tags = var.tags
}

# Private DNS Zone para Cosmos DB
resource "azurerm_private_dns_zone" "cosmosdb" {
  name                = "privatelink.documents.azure.com"
  resource_group_name = var.resource_group_name

  tags = var.tags
}

# Link de DNS Zone a VNet
resource "azurerm_private_dns_zone_virtual_network_link" "cosmosdb" {
  name                  = "cosmos-dns-link"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.cosmosdb.name
  virtual_network_id    = var.vnet_id
  registration_enabled  = false

  tags = var.tags
}
