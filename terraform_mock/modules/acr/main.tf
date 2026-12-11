# ============================================
# Azure Container Registry Module
# ============================================

# Azure Container Registry
resource "azurerm_container_registry" "main" {
  name                = "${var.prefix}acr${var.resource_suffix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = var.sku
  admin_enabled       = true  # Para simplificar el mock, en producción usar Service Principal

  # Public network access (para push desde local)
  public_network_access_enabled = true

  # Replication para HA (solo en Premium SKU)
  dynamic "georeplications" {
    for_each = var.sku == "Premium" ? var.replication_locations : []
    content {
      location = georeplications.value
      zone_redundancy_enabled = false
    }
  }

  tags = var.tags
}

# Role Assignment: AKS puede pull imágenes del ACR
resource "azurerm_role_assignment" "aks_acr_pull" {
  scope                = azurerm_container_registry.main.id
  role_definition_name = "AcrPull"
  principal_id         = var.aks_kubelet_identity_object_id
}

# Private Endpoint para ACR (conexión privada desde AKS)
resource "azurerm_private_endpoint" "acr" {
  name                = "${var.prefix}-pe-acr-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "acr-private-connection"
    private_connection_resource_id = azurerm_container_registry.main.id
    is_manual_connection           = false
    subresource_names              = ["registry"]
  }

  private_dns_zone_group {
    name                 = "acr-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.acr.id]
  }

  tags = var.tags
}

# Private DNS Zone para ACR
resource "azurerm_private_dns_zone" "acr" {
  name                = "privatelink.azurecr.io"
  resource_group_name = var.resource_group_name

  tags = var.tags
}

# Link de DNS Zone a VNet
resource "azurerm_private_dns_zone_virtual_network_link" "acr" {
  name                  = "acr-dns-link"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.acr.name
  virtual_network_id    = var.vnet_id
  registration_enabled  = false

  tags = var.tags
}
