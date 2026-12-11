# Random suffix: Web App and PostgreSQL names must be globally unique.
resource "random_string" "suffix" {
  length  = 5
  special = false
  upper   = false
}

locals {
  name = "${var.project}-${random_string.suffix.result}"
}

resource "azurerm_resource_group" "main" {
  name     = "rg-${local.name}"
  location = var.location
  tags     = var.tags
}

# ---------------------------------------------------------------------------
# Database: Azure Database for PostgreSQL - Flexible Server
# ---------------------------------------------------------------------------

resource "random_password" "postgres" {
  length           = 24
  special          = true
  override_special = "-_"
  min_lower        = 2
  min_upper        = 2
  min_numeric      = 2
}

resource "azurerm_postgresql_flexible_server" "main" {
  name                = "psql-${local.name}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location

  version    = var.postgres_version
  sku_name   = var.postgres_sku
  storage_mb = 32768

  administrator_login    = var.postgres_admin_username
  administrator_password = random_password.postgres.result

  # Public endpoint, locked down by the firewall rules below.
  public_network_access_enabled = true
  backup_retention_days         = 7

  tags = var.tags

  lifecycle {
    # Azure picks an availability zone if none is set; don't fight it.
    ignore_changes = [zone]
  }
}

resource "azurerm_postgresql_flexible_server_database" "todos" {
  name      = "todos"
  server_id = azurerm_postgresql_flexible_server.main.id
  charset   = "UTF8"
  collation = "en_US.utf8"
}

# The special 0.0.0.0 - 0.0.0.0 rule means "allow access from Azure services"
# (including our App Service). Note: that is any Azure service, in any
# subscription. Use VNet integration and private access for production.
resource "azurerm_postgresql_flexible_server_firewall_rule" "azure_services" {
  name             = "AllowAzureServices"
  server_id        = azurerm_postgresql_flexible_server.main.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

resource "azurerm_postgresql_flexible_server_firewall_rule" "client" {
  count            = var.client_ip_address == null ? 0 : 1
  name             = "AllowClientIP"
  server_id        = azurerm_postgresql_flexible_server.main.id
  start_ip_address = var.client_ip_address
  end_ip_address   = var.client_ip_address
}

# ---------------------------------------------------------------------------
# Backend: App Service (Linux) running Node.js
# ---------------------------------------------------------------------------

resource "azurerm_service_plan" "main" {
  name                = "asp-${local.name}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  os_type             = "Linux"
  sku_name            = var.app_service_sku
  tags                = var.tags
}

resource "azurerm_linux_web_app" "api" {
  name                = "app-${local.name}-api"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  service_plan_id     = azurerm_service_plan.main.id
  https_only          = true
  tags                = var.tags

  site_config {
    always_on                         = var.app_service_sku != "F1"
    app_command_line                  = "npm start"
    health_check_path                 = var.app_service_sku != "F1" ? "/health" : null
    health_check_eviction_time_in_min = var.app_service_sku != "F1" ? 5 : null
    ftps_state                        = "Disabled"
    minimum_tls_version               = "1.2"

    application_stack {
      node_version = "22-lts"
    }
  }

  # Exposed to the Node.js process as environment variables.
  app_settings = {
    PGHOST      = azurerm_postgresql_flexible_server.main.fqdn
    PGPORT      = "5432"
    PGDATABASE  = azurerm_postgresql_flexible_server_database.todos.name
    PGUSER      = var.postgres_admin_username
    PGPASSWORD  = random_password.postgres.result
    DB_SSL      = "require"
    CORS_ORIGIN = "https://${azurerm_static_web_app.web.default_host_name}"

    # We upload a zip that already contains node_modules (see scripts/deploy-api.sh).
    SCM_DO_BUILD_DURING_DEPLOYMENT = "false"
  }

  logs {
    http_logs {
      file_system {
        retention_in_days = 3
        retention_in_mb   = 35
      }
    }
    application_logs {
      file_system_level = "Information"
    }
  }
}

# ---------------------------------------------------------------------------
# Frontend: Static Web App (Free tier)
# ---------------------------------------------------------------------------

resource "azurerm_static_web_app" "web" {
  name                = "stapp-${local.name}"
  resource_group_name = azurerm_resource_group.main.name
  location            = var.static_web_app_location
  sku_tier            = "Free"
  sku_size            = "Free"
  tags                = var.tags
}
