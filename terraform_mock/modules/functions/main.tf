# ============================================
# Function Apps Module - Serverless Workers
# ============================================

# App Service Plan (Consumption)
resource "azurerm_service_plan" "functions" {
  name                = "${var.prefix}-asp-func-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location
  os_type             = "Linux"
  sku_name            = "Y1" # Consumption Plan
  
  tags = var.tags
}

# Function App: S3 Worker (procesa archivos del blob storage)
resource "azurerm_linux_function_app" "s3_worker" {
  name                = "${var.prefix}-func-s3worker-${var.resource_suffix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = azurerm_service_plan.functions.id

  storage_account_name       = var.storage_account_name
  storage_account_access_key = var.storage_account_access_key

  site_config {
    application_stack {
      python_version = "3.11"
    }
    
    application_insights_key               = var.appinsights_instrumentation_key
    application_insights_connection_string = var.appinsights_connection_string
  }

  app_settings = {
    "FUNCTIONS_WORKER_RUNTIME"              = "python"
    "SERVICEBUS_CONNECTION_STRING"          = var.servicebus_connection_string
    "STORAGE_CONNECTION_STRING"             = var.storage_connection_string
    "APPLICATIONINSIGHTS_CONNECTION_STRING" = var.appinsights_connection_string
    "PYTHON_ENABLE_WORKER_EXTENSIONS"       = "1"
  }

  tags = var.tags
}

# Function App: CQRS Projector
resource "azurerm_linux_function_app" "cqrs_projector" {
  name                = "${var.prefix}-func-cqrs-${var.resource_suffix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = azurerm_service_plan.functions.id

  storage_account_name       = var.storage_account_name
  storage_account_access_key = var.storage_account_access_key

  site_config {
    application_stack {
      python_version = "3.11"
    }
    
    application_insights_key               = var.appinsights_instrumentation_key
    application_insights_connection_string = var.appinsights_connection_string
  }

  app_settings = {
    "FUNCTIONS_WORKER_RUNTIME"              = "python"
    "SERVICEBUS_CONNECTION_STRING"          = var.servicebus_connection_string
    "COSMOSDB_ENDPOINT"                     = var.cosmosdb_endpoint
    "COSMOSDB_KEY"                          = var.cosmosdb_key
    "COSMOSDB_DATABASE_NAME"                = var.cosmosdb_database_name
    "COSMOSDB_CONTAINER_NAME"               = var.cosmosdb_container_name
    "APPLICATIONINSIGHTS_CONNECTION_STRING" = var.appinsights_connection_string
  }

  tags = var.tags
}

# Function App: API Estado (Query API)
resource "azurerm_linux_function_app" "api_estado" {
  name                = "${var.prefix}-func-estado-${var.resource_suffix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = azurerm_service_plan.functions.id

  storage_account_name       = var.storage_account_name
  storage_account_access_key = var.storage_account_access_key

  site_config {
    application_stack {
      python_version = "3.11"
    }
    
    application_insights_key               = var.appinsights_instrumentation_key
    application_insights_connection_string = var.appinsights_connection_string
  }

  app_settings = {
    "FUNCTIONS_WORKER_RUNTIME"              = "python"
    "COSMOSDB_ENDPOINT"                     = var.cosmosdb_endpoint
    "COSMOSDB_KEY"                          = var.cosmosdb_key
    "COSMOSDB_DATABASE_NAME"                = var.cosmosdb_database_name
    "COSMOSDB_CONTAINER_NAME"               = var.cosmosdb_container_name
    "APPLICATIONINSIGHTS_CONNECTION_STRING" = var.appinsights_connection_string
  }

  tags = var.tags
}
