# ============================================
# Networking Module - VNet, Subnets, NSGs
# ============================================

# Virtual Network
resource "azurerm_virtual_network" "main" {
  name                = "${var.prefix}-vnet-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = var.vnet_address_space

  tags = var.tags
}

# ============================================
# Subnets
# ============================================

# Subnet para nodos de AKS
resource "azurerm_subnet" "aks_nodes" {
  name                 = "subnet-aks-nodes"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.subnet_aks_nodes_cidr]
}

# Subnet para pods de AKS (Azure CNI)
resource "azurerm_subnet" "aks_pods" {
  name                 = "subnet-aks-pods"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.subnet_aks_pods_cidr]

  delegation {
    name = "aks-delegation"
    service_delegation {
      name = "Microsoft.ContainerService/managedClusters"
      actions = [
        "Microsoft.Network/virtualNetworks/subnets/join/action"
      ]
    }
  }
}

# Subnet para Private Endpoints
resource "azurerm_subnet" "private_endpoints" {
  name                 = "subnet-private-endpoints"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.subnet_private_endpoints_cidr]
}

# Subnet para API Management
resource "azurerm_subnet" "apim" {
  name                 = "subnet-apim"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.subnet_apim_cidr]
}

# Subnet para Functions (VNet Integration)
resource "azurerm_subnet" "functions" {
  name                 = "subnet-functions"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.subnet_functions_cidr]

  delegation {
    name = "function-delegation"
    service_delegation {
      name = "Microsoft.Web/serverFarms"
      actions = [
        "Microsoft.Network/virtualNetworks/subnets/action"
      ]
    }
  }
}

# ============================================
# Network Security Groups
# ============================================

# NSG para nodos AKS
resource "azurerm_network_security_group" "aks_nodes" {
  name                = "${var.prefix}-nsg-aks-nodes-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name

  # Permitir tráfico desde Azure Load Balancer
  security_rule {
    name                       = "AllowAzureLoadBalancer"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "AzureLoadBalancer"
    destination_address_prefix = "*"
  }

  # Permitir tráfico desde APIM
  security_rule {
    name                       = "AllowAPIM"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = var.subnet_apim_cidr
    destination_address_prefix = "*"
  }

  tags = var.tags
}

# Asociar NSG a subnet de nodos AKS
resource "azurerm_subnet_network_security_group_association" "aks_nodes" {
  subnet_id                 = azurerm_subnet.aks_nodes.id
  network_security_group_id = azurerm_network_security_group.aks_nodes.id
}

# NSG para Private Endpoints
resource "azurerm_network_security_group" "private_endpoints" {
  name                = "${var.prefix}-nsg-pe-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name

  # Permitir tráfico desde AKS
  security_rule {
    name                       = "AllowAKS"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefixes    = [var.subnet_aks_nodes_cidr, var.subnet_aks_pods_cidr]
    destination_address_prefix = "*"
  }

  # Permitir tráfico desde Functions
  security_rule {
    name                       = "AllowFunctions"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = var.subnet_functions_cidr
    destination_address_prefix = "*"
  }

  tags = var.tags
}

# Asociar NSG a subnet de Private Endpoints
resource "azurerm_subnet_network_security_group_association" "private_endpoints" {
  subnet_id                 = azurerm_subnet.private_endpoints.id
  network_security_group_id = azurerm_network_security_group.private_endpoints.id
}

# NSG para APIM
resource "azurerm_network_security_group" "apim" {
  name                = "${var.prefix}-nsg-apim-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name

  # Permitir HTTPS desde Internet
  security_rule {
    name                       = "AllowHTTPS"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }

  # Permitir gestión de Azure
  security_rule {
    name                       = "AllowAzureManagement"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3443"
    source_address_prefix      = "ApiManagement"
    destination_address_prefix = "*"
  }

  tags = var.tags
}

# Asociar NSG a subnet de APIM
resource "azurerm_subnet_network_security_group_association" "apim" {
  subnet_id                 = azurerm_subnet.apim.id
  network_security_group_id = azurerm_network_security_group.apim.id
}
