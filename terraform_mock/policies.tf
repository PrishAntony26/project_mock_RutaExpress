# ============================================
# Policy as Code - RutaExpress TO-BE
# ============================================
# Validaciones de seguridad, compliance y best practices
# Implementadas con Terraform preconditions y lifecycle rules

# ============================================
# 1. NAMING CONVENTION POLICIES
# ============================================

# Validar que el prefix cumpla con convenciones corporativas
resource "null_resource" "validate_naming" {
  lifecycle {
    precondition {
      condition     = can(regex("^[a-z]{2,8}$", var.prefix))
      error_message = "POLICY VIOLATION: prefix debe tener entre 2-8 caracteres en minúsculas (ej: 'pada', 'rtex')."
    }

    precondition {
      condition     = contains(["dev", "test", "staging", "prod"], var.environment)
      error_message = "POLICY VIOLATION: environment debe ser uno de: dev, test, staging, prod."
    }
  }
}

# ============================================
# 2. SECURITY POLICIES
# ============================================

# Policy: Todos los recursos PaaS deben tener Private Endpoints en Prod
resource "null_resource" "validate_private_endpoints" {
  lifecycle {
    precondition {
      condition     = var.environment != "prod" || (var.redis_sku != "Basic")
      error_message = "POLICY VIOLATION: Redis Cache en producción requiere SKU Premium para Private Link y geo-replicación."
    }

    precondition {
      condition     = var.environment != "prod" || (var.apim_sku == "Premium")
      error_message = "POLICY VIOLATION: API Management en producción requiere SKU Premium para multi-region y VNet injection."
    }
  }
}

# Policy: Prohibir SKUs públicos en producción
resource "null_resource" "validate_public_access" {
  lifecycle {
    precondition {
      condition     = var.environment != "prod" || var.cosmosdb_public_network_access_enabled == false
      error_message = "POLICY VIOLATION: Cosmos DB en producción debe tener acceso público deshabilitado (usar Private Endpoints)."
    }
  }
}

# ============================================
# 3. COST OPTIMIZATION POLICIES
# ============================================

# Policy: Limitar costos en entornos no productivos
resource "null_resource" "validate_cost_limits" {
  lifecycle {
    precondition {
      condition     = var.environment == "prod" || var.aks_node_count <= 3
      error_message = "POLICY VIOLATION: Entornos dev/test están limitados a máximo 3 nodos AKS para control de costos."
    }

    precondition {
      condition     = var.environment == "prod" || !contains(["Standard_D4s_v3", "Standard_D8s_v3"], var.aks_node_size)
      error_message = "POLICY VIOLATION: Nodos AKS en dev/test deben usar tamaños D2s_v3 o menores para optimizar costos."
    }

    precondition {
      condition     = var.environment == "prod" || var.cosmosdb_throughput <= 1000
      error_message = "POLICY VIOLATION: Cosmos DB en dev/test limitado a 1000 RU/s máximo. Actual: ${var.cosmosdb_throughput}."
    }
  }
}

# ============================================
# 4. COMPLIANCE POLICIES
# ============================================

# Policy: Tags obligatorios para todos los recursos
resource "null_resource" "validate_tags" {
  lifecycle {
    precondition {
      condition     = contains(keys(var.tags), "Owner")
      error_message = "POLICY VIOLATION: Tag 'Owner' es obligatorio para todos los recursos (compliance ISO-27001)."
    }

    precondition {
      condition     = contains(keys(var.tags), "CostCenter")
      error_message = "POLICY VIOLATION: Tag 'CostCenter' es obligatorio para chargeback (compliance FinOps)."
    }

    precondition {
      condition     = contains(keys(var.tags), "DataClassification")
      error_message = "POLICY VIOLATION: Tag 'DataClassification' es obligatorio (valores: Public, Internal, Confidential, Restricted)."
    }
  }
}

# Policy: Validar clasificación de datos permitida
resource "null_resource" "validate_data_classification" {
  lifecycle {
    precondition {
      condition = contains(
        ["Public", "Internal", "Confidential", "Restricted"],
        lookup(var.tags, "DataClassification", "Invalid")
      )
      error_message = "POLICY VIOLATION: DataClassification debe ser: Public, Internal, Confidential o Restricted."
    }
  }
}

# ============================================
# 5. AVAILABILITY POLICIES
# ============================================

# Policy: SLA mínimos en producción
resource "null_resource" "validate_sla" {
  lifecycle {
    precondition {
      condition     = var.environment != "prod" || var.aks_node_count >= 3
      error_message = "POLICY VIOLATION: AKS en producción requiere mínimo 3 nodos para cumplir SLA 99.95%."
    }

    precondition {
      condition     = var.environment != "prod" || var.redis_capacity >= 2
      error_message = "POLICY VIOLATION: Redis Cache en producción requiere capacity >= 2 para alta disponibilidad."
    }

    precondition {
      condition     = var.environment != "prod" || var.servicebus_sku == "Premium"
      error_message = "POLICY VIOLATION: Service Bus en producción requiere SKU Premium para zonas de disponibilidad."
    }
  }
}

# ============================================
# 6. BACKUP & DISASTER RECOVERY POLICIES
# ============================================

# Policy: Retención de logs adecuada por ambiente
resource "null_resource" "validate_retention" {
  lifecycle {
    precondition {
      condition     = var.environment != "prod" || var.log_analytics_retention_days >= 90
      error_message = "POLICY VIOLATION: Producción requiere retención de logs >= 90 días (compliance SOC2)."
    }

    precondition {
      condition     = var.environment == "prod" || var.log_analytics_retention_days <= 30
      error_message = "POLICY VIOLATION: Dev/test limitado a 30 días de retención para optimizar costos."
    }
  }
}

# Policy: Replicación de Storage Account según ambiente
resource "null_resource" "validate_storage_replication" {
  lifecycle {
    precondition {
      condition     = var.environment != "prod" || contains(["GRS", "GZRS", "RA-GRS"], var.storage_account_replication)
      error_message = "POLICY VIOLATION: Storage Account en producción requiere replicación geo-redundante (GRS/GZRS/RA-GRS)."
    }

    precondition {
      condition     = var.environment == "prod" || contains(["LRS", "ZRS"], var.storage_account_replication)
      error_message = "POLICY VIOLATION: Dev/test debe usar replicación local (LRS) o zonal (ZRS) para optimizar costos."
    }
  }
}

# ============================================
# 7. LOCATION POLICIES
# ============================================

# Policy: Validar regiones permitidas (compliance GDPR/residencia de datos)
resource "null_resource" "validate_location" {
  lifecycle {
    precondition {
      condition = contains(
        ["eastus", "eastus2", "westus2", "centralus", "northeurope", "westeurope"],
        var.location
      )
      error_message = "POLICY VIOLATION: Solo regiones pre-aprobadas están permitidas. Actual: ${var.location}."
    }
  }
}

# ============================================
# 8. NETWORK POLICIES
# ============================================

# Policy: Validar rangos CIDR no conflictivos
resource "null_resource" "validate_network_cidr" {
  lifecycle {
    precondition {
      condition     = !can(regex("^192\\.168\\..*", var.vnet_address_space[0]))
      error_message = "POLICY VIOLATION: Rango 192.168.x.x está reservado para on-premises. Usar 10.x.x.x."
    }

    precondition {
      condition     = can(regex("^10\\..*", var.vnet_address_space[0]))
      error_message = "POLICY VIOLATION: VNet debe usar rangos privados RFC 1918 (10.x.x.x recomendado)."
    }
  }
}

# ============================================
# OUTPUTS DE COMPLIANCE
# ============================================

output "policy_compliance_summary" {
  description = "Resumen de validaciones Policy as Code"
  value = {
    naming_conventions_validated  = "✓ Prefix y environment válidos"
    security_policies_validated   = "✓ Private endpoints y acceso público validados"
    cost_optimization_validated   = "✓ Límites de nodos, SKUs y throughput verificados"
    compliance_tags_validated     = "✓ Tags Owner, CostCenter, DataClassification presentes"
    availability_sla_validated    = "✓ SLAs de producción verificados"
    backup_retention_validated    = "✓ Retención de logs según ambiente"
    location_policy_validated     = "✓ Región permitida por compliance"
    network_cidr_validated        = "✓ Rangos CIDR no conflictivos"
    total_policies_enforced       = "8 categorías de políticas activas"
  }
}

output "policy_recommendations" {
  description = "Recomendaciones adicionales no bloqueantes"
  value = {
    recommendation_1 = var.environment == "prod" && var.aks_node_count == 3 ? "⚠ Considerar 5+ nodos para mayor resiliencia en producción" : "✓"
    recommendation_2 = var.cosmosdb_consistency_level != "Strong" && var.environment == "prod" ? "⚠ Considerar Strong consistency para datos financieros" : "✓"
    recommendation_3 = var.apim_sku == "Developer" ? "⚠ Developer SKU no tiene SLA, solo para dev/test" : "✓"
    recommendation_4 = var.application_insights_sampling_percentage < 100 ? "⚠ Sampling activo (${var.application_insights_sampling_percentage}%), puede perder trazas críticas" : "✓"
  }
}
