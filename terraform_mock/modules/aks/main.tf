# ============================================
# AKS Module - Azure Kubernetes Service
# ============================================

# AKS Cluster
resource "azurerm_kubernetes_cluster" "main" {
  name                = "${var.prefix}-aks-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  dns_prefix          = "${var.prefix}-aks-${var.environment}"
  kubernetes_version  = var.kubernetes_version

  # Node Pool por defecto
  default_node_pool {
    name                = "default"
    node_count          = var.node_count
    vm_size             = var.node_size
    vnet_subnet_id      = var.vnet_subnet_id
    pod_subnet_id       = var.pod_subnet_id
    enable_auto_scaling = false
    type                = "VirtualMachineScaleSets"
    
    upgrade_settings {
      max_surge = "10%"
    }
  }

  # Identidad para el cluster
  identity {
    type = "SystemAssigned"
  }

  # Networking con Azure CNI
  network_profile {
    network_plugin    = "azure"
    network_policy    = "azure"
    load_balancer_sku = "standard"
    service_cidr      = "10.1.0.0/16"
    dns_service_ip    = "10.1.0.10"
  }

  # Integración con Azure Monitor
  oms_agent {
    log_analytics_workspace_id = var.log_analytics_workspace_id
  }

  # Azure AD RBAC (deshabilitado para simplificar el mock)
  azure_active_directory_role_based_access_control {
    managed = false
  }

  tags = var.tags
}

# Role Assignment para que AKS pueda acceder a la subnet
resource "azurerm_role_assignment" "aks_network" {
  scope                = var.vnet_subnet_id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_kubernetes_cluster.main.identity[0].principal_id
}

# Role Assignment para que AKS pueda pull imágenes de ACR (si se usa)
resource "azurerm_role_assignment" "aks_acr" {
  count                = var.acr_id != null ? 1 : 0
  scope                = var.acr_id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.main.kubelet_identity[0].object_id
}


# ============================================
# Policy as Code - Module Level Validations
# ============================================

# Policy: AKS debe usar network policy en producción
resource "null_resource" "validate_aks_network_policy" {
  lifecycle {
    precondition {
      condition     = var.environment != "prod" || azurerm_kubernetes_cluster.main.network_profile[0].network_policy == "azure"
      error_message = "AKS POLICY VIOLATION: Network Policy debe estar habilitado en producción (security requirement)."
    }
  }
}

# Policy: AKS debe tener monitoring habilitado
resource "null_resource" "validate_aks_monitoring" {
  lifecycle {
    precondition {
      condition     = length(azurerm_kubernetes_cluster.main.oms_agent) > 0
      error_message = "AKS POLICY VIOLATION: Integración con Azure Monitor es obligatoria (observability requirement)."
    }
  }
}

# Policy: AKS debe usar System Assigned Identity
resource "null_resource" "validate_aks_identity" {
  lifecycle {
    precondition {
      condition     = azurerm_kubernetes_cluster.main.identity[0].type == "SystemAssigned"
      error_message = "AKS POLICY VIOLATION: System Assigned Identity es obligatoria (security best practice)."
    }
  }
}
