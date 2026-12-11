# ============================================
# Storage Account Module - Blob + Event Grid
# ============================================

# Storage Account
resource "azurerm_storage_account" "main" {
  name                     = "${var.prefix}st${var.resource_suffix}"
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = var.account_tier
  account_replication_type = var.replication_type
  account_kind             = "StorageV2"
  min_tls_version          = "TLS1_2"

  blob_properties {
    versioning_enabled = true
    
    delete_retention_policy {
      days = 7
    }
  }

  tags = var.tags
}

# Container para almacenar archivos de pedidos masivos
resource "azurerm_storage_container" "orders_bulk" {
  name                  = "orders-bulk"
  storage_account_name  = azurerm_storage_account.main.name
  container_access_type = "private"
}

# Event Grid System Topic (para detectar nuevos blobs)
resource "azurerm_eventgrid_system_topic" "storage" {
  name                   = "${var.prefix}-egsys-storage-${var.environment}"
  resource_group_name    = var.resource_group_name
  location               = var.location
  source_arm_resource_id = azurerm_storage_account.main.id
  topic_type             = "Microsoft.Storage.StorageAccounts"

  tags = var.tags
}

# Private Endpoint para Blob Storage
resource "azurerm_private_endpoint" "blob" {
  name                = "${var.prefix}-pe-blob-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "blob-private-connection"
    private_connection_resource_id = azurerm_storage_account.main.id
    is_manual_connection           = false
    subresource_names              = ["blob"]
  }

  private_dns_zone_group {
    name                 = "blob-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.blob.id]
  }

  tags = var.tags
}

# Private DNS Zone para Blob Storage
resource "azurerm_private_dns_zone" "blob" {
  name                = "privatelink.blob.core.windows.net"
  resource_group_name = var.resource_group_name

  tags = var.tags
}

# Link de DNS Zone a VNet
resource "azurerm_private_dns_zone_virtual_network_link" "blob" {
  name                  = "blob-dns-link"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.blob.name
  virtual_network_id    = var.vnet_id
  registration_enabled  = false

  tags = var.tags
}


# ============================================
# Policy as Code - Module Level Validations
# ============================================

# Policy: Storage debe usar TLS 1.2 mínimo
resource "null_resource" "validate_storage_tls" {
  lifecycle {
    precondition {
      condition     = azurerm_storage_account.main.min_tls_version == "TLS1_2"
      error_message = "STORAGE POLICY VIOLATION: TLS 1.2 es el mínimo requerido (compliance PCI-DSS)."
    }
  }
}

# Policy: Storage debe tener HTTPS obligatorio
resource "null_resource" "validate_storage_https" {
  lifecycle {
    precondition {
      condition     = azurerm_storage_account.main.enable_https_traffic_only == true
      error_message = "STORAGE POLICY VIOLATION: HTTPS debe ser obligatorio (security hardening)."
    }
  }
}

# Policy: Storage en producción debe tener blob versioning
resource "null_resource" "validate_storage_versioning" {
  lifecycle {
    precondition {
      condition     = var.environment != "prod" || azurerm_storage_account.main.blob_properties[0].versioning_enabled == true
      error_message = "STORAGE POLICY VIOLATION: Blob versioning es obligatorio en producción (disaster recovery)."
    }
  }
}
