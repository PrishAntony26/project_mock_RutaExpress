# Policy as Code - Reference Guide

**Proyecto:** RutaExpress TO-BE Architecture Mock  
**Versión:** 1.0.0  
**Última actualización:** Noviembre 2026

## 📋 Resumen Ejecutivo

Este documento detalla todas las políticas automatizadas implementadas en el proyecto Terraform de RutaExpress. Las políticas se dividen en **8 categorías globales** y **validaciones a nivel módulo** para garantizar compliance, seguridad, y optimización de costos.

**Métricas:**
- 8 categorías de políticas globales
- 24+ reglas globales en `policies.tf`
- 10+ reglas a nivel módulo
- ~35 validaciones totales automatizadas
- 100% enforcement mediante Terraform preconditions

## 🎯 Categorías de Políticas Globales

### 1. Naming Convention Policies

**Objetivo:** Garantizar nombres consistentes y predecibles en todos los recursos.

| Policy ID | Regla | Ambiente | Acción |
|-----------|-------|----------|--------|
| NM-001 | Prefix debe ser 2-8 caracteres lowercase | Todos | BLOCK |
| NM-002 | Environment solo: dev, test, staging, prod | Todos | BLOCK |

**Ejemplos:**
```hcl
# ❌ FALLA
prefix = "PaDa123"
environment = "development"

# ✓ PASA
prefix = "pada"
environment = "dev"
```

**Implementación:** `policies.tf` líneas 10-23

---

### 2. Security Policies

**Objetivo:** Prevenir configuraciones inseguras, especialmente en producción.

| Policy ID | Regla | Ambiente | Acción |
|-----------|-------|----------|--------|
| SEC-001 | Redis en prod requiere SKU Premium | prod | BLOCK |
| SEC-002 | APIM en prod requiere SKU Premium | prod | BLOCK |
| SEC-003 | Cosmos DB en prod: acceso público deshabilitado | prod | BLOCK |

**Razonamiento:**
- **SEC-001**: Basic Redis no soporta Private Link ni geo-replicación
- **SEC-002**: Developer APIM no tiene SLA ni VNet injection
- **SEC-003**: GDPR y compliance requieren Private Endpoints en prod

**Ejemplos:**
```hcl
# ❌ FALLA en prod
environment = "prod"
redis_sku = "Basic"
cosmosdb_public_network_access_enabled = true

# ✓ PASA en prod
environment = "prod"
redis_sku = "Premium"
cosmosdb_public_network_access_enabled = false
```

**Implementación:** `policies.tf` líneas 28-47

---

### 3. Cost Optimization Policies

**Objetivo:** Controlar costos en entornos no productivos.

| Policy ID | Regla | Ambiente | Acción |
|-----------|-------|----------|--------|
| COST-001 | Máximo 3 nodos AKS en dev/test | dev, test | BLOCK |
| COST-002 | Nodos AKS <= D2s_v3 en dev/test | dev, test | BLOCK |
| COST-003 | Cosmos DB <= 1000 RU/s en dev/test | dev, test | BLOCK |

**Ahorro estimado:**
- COST-001: ~$70/mes por nodo evitado
- COST-002: ~$140/mes vs D4s_v3
- COST-003: ~$50/mes por cada 1000 RU/s ahorrados

**Ejemplos:**
```hcl
# ❌ FALLA en dev
environment = "dev"
aks_node_count = 5              # Límite: 3
aks_node_size = "Standard_D4s_v3"  # Límite: D2s_v3
cosmosdb_throughput = 2000      # Límite: 1000

# ✓ PASA en prod (sin límites)
environment = "prod"
aks_node_count = 10
cosmosdb_throughput = 5000
```

**Implementación:** `policies.tf` líneas 52-73

---

### 4. Compliance Policies

**Objetivo:** Cumplir con ISO-27001, SOC2, FinOps, GDPR.

| Policy ID | Regla | Standard | Acción |
|-----------|-------|----------|--------|
| COMP-001 | Tag 'Owner' obligatorio | ISO-27001 | BLOCK |
| COMP-002 | Tag 'CostCenter' obligatorio | FinOps | BLOCK |
| COMP-003 | Tag 'DataClassification' obligatorio | GDPR | BLOCK |
| COMP-004 | DataClassification valores válidos | GDPR | BLOCK |

**Valores permitidos DataClassification:**
- `Public`: Datos públicos
- `Internal`: Datos internos de la empresa
- `Confidential`: Información confidencial
- `Restricted`: Datos altamente restringidos (PII, financieros)

**Ejemplos:**
```hcl
# ❌ FALLA
tags = {
  Project = "RutaExpress"
}

# ✓ PASA
tags = {
  Project            = "RutaExpress"
  Owner              = "Architecture-Team"
  CostCenter         = "CC-LOG-001"
  DataClassification = "Internal"
}
```

**Auditoría:**
- Todos los recursos heredan tags de root module
- Tags visibles en Azure Cost Management
- Filtros automáticos por CostCenter

**Implementación:** `policies.tf` líneas 78-108

---

### 5. Availability Policies

**Objetivo:** Garantizar SLAs en producción mediante alta disponibilidad.

| Policy ID | Regla | SLA Target | Acción |
|-----------|-------|------------|--------|
| HA-001 | AKS prod >= 3 nodos | 99.95% | BLOCK |
| HA-002 | Redis prod capacity >= 2 | 99.9% | BLOCK |
| HA-003 | Service Bus prod = Premium | 99.95% | BLOCK |

**SLA Mapping:**
- **HA-001**: 3+ nodos distribuidos en zonas de disponibilidad
- **HA-002**: Cluster mode con réplicas
- **HA-003**: Premium habilita zona redundancy

**Ejemplos:**
```hcl
# ❌ FALLA en prod
environment = "prod"
aks_node_count = 2              # < 3 nodos
redis_capacity = 1              # < 2
servicebus_sku = "Standard"     # No AZ support

# ✓ PASA en prod
environment = "prod"
aks_node_count = 5
redis_capacity = 2
servicebus_sku = "Premium"
```

**Implementación:** `policies.tf` líneas 113-133

---

### 6. Backup & Disaster Recovery Policies

**Objetivo:** Proteger datos según criticidad del ambiente.

| Policy ID | Regla | RPO/RTO | Acción |
|-----------|-------|---------|--------|
| DR-001 | Log retention prod >= 90 días | - | BLOCK |
| DR-002 | Log retention dev/test <= 30 días | - | BLOCK |
| DR-003 | Storage prod = geo-redundante (GRS/GZRS) | 4-8 horas | BLOCK |
| DR-004 | Storage dev/test = local (LRS/ZRS) | - | BLOCK |

**Razonamiento:**
- **DR-001**: SOC2 requiere 90+ días para auditorías
- **DR-002**: Optimización de costos ($2.30/GB/mes)
- **DR-003**: RPO 4-8 horas con geo-replicación
- **DR-004**: LRS suficiente para ambientes temporales

**Ejemplos:**
```hcl
# ❌ FALLA en prod
environment = "prod"
log_analytics_retention_days = 60     # < 90
storage_account_replication = "LRS"   # No geo-redundante

# ✓ PASA en prod
environment = "prod"
log_analytics_retention_days = 90
storage_account_replication = "GZRS"
```

**Implementación:** `policies.tf` líneas 138-168

---

### 7. Location Policies

**Objetivo:** Compliance GDPR y residencia de datos.

| Policy ID | Regla | Compliance | Acción |
|-----------|-------|------------|--------|
| LOC-001 | Regiones pre-aprobadas solamente | GDPR | BLOCK |

**Regiones permitidas:**
- `eastus` - Virginia (US)
- `eastus2` - Virginia (US)
- `westus2` - Washington (US)
- `centralus` - Iowa (US)
- `northeurope` - Irlanda (EU)
- `westeurope` - Países Bajos (EU)

**Razonamiento:**
- Cumplimiento GDPR para datos EU
- Latencia optimizada para Latinoamérica
- Regiones con Azure Availability Zones

**Ejemplos:**
```hcl
# ❌ FALLA
location = "brazilsouth"  # No pre-aprobada

# ✓ PASA
location = "eastus2"
```

**Implementación:** `policies.tf` líneas 173-185

---

### 8. Network Policies

**Objetivo:** Prevenir conflictos de red con infraestructura on-premises.

| Policy ID | Regla | RFC | Acción |
|-----------|-------|-----|--------|
| NET-001 | Prohibir rango 192.168.x.x | RFC 1918 | BLOCK |
| NET-002 | Requerir rango privado 10.x.x.x | RFC 1918 | BLOCK |

**Rangos reservados:**
- `192.168.0.0/16` - On-premises RutaExpress
- `172.16.0.0/12` - Reservado para expansión

**Rangos permitidos:**
- `10.0.0.0/8` - Recomendado para Azure

**Ejemplos:**
```hcl
# ❌ FALLA
vnet_address_space = ["192.168.0.0/16"]  # Conflicto on-prem
vnet_address_space = ["1.2.3.0/24"]      # No RFC 1918

# ✓ PASA
vnet_address_space = ["10.0.0.0/16"]
```

**Implementación:** `policies.tf` líneas 190-203

---

## 🔧 Políticas a Nivel Módulo

### Redis Module

**Archivo:** `modules/redis/main.tf`

| Policy ID | Regla | Standard | Acción |
|-----------|-------|----------|--------|
| REDIS-001 | TLS 1.2 mínimo | PCI-DSS | BLOCK |
| REDIS-002 | Puerto no-SSL deshabilitado | Hardening | BLOCK |
| REDIS-003 | Prod: Premium + capacity >= 2 | HA | BLOCK |

**Validaciones:**
```hcl
minimum_tls_version = "1.2"
enable_non_ssl_port = false
```

---

### AKS Module

**Archivo:** `modules/aks/main.tf`

| Policy ID | Regla | Propósito | Acción |
|-----------|-------|-----------|--------|
| AKS-001 | Network Policy habilitado | Seguridad | BLOCK |
| AKS-002 | Azure Monitor obligatorio | Observability | BLOCK |
| AKS-003 | System Assigned Identity | Zero Trust | BLOCK |

**Validaciones:**
```hcl
network_profile.network_policy = "azure"
oms_agent.enabled = true
identity.type = "SystemAssigned"
```

---

### Storage Module

**Archivo:** `modules/storage/main.tf`

| Policy ID | Regla | Standard | Acción |
|-----------|-------|----------|--------|
| STOR-001 | TLS 1.2 mínimo | PCI-DSS | BLOCK |
| STOR-002 | HTTPS obligatorio | Hardening | BLOCK |
| STOR-003 | Blob versioning en prod | DR | BLOCK |

**Validaciones:**
```hcl
min_tls_version = "TLS1_2"
enable_https_traffic_only = true
blob_properties.versioning_enabled = true  # Solo prod
```

---

## 🧪 Testing

### Ejecución de Tests

**Linux/macOS:**
```bash
chmod +x test-policies.sh
./test-policies.sh
```

**Windows:**
```powershell
.\test-policies.ps1
```

### Output Esperado

```
============================================
Policy as Code Validation Tests
============================================

=== 1. NAMING CONVENTION POLICIES ===
Test 1.1: Invalid prefix with uppercase
✓ PASSED - Policy correctly blocked

...

============================================
Test Results Summary
============================================
Passed: 24
Failed: 0

✓ All policy tests passed!
```

---

## 📊 Compliance Reporting

### Ver Resumen de Compliance

```bash
terraform plan | grep "policy_compliance_summary" -A 10
```

**Output:**
```hcl
policy_compliance_summary = {
  naming_conventions_validated  = "✓ Prefix y environment válidos"
  security_policies_validated   = "✓ Private endpoints validados"
  cost_optimization_validated   = "✓ Límites verificados"
  compliance_tags_validated     = "✓ Tags Owner, CostCenter presentes"
  availability_sla_validated    = "✓ SLAs verificados"
  backup_retention_validated    = "✓ Retención según ambiente"
  location_policy_validated     = "✓ Región permitida"
  network_cidr_validated        = "✓ Rangos no conflictivos"
  total_policies_enforced       = "8 categorías activas"
}
```

### Recomendaciones No Bloqueantes

```bash
terraform plan | grep "policy_recommendations" -A 5
```

**Output:**
```hcl
policy_recommendations = {
  recommendation_1 = "⚠ Considerar 5+ nodos para mayor resiliencia"
  recommendation_2 = "⚠ Considerar Strong consistency para datos financieros"
  recommendation_3 = "⚠ Developer SKU no tiene SLA"
  recommendation_4 = "✓"
}
```

---

## 🚨 Excepciones y Waivers

### Proceso de Excepción

Si necesitas una excepción a una política:

1. **Documentar justificación técnica**
2. **Obtener aprobación del Architecture Lead**
3. **Modificar políticas en rama separada**
4. **Crear PR con evidencia de aprobación**

### Ejemplo de Waiver

```hcl
# WAIVER-2026-11-001: Autorizado por Architecture Lead
# Razón: Ambiente de demo con costos limitados
# Vencimiento: 2027-01-31
variable "allow_policy_bypass" {
  default = false
}

resource "null_resource" "validate_prod_redis" {
  lifecycle {
    precondition {
      condition     = var.allow_policy_bypass || (var.environment != "prod" || var.redis_sku == "Premium")
      error_message = "REDIS POLICY VIOLATION..."
    }
  }
}
```

---

## 📈 Métricas de Efectividad

| Métrica | Valor | Objetivo |
|---------|-------|----------|
| Despliegues bloqueados | TBD | < 5% |
| Tiempo promedio validación | ~30s | < 60s |
| Falsos positivos | 0 | 0 |
| Cobertura de políticas | 100% | 100% |
| Compliance score | 100% | > 95% |

---

## 🔄 Versionado de Políticas

### Historial de Cambios

**v1.0.0** (2026-11-21)
- Implementación inicial
- 8 categorías globales
- 3 módulos con validaciones
- Scripts de testing automatizados

### Próximas Políticas (Roadmap)

1. **Encryption at Rest** - Validar que todos los PaaS usen CMK
2. **Network Isolation** - Prohibir public endpoints en prod
3. **Resource Tagging Automation** - Auto-tag basado en contexto
4. **Budget Alerts** - Integración con Azure Cost Management

---

## 📚 Referencias

- [Terraform Preconditions](https://www.terraform.io/language/expressions/custom-conditions)
- [Azure Policy](https://learn.microsoft.com/azure/governance/policy/)
- [ISO 27001:2013](https://www.iso.org/standard/54534.html)
- [SOC 2 Type II](https://www.aicpa.org/soc4so)
- [PCI-DSS 3.2.1](https://www.pcisecuritystandards.org/)
- [GDPR](https://gdpr.eu/)

---

**Mantenedor:** Architecture Team  
**Contacto:** arquitectura@rutaexpress.com  
**Última revisión:** 2026-11-21
