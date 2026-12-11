# Mock Arquitectura TO-BE - RutaExpress Fulfillment & Transporte

**Versión:** 1.0.0  
**Fecha:** 21 Noviembre 2026  
**Estado:** ✅ Completo

---

## 📋 Resumen Ejecutivo

Este proyecto contiene un **mock simplificado** de la arquitectura TO-BE para RutaExpress, implementado completamente en **Azure** usando **Terraform** como Infrastructure as Code (IaC). El objetivo es demostrar los patrones arquitectónicos clave para un sistema de fulfillment logístico de alta disponibilidad que procesa 68K-180K órdenes/día.

### Características Principales

✅ **Infraestructura Completa**
- 10 módulos de Terraform (25+ recursos Azure)
- Networking privado con Private Endpoints
- Observabilidad centralizada con Application Insights
- Configuración de OpenTelemetry en todos los servicios

✅ **Patrones Arquitectónicos**
- **CQRS**: Separación de escritura/lectura con Cosmos DB
- **Saga con Orquestación**: Manejo de pedidos parciales
- **Circuit Breaker**: Protección contra caídas del WMS
- **Backpressure con WRR**: Control de flujo con pesos 5-2-1
- **Event-Driven**: Service Bus + Event Grid
- **Deduplicación**: Redis con UUID v4 y TTL 24h

✅ **Reemplazos Multi-Cloud → Azure**
- AWS S3 + SQS → Blob Storage + Event Grid
- AWS IoT Core → Azure IoT Hub
- AWS Lambda → Azure Functions
- GCP BigQuery → Log Analytics Workspace

✅ **Documentación Exhaustiva**
- Manual de Terraform paso a paso (10K+ palabras)
- Decisiones arquitectónicas documentadas (13K+ palabras)
- Decisiones técnicas y opiniones IA (15K+ palabras)
- Ejemplos de código Python con OpenTelemetry
- Especificaciones OpenAPI 3.0

---

## 📁 Estructura del Proyecto

```
entregable03/
├── terraform_mock/              # Infraestructura como código
│   ├── main.tf                  # Orquestación principal
│   ├── variables.tf             # 45+ variables configurables
│   ├── providers.tf             # Azure + Kubernetes providers
│   ├── outputs.tf               # Outputs para debugging/testing
│   ├── README.md                # Documentación del directorio
│   └── modules/                 # Módulos por servicio
│       ├── observability/       # App Insights + Log Analytics
│       ├── networking/          # VNet, subnets, NSGs, PEs
│       ├── aks/                 # Azure Kubernetes Service
│       ├── servicebus/          # Colas y topics
│       ├── redis/               # Cache con PE
│       ├── cosmosdb/            # NoSQL para CQRS
│       ├── storage/             # Blob Storage + Event Grid
│       ├── functions/           # Azure Functions (3)
│       ├── apim/                # API Management
│       └── iothub/              # Telemetría de vehículos
│
├── python_apps/                 # Código Python de microservicios
│   ├── api-ingesta/             # Validación de pedidos
│   ├── deduplicador/            # Idempotencia con Redis
│   ├── clasificador-sla/        # Routing a colas
│   ├── wms-adapter/             # Pull controlado WRR
│   ├── saga-orchestrator/       # Orquestación Saga
│   ├── cqrs-projector/          # Proyección a Cosmos DB
│   ├── api-estado/              # Query API
│   └── requirements.txt         # Dependencies compartidas
│
├── openapi_specs/               # Especificaciones OpenAPI 3.0
│   ├── orders-api.yaml          # API de pedidos
│
│
└── README.md                    # Este archivo
```

---

## 🚀 Quick Start

### Pre-requisitos

```bash
# 1. Azure CLI 2.50+
az --version

# 2. Terraform 1.5+
terraform version

# 3. Docker 24.0+
docker --version

# 4. kubectl 1.28+ (opcional)
kubectl version --client
```

### Despliegue Completo (Con Microservicios)

```bash
# 1. Desplegar infraestructura (incluye ACR)
cd terraform_mock/
terraform init
terraform plan
terraform apply

# 2. Obtener ACR info
export ACR_NAME=$(terraform output -raw acr_name)

# 3. Construir todas las imágenes Docker
cd ../python_apps/
chmod +x build-all.sh push-all.sh
./build-all.sh $ACR_NAME

# 4. Pushear al ACR
az acr login --name $ACR_NAME
./push-all.sh $ACR_NAME

# 5. Conectar a AKS
cd ../terraform_mock/
az aks get-credentials --resource-group rg-prg-arq-multinube --name $(terraform output -raw aks_cluster_name)

# 6. Desplegar microservicios
cd ../k8s_manifests/
kubectl apply -f deployments-all.yaml

# 7. Verificar
kubectl get pods -n orders
```

**Tiempo total**: ~60 minutos  
**Costo mensual**: ~$300 USD (tier dev + ACR Basic)

**Ver [Manual de Despliegue de Microservicios](docs/manual_despliegue_microservicios.md) para detalles completos.**

---

## 🏗️ Arquitectura Desplegada

### Topología de Red

```
VNet: 10.0.0.0/16
├── 10.0.1.0/24    → AKS Nodes
├── 10.0.2.0/23    → AKS Pods (Azure CNI)
├── 10.0.4.0/24    → Private Endpoints
├── 10.0.5.0/24    → API Management
└── 10.0.6.0/24    → Functions (VNet Integration)
```

### Componentes Principales

| Componente | SKU/Tier | Propósito | Costo Est. |
|------------|----------|-----------|-----------|
| **ACR** | Basic | Registro de imágenes Docker | $5/mes |
| **AKS** | 2x D2s_v3 | Hosting de 8 microservicios | $140/mes |
| **APIM** | Developer | API Gateway con políticas | $50/mes |
| **Redis** | Basic 1GB | Deduplicación + circuit breaker | $17/mes |
| **Cosmos DB** | Serverless | Vista CQRS materializada | $24/mes |
| **Service Bus** | Standard | 3 colas + 2 topics | $10/mes |
| **IoT Hub** | B1 | Telemetría 2,700+ vehículos | $10/mes |
| **Functions** | Consumption | 3 workers event-driven | $5/mes |
| **Storage** | Standard LRS | Archivos masivos + Event Grid | $5/mes |
| **App Insights** | Standard | Observabilidad centralizada | $10/mes |
| **TOTAL** | | | **~$276/mes** |

### Flujo de Datos

```
1. Cliente → APIM (subscription key)
2. APIM → AKS pod api-ingesta (private LB)
3. api-ingesta → Redis (deduplicación via PE)
4. api-ingesta → Service Bus Queue (prioridad via PE)
5. wms-adapter → Pull WRR 5-2-1 desde colas
6. wms-adapter → WMS On-Premises (mock)
7. WMS → Event Grid (PickingCompletado)
8. saga-orchestrator → TMS (libera ola completa)
9. cqrs-projector → Cosmos DB (proyección eventos via PE)
10. api-estado → Query Cosmos DB (tracking)
11. IoT Hub → Service Bus (telemetría GPS)
```

---

## 📊 Observabilidad

### Application Map

**Acceso:**
```
Azure Portal → Application Insights (pada-appins-dev) → Application Map
```

**Muestra:**
- Topología completa de servicios
- Latencia promedio entre saltos
- Tasa de errores por componente
- Volumen de tráfico en tiempo real

### Live Metrics Stream

**Acceso:**
```
Azure Portal → Application Insights → Live Metrics
```

**Monitoreo en tiempo real:**
- Requests/segundo
- Latencia (p50, p95, p99)
- Exceptions activas
- CPU/Memory de pods

### Log Analytics (KQL)

**Queries útiles:**

```kql
-- Latencia promedio por endpoint
requests
| where timestamp > ago(1h)
| summarize avg(duration), count() by operation_Name
| order by avg_duration desc

-- Errores recientes
exceptions
| where timestamp > ago(1h)
| project timestamp, type, outerMessage
| order by timestamp desc

-- Dependencies (Redis, Cosmos, Service Bus)
dependencies
| where timestamp > ago(1h)
| summarize avg(duration), count() by target
| order by avg_duration desc
```

---

## 🔐 Seguridad y Networking

### Comunicación Privada

**Todos los servicios PaaS usan Private Endpoints:**
- ✅ Redis Cache → 10.0.4.10
- ✅ Cosmos DB → 10.0.4.11
- ✅ Service Bus → 10.0.4.20
- ✅ Blob Storage → 10.0.4.30

**Private DNS Zones configuradas:**
- `privatelink.redis.cache.windows.net`
- `privatelink.documents.azure.com`
- `privatelink.servicebus.windows.net`
- `privatelink.blob.core.windows.net`

**Ningún tráfico sale a Internet público.**

### NSG Rules

**AKS Nodes:**
- Allow Azure Load Balancer (cualquier puerto)
- Allow APIM subnet (puerto 443)

**Private Endpoints:**
- Allow AKS subnets (cualquier puerto)
- Allow Functions subnet (cualquier puerto)

**APIM:**
- Allow Internet HTTPS (puerto 443)
- Allow Azure Management (puerto 3443)

---

## 🛠️ Uso del Mock

### Verificar Despliegue

```bash
# 1. Ver outputs de Terraform
terraform output

# 2. Conectar a AKS
az aks get-credentials --resource-group rg-prg-arq-multinube --name pada-aks-dev

# 3. Verificar namespace
kubectl get namespace orders

# 4. Ver ConfigMap/Secrets
kubectl get configmap app-config -n orders -o yaml
kubectl get secret app-secrets -n orders -o yaml

# 5. Abrir Application Map
terraform output -raw quick_access | jq -r '.application_map'
```

### Limitaciones del Mock

❌ **No incluido (simplificado):**
- Código Python completo (solo placeholders con logging)
- Imágenes Docker construidas
- Pods corriendo en AKS (manifests listos, sin imágenes)
- Entra ID configurado (OAuth2.0)
- mTLS para B2B
- Autoscaling activado

✅ **Sí incluido (funcional):**
- Infraestructura completa en Terraform
- Networking privado (Private Endpoints + DNS)
- Observabilidad (App Insights + Log Analytics)
- Configuración de OpenTelemetry
- APIs definidas en APIM
- Event Grid + Service Bus configurados
- Documentación exhaustiva

**Propósito:** Demostración de patrones arquitectónicos, no sistema productivo.

---