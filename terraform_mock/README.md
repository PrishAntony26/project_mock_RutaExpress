# Terraform Mock - Arquitectura TO-BE RutaExpress

Este directorio contiene la infraestructura como código (IaC) para desplegar un mock simplificado de la arquitectura TO-BE de RutaExpress en Azure.

## 📁 Estructura del Proyecto

```
terraform_mock/
├── main.tf                    # Orquestación principal y data sources
├── variables.tf               # Variables de entrada configurables
├── providers.tf               # Configuración de providers (azurerm, kubernetes)
├── outputs.tf                 # Outputs para debugging y testing
├── policies.tf                # Policy as Code - validaciones y compliance
├── terraform.tfvars.example   # Configuraciones por ambiente
├── test-policies.sh           # Script de testing (Linux/macOS)
├── test-policies.ps1          # Script de testing (Windows)
├── README.md                  # Este archivo
└── modules/                   # Módulos de Terraform por servicio
    ├── networking/            # VNet, subnets, NSGs, Private Endpoints
    ├── aks/                   # Azure Kubernetes Service + policies
    ├── servicebus/            # Service Bus (colas y topics)
    ├── redis/                 # Redis Cache + Private Endpoint + policies
    ├── cosmosdb/              # Cosmos DB para CQRS
    ├── storage/               # Storage Account + Event Grid + policies
    ├── functions/             # Function Apps (serverless)
    ├── apim/                  # API Management
    ├── observability/         # Application Insights + Log Analytics
    ├── iothub/                # IoT Hub para telemetría
    └── acr/                   # Azure Container Registry
```
    ├── networking/      # VNet, subnets, NSGs, Private Endpoints
    ├── aks/             # Azure Kubernetes Service
    ├── servicebus/      # Service Bus (colas y topics)
    ├── redis/           # Redis Cache con Private Endpoint
    ├── cosmosdb/        # Cosmos DB para CQRS
    ├── storage/         # Storage Account + Event Grid
    ├── functions/       # Function Apps (serverless)
    ├── apim/            # API Management
    ├── observability/   # Application Insights + Log Analytics
    └── iothub/          # IoT Hub para telemetría
```

## 🎯 Recursos Desplegados

### Componentes de Infraestructura

| Recurso | Tipo | SKU/Tier | Propósito |
|---------|------|----------|-----------|
| **AKS Cluster** | Kubernetes | 2 nodos Standard_D2s_v3 | Hosting de microservicios |
| **Service Bus** | Messaging | Standard | Colas (3) + Topics (2) para eventos |
| **Redis Cache** | Cache | Basic 1GB | Deduplicación + health check WMS |
| **Cosmos DB** | NoSQL | 400 RU/s | Vista materializada CQRS |
| **Storage Account** | Blob Storage | Standard LRS | Ingesta de archivos masivos |
| **IoT Hub** | IoT | B1 (Basic) | Telemetría de 2,700+ vehículos |
| **Function Apps** | Serverless | Consumption Plan | Workers event-driven |
| **API Management** | API Gateway | Developer | Edge gateway con políticas |
| **App Insights** | Observability | Standard | Traces, metrics, logs |
| **Log Analytics** | Logs | 30 días retención | Queries KQL centralizadas |

### Microservicios Desplegados en AKS

Namespace: `orders`

1. **api-ingesta**: Validación de pedidos (RF-01)
2. **deduplicador**: Idempotencia con Redis (UUID v4)
3. **clasificador-sla**: Routing a colas por SLA
4. **s3-worker**: Procesamiento de archivos masivos
5. **wms-adapter**: Pull controlado con WRR (5-2-1)
6. **saga-orchestrator**: Orquestación de pedidos parciales
7. **cqrs-projector**: Proyección de eventos a Cosmos DB
8. **api-estado**: Query API para tracking

## 🚀 Pre-requisitos

### Software Requerido

```bash
# Azure CLI
az version  # >= 2.50.0

# Terraform
terraform version  # >= 1.5.0

# kubectl (opcional, para validación)
kubectl version --client  # >= 1.28.0
```

### Credenciales Azure

```bash
# Login en Azure
az login

# Configurar subscription
az account set --subscription "dae9efe2-426a-42a6-bc31-f93b033c296f"

# Verificar subscription activa
az account show --output table
```

## 📋 Variables Configurables

Las variables principales están en `variables.tf`. Las más relevantes:

```hcl
# Identidad de Azure
subscription_id      = "dae9efe2-426a-42a6-bc31-f93b033c296f"
resource_group_name  = "rg-prg-arq-multinube"
location             = "eastus2"

# Naming
prefix               = "pada"  # Python Azure Demo Architecture
environment          = "dev"

# Networking
vnet_address_space   = ["10.0.0.0/16"]

# AKS
aks_node_count       = 2
aks_node_size        = "Standard_D2s_v3"

# SKUs (tier económico)
redis_sku            = "Basic"
apim_sku             = "Developer"
servicebus_sku       = "Standard"
```

## 🔧 Despliegue

### 1. Inicializar Terraform

```bash
cd terraform_mock

# Inicializar providers y módulos
terraform init
```

### 2. Validar Configuración

```bash
# Validar sintaxis
terraform validate

# Ver plan de ejecución (sin aplicar)
terraform plan
```

### 3. Desplegar Infraestructura

```bash
# Aplicar cambios (despliegue completo)
terraform apply

# Confirmar con 'yes' cuando se solicite
# Tiempo estimado: 20-30 minutos
```

### 4. Verificar Despliegue

```bash
# Ver outputs
terraform output

# Ver URLs de acceso rápido
terraform output quick_access

# Ver comandos de testing
terraform output testing_commands
```

## ✅ Validación Post-Despliegue

### Probar Policy as Code

Validar que las políticas funcionen correctamente:

#### Opción 1: Script Automatizado (Recomendado)

**Linux/macOS:**
```bash
# Dar permisos de ejecución
chmod +x test-policies.sh

# Ejecutar todas las pruebas
./test-policies.sh
```

**Windows (PowerShell):**
```powershell
# Ejecutar todas las pruebas
.\test-policies.ps1
```

**Output esperado:**
```
============================================
Policy as Code Validation Tests
============================================

=== 1. NAMING CONVENTION POLICIES ===

Test 1.1: Invalid prefix with uppercase and numbers
✓ PASSED - Policy correctly blocked invalid configuration

Test 1.2: Valid prefix lowercase
✓ PASSED - Valid configuration accepted

...

============================================
Test Results Summary
============================================
Passed: 24
Failed: 0

✓ All policy tests passed!
```

#### Opción 2: Tests Manuales

```bash
# Test 1: Naming convention inválida (debe fallar)
terraform plan -var="prefix=INVALID123"
# Esperado: Error sobre naming convention

# Test 2: Tags faltantes (debe fallar)
terraform plan -var='tags={Project="Test"}'
# Esperado: Error sobre tags Owner, CostCenter, DataClassification

# Test 3: Prod con SKU inseguro (debe fallar)
terraform plan -var="environment=prod" -var="redis_sku=Basic"
# Esperado: Error sobre Redis requiring Premium in prod

# Test 4: Dev con demasiados nodos (debe fallar)
terraform plan -var="environment=dev" -var="aks_node_count=5"
# Esperado: Error sobre límite de 3 nodos en dev/test

# Test 5: Rango CIDR inválido (debe fallar)
terraform plan -var='vnet_address_space=["192.168.0.0/16"]'
# Esperado: Error sobre rango reservado para on-premises

# Test 6: Configuración válida dev (debe pasar)
terraform plan
# Esperado: Plan success con 8 políticas validadas

# Test 7: Ver resumen de compliance
terraform plan -out=tfplan
terraform show -json tfplan | jq '.values.outputs.policy_compliance_summary.value'
```

**Ejemplo de output esperado (política fallida):**

```
╷
│ Error: Resource precondition failed
│ 
│   on policies.tf line 15, in resource "null_resource" "validate_naming":
│   15:       condition     = can(regex("^[a-z]{2,8}$", var.prefix))
│     ├────────────────
│     │ var.prefix is "INVALID123"
│ 
│ POLICY VIOLATION: prefix debe tener entre 2-8 caracteres en minúsculas (ej: 'pada', 'rtex').
╵
```

### Verificar AKS

```bash
# Obtener credenciales de kubectl
az aks get-credentials --resource-group rg-prg-arq-multinube --name pada-aks-dev

# Listar nodos
kubectl get nodes

# Listar pods en namespace orders
kubectl get pods -n orders

# Ver logs de un pod
kubectl logs -n orders -l app=api-ingesta --tail=50
```

### Verificar API Management

```bash
# Obtener URL del gateway
APIM_URL=$(terraform output -raw apim_gateway_url)

# Test health check
curl $APIM_URL/health

# Test API de pedidos (requiere subscription key)
curl -X GET $APIM_URL/api/v1/orders \
  -H "Ocp-Apim-Subscription-Key: YOUR_KEY"
```

### Verificar Application Insights

```bash
# Abrir Application Map
terraform output -raw quick_access | jq -r '.application_map'

# Abrir Live Metrics
terraform output -raw quick_access | jq -r '.live_metrics'
```

## 🔍 Troubleshooting

### Error: "Resource already exists"

Si algún recurso ya existe (ej. nombre de Storage Account duplicado):

```bash
# Terraform maneja automáticamente con random_string suffix
# Si persiste, cambiar el prefix en variables.tf
```

### Error: "Insufficient permissions"

```bash
# Verificar rol en la subscription
az role assignment list --assignee $(az account show --query user.name -o tsv) --scope /subscriptions/dae9efe2-426a-42a6-bc31-f93b033c296f

# Rol requerido: Contributor o Owner
```

### Error: "Kubernetes provider configuration"

```bash
# El provider de Kubernetes depende de que AKS se cree primero
# Terraform maneja esto con depends_on automático
# Si falla, ejecutar terraform apply nuevamente
```

### Pods no inician en AKS

```bash
# Ver eventos del namespace
kubectl describe pods -n orders

# Ver logs del pod con error
kubectl logs -n orders <pod-name> --previous

# Verificar ConfigMap y Secrets
kubectl get configmap app-config -n orders -o yaml
kubectl get secret app-secrets -n orders -o yaml
```

## 📊 Monitoreo

### Application Map (Visualización Centralizada)

**URL:** Azure Portal > Application Insights > Application Map

Muestra:
- Todos los componentes interconectados
- Latencia promedio entre servicios
- Tasa de errores por componente
- Dependencias externas

### Live Metrics Stream

**URL:** Azure Portal > Application Insights > Live Metrics

Monitoreo en tiempo real:
- Requests/segundo
- Latencia (p50, p95, p99)
- Errores activos
- Consumo de CPU/Memoria de pods

### Log Analytics

**URL:** Azure Portal > Log Analytics Workspace > Logs

Queries KQL útiles:

```kql
// Traces de pedidos en las últimas 24h
traces
| where timestamp > ago(24h)
| where customDimensions.namespace == "orders"
| project timestamp, message, severityLevel, customDimensions

// Latencia promedio por endpoint
requests
| where timestamp > ago(1h)
| summarize avg(duration), count() by name
| order by avg_duration desc

// Errores recientes
exceptions
| where timestamp > ago(1h)
| project timestamp, type, outerMessage, operation_Name
```

## 🧹 Limpieza

### Destruir Infraestructura

```bash
# ADVERTENCIA: Esto eliminará TODOS los recursos creados
terraform destroy

# Confirmar con 'yes'
# Tiempo estimado: 10-15 minutos
```

### Limpieza Selectiva

```bash
# Destruir solo un módulo específico
terraform destroy -target=module.apim

# Destruir solo el namespace de Kubernetes
terraform destroy -target=kubernetes_namespace.orders
```

## 💰 Estimación de Costos

**Costo mensual aproximado (tier dev, East US 2):**

| Servicio | SKU | Costo Mensual (USD) |
|----------|-----|---------------------|
| AKS (2 nodos D2s_v3) | 2x D2s_v3 | ~$140 |
| Service Bus | Standard | ~$10 |
| Redis Cache | Basic 1GB | ~$17 |
| Cosmos DB | 400 RU/s | ~$24 |
| Storage Account | Standard LRS | ~$5 |
| IoT Hub | B1 (1 unit) | ~$10 |
| Function Apps | Consumption | ~$5 |
| API Management | Developer | ~$50 |
| Application Insights | Standard | ~$10 |
| **TOTAL ESTIMADO** | | **~$271/mes** |

> **Nota:** Costos reales pueden variar según uso (egress, operaciones, etc.)

## 🔐 Seguridad

### Policy as Code

Este proyecto implementa **8 categorías de políticas** automatizadas mediante Terraform preconditions en el archivo `policies.tf`. Las validaciones se ejecutan durante `terraform plan` y bloquean despliegues no conformes.

```
┌─────────────────────────────────────────────────────────────┐
│                    POLICY AS CODE                           │
│                   Enforcement Layers                        │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  1️⃣ Naming        → Prefix, Environment validation         │
│  2️⃣ Security      → Private endpoints, public access       │
│  3️⃣ Cost Opt      → Node limits, SKU restrictions          │
│  4️⃣ Compliance    → Required tags (ISO-27001, SOC2)        │
│  5️⃣ Availability  → SLA requirements, HA config            │
│  6️⃣ Backup/DR     → Retention, geo-replication             │
│  7️⃣ Location      → GDPR-compliant regions                 │
│  8️⃣ Network       → CIDR validation, RFC1918               │
│                                                             │
│  Total: 24+ automated validation rules                     │
└─────────────────────────────────────────────────────────────┘
```

**Enforcement Model:**
- ✅ **Blocking policies**: Deployment fails if violated (terraform plan fails)
- ⚠️ **Warning recommendations**: Non-blocking suggestions in outputs
- 📊 **Compliance reporting**: Summary outputs for audit trails

#### 1️⃣ Naming Convention Policies

**Objetivo:** Garantizar nombres consistentes y predecibles

```hcl
✓ Prefix debe tener 2-8 caracteres en minúsculas (ej: 'pada', 'rtex')
✓ Environment solo permite: dev, test, staging, prod
```

**Ejemplo de validación:**
```bash
# ❌ FALLA
prefix = "PaDa123"  
# Error: prefix debe tener entre 2-8 caracteres en minúsculas

# ✓ PASA
prefix = "pada"
```

#### 2️⃣ Security Policies

**Objetivo:** Prevenir configuraciones inseguras en producción

```hcl
✓ Redis Cache en prod requiere SKU Premium (Private Link + geo-replicación)
✓ API Management en prod requiere SKU Premium (multi-región + VNet injection)
✓ Cosmos DB en prod debe tener acceso público deshabilitado
```

**Ejemplo de validación:**
```bash
# ❌ FALLA en prod
environment = "prod"
redis_sku = "Basic"
# Error: Redis Cache en producción requiere SKU Premium

# ✓ PASA en prod
environment = "prod"
redis_sku = "Premium"
```

#### 3️⃣ Cost Optimization Policies

**Objetivo:** Controlar costos en entornos no productivos

```hcl
✓ Dev/test limitado a máximo 3 nodos AKS
✓ Dev/test debe usar nodos D2s_v3 o menores
✓ Cosmos DB en dev/test limitado a 1000 RU/s máximo
```

**Ejemplo de validación:**
```bash
# ❌ FALLA en dev
environment = "dev"
aks_node_count = 5
# Error: Entornos dev/test están limitados a máximo 3 nodos AKS

# ✓ PASA en prod (sin límite)
environment = "prod"
aks_node_count = 10
```

#### 4️⃣ Compliance Policies

**Objetivo:** Cumplir con ISO-27001, SOC2, FinOps

```hcl
✓ Tag 'Owner' obligatorio (compliance ISO-27001)
✓ Tag 'CostCenter' obligatorio (chargeback FinOps)
✓ Tag 'DataClassification' obligatorio (Public, Internal, Confidential, Restricted)
```

**Ejemplo de validación:**
```bash
# ❌ FALLA
tags = {
  Project = "RutaExpress"
}
# Error: Tag 'Owner' es obligatorio

# ✓ PASA
tags = {
  Project            = "RutaExpress"
  Owner              = "Architecture-Team"
  CostCenter         = "CC-LOG-001"
  DataClassification = "Internal"
}
```

#### 5️⃣ Availability Policies

**Objetivo:** Garantizar SLAs en producción

```hcl
✓ AKS en prod requiere mínimo 3 nodos (SLA 99.95%)
✓ Redis en prod requiere capacity >= 2 (alta disponibilidad)
✓ Service Bus en prod requiere SKU Premium (zonas de disponibilidad)
```

#### 6️⃣ Backup & Disaster Recovery Policies

**Objetivo:** Proteger datos según ambiente

```hcl
✓ Producción requiere retención de logs >= 90 días (compliance SOC2)
✓ Dev/test limitado a 30 días de retención (optimización costos)
✓ Storage en prod requiere geo-replicación (GRS/GZRS/RA-GRS)
✓ Storage en dev/test debe usar LRS/ZRS (optimización costos)
```

#### 7️⃣ Location Policies

**Objetivo:** Compliance GDPR y residencia de datos

```hcl
✓ Solo regiones pre-aprobadas: eastus, eastus2, westus2, centralus, northeurope, westeurope
```

#### 8️⃣ Network Policies

**Objetivo:** Prevenir conflictos de red con on-premises

```hcl
✓ Rango 192.168.x.x está reservado (usar 10.x.x.x)
✓ VNet debe usar rangos privados RFC 1918
```

### Verificar Compliance

Ejecutar validación de políticas:

```bash
# Ver resumen de compliance
terraform plan | grep "policy_compliance_summary" -A 10

# Ver recomendaciones adicionales
terraform plan | grep "policy_recommendations" -A 5
```

**Ejemplo de output:**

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

policy_recommendations = {
  recommendation_1 = "✓"
  recommendation_2 = "⚠ Considerar Strong consistency para datos financieros"
  recommendation_3 = "⚠ Developer SKU no tiene SLA, solo para dev/test"
  recommendation_4 = "✓"
}
```

### Configurar por Ambiente

Usar `terraform.tfvars.example` como referencia:

```bash
# Copiar ejemplo
cp terraform.tfvars.example terraform.tfvars

# Editar según ambiente
nano terraform.tfvars

# Validar sin aplicar
terraform plan
```

**Configuraciones recomendadas:**

| Variable | Dev | Staging | Prod |
|----------|-----|---------|------|
| `environment` | `dev` | `staging` | `prod` |
| `aks_node_count` | 2 | 3 | 5+ |
| `aks_node_size` | D2s_v3 | D2s_v3 | D4s_v3+ |
| `servicebus_sku` | Standard | Standard | Premium |
| `redis_sku` | Basic | Standard | Premium |
| `apim_sku` | Developer | Standard | Premium |
| `cosmosdb_throughput` | 400 | 1000 | 4000+ |
| `storage_replication` | LRS | ZRS | GZRS |
| `log_retention_days` | 30 | 60 | 90+ |
| `cosmosdb_public_access` | `true` | `true` | `false` |

### Module-Level Policies

Además de las políticas globales, **3 módulos clave** tienen validaciones específicas:

#### Redis Module (`modules/redis/main.tf`)
```hcl
✓ TLS 1.2 mínimo requerido (PCI-DSS compliance)
✓ Puerto no-SSL deshabilitado (security hardening)
✓ Prod requiere Premium SKU + capacity >= 2 (alta disponibilidad)
```

#### AKS Module (`modules/aks/main.tf`)
```hcl
✓ Network Policy habilitado en prod (security requirement)
✓ Azure Monitor integration obligatoria (observability)
✓ System Assigned Identity obligatoria (security best practice)
```

#### Storage Module (`modules/storage/main.tf`)
```hcl
✓ TLS 1.2 mínimo requerido (PCI-DSS compliance)
✓ HTTPS obligatorio (security hardening)
✓ Blob versioning en prod (disaster recovery)
```

**Total de validaciones automatizadas:**
- 8 categorías de políticas globales
- 24+ reglas a nivel root
- 10+ reglas a nivel módulo
- **~35 validaciones totales** ejecutadas en cada `terraform plan`

### Secrets Management

**Estado Actual (Mock):**
- Connection strings en variables de Terraform
- Secrets como Kubernetes Secrets en base64

**Producción (Recomendado):**
- Azure Key Vault para todos los secrets
- Managed Identity para autenticación
- Referencia a Key Vault desde pods vía CSI driver

### Networking

**Estado Actual:**
- Private Endpoints para Redis, Cosmos DB, Service Bus
- VNet Integration para Functions
- NSGs con reglas básicas

**Producción (Recomendado):**
- Azure Firewall para egress control
- Azure DDoS Protection Standard
- Network Policies en AKS
- Azure Private Link para todos los PaaS

## 📚 Referencias

- [Documento de Decisiones Arquitectónicas](../docs/decision_arq_ia.md)
- [Manual de Terraform](../docs/manual_terraform.md)
- [Decisiones Técnicas IA](../docs/ia_decision.md)
- [Especificaciones OpenAPI](../openapi_specs/)
- [Código Python de Microservicios](../python_apps/)

## 🆘 Soporte

Para preguntas o issues:
1. Revisar la documentación en `docs/`
2. Verificar logs en Application Insights
3. Consultar el archivo `decision_arq_ia.md` para contexto arquitectónico

---

**Proyecto:** RutaExpress TO-BE Architecture Mock  
**Versión:** 1.0.0  
**Última actualización:** Noviembre 2026
