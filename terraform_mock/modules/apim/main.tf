# ============================================
# API Management Module
# ============================================

# APIM Instance
resource "azurerm_api_management" "main" {
  name                = "${var.prefix}-apim-${var.resource_suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  publisher_name      = var.publisher_name
  publisher_email     = var.publisher_email
  sku_name            = "${var.sku}_1"

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags
}

# Logger para Application Insights
resource "azurerm_api_management_logger" "appinsights" {
  name                = "appinsights-logger"
  api_management_name = azurerm_api_management.main.name
  resource_group_name = var.resource_group_name

  application_insights {
    instrumentation_key = var.appinsights_instrumentation_key
  }
}

# API: Orders API
resource "azurerm_api_management_api" "orders" {
  name                = "orders-api"
  resource_group_name = var.resource_group_name
  api_management_name = azurerm_api_management.main.name
  revision            = "1"
  display_name        = "Orders API"
  path                = "api/v1/orders"
  protocols           = ["https"]
  service_url         = "http://${var.aks_ingress_ip}"

  subscription_required = true
}

# Operation: Create Order
resource "azurerm_api_management_api_operation" "create_order" {
  operation_id        = "create-order"
  api_name            = azurerm_api_management_api.orders.name
  api_management_name = azurerm_api_management.main.name
  resource_group_name = var.resource_group_name
  display_name        = "Create Order"
  method              = "POST"
  url_template        = "/"
  description         = "Creates a new order"

  response {
    status_code = 201
    description = "Order created successfully"
  }

  response {
    status_code = 409
    description = "Duplicate order (idempotency)"
  }

  response {
    status_code = 503
    description = "Service unavailable (circuit breaker open)"
  }
}

# Operation: Get Order Status
resource "azurerm_api_management_api_operation" "get_order" {
  operation_id        = "get-order"
  api_name            = azurerm_api_management_api.orders.name
  api_management_name = azurerm_api_management.main.name
  resource_group_name = var.resource_group_name
  display_name        = "Get Order Status"
  method              = "GET"
  url_template        = "/{orderId}"
  description         = "Retrieves order status and timeline"

  template_parameter {
    name     = "orderId"
    required = true
    type     = "string"
  }

  response {
    status_code = 200
    description = "Order found"
  }

  response {
    status_code = 404
    description = "Order not found"
  }
}

# Policy: Rate Limiting y Circuit Breaker
resource "azurerm_api_management_api_policy" "orders_policy" {
  api_name            = azurerm_api_management_api.orders.name
  api_management_name = azurerm_api_management.main.name
  resource_group_name = var.resource_group_name

  xml_content = <<XML
<policies>
  <inbound>
    <base />
    <!-- Rate limiting: 100 requests por minuto -->
    <rate-limit calls="100" renewal-period="60" />
    
    <!-- Circuit Breaker check con Redis (comentado en mock)
    <cache-lookup-value key="wms_health" variable-name="wms_health" />
    <choose>
      <when condition="@(context.Variables.GetValueOrDefault<string>("wms_health") == "OPEN")">
        <return-response>
          <set-status code="503" reason="Service Unavailable" />
          <set-body>Circuit breaker is OPEN. Service temporarily unavailable.</set-body>
        </return-response>
      </when>
    </choose>
    -->
    
    <!-- Forward a backend -->
    <set-backend-service base-url="http://${var.aks_ingress_ip}" />
  </inbound>
  <backend>
    <base />
  </backend>
  <outbound>
    <base />
  </outbound>
  <on-error>
    <base />
  </on-error>
</policies>
XML
}

# Named Value para Redis connection
resource "azurerm_api_management_named_value" "redis" {
  name                = "redis-connection"
  resource_group_name = var.resource_group_name
  api_management_name = azurerm_api_management.main.name
  display_name        = "redis-connection"
  value               = var.redis_connection_string
  secret              = true
}
