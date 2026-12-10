output "resource_group_name" {
  value = azurerm_resource_group.main.name
}

output "portal_url" {
  description = "The resource group in the Azure portal."
  value       = "https://portal.azure.com/#@/resource${azurerm_resource_group.main.id}/overview"
}

output "web_url" {
  description = "The React app (Static Web App)."
  value       = "https://${azurerm_static_web_app.web.default_host_name}"
}

output "static_web_app_name" {
  value = azurerm_static_web_app.web.name
}

output "static_web_app_deployment_token" {
  description = "Used by scripts/deploy-web.sh to upload the built site."
  value       = azurerm_static_web_app.web.api_key
  sensitive   = true
}

output "api_url" {
  description = "The Node.js API (App Service)."
  value       = "https://${azurerm_linux_web_app.api.default_hostname}"
}

output "api_app_name" {
  value = azurerm_linux_web_app.api.name
}

output "postgres_fqdn" {
  value = azurerm_postgresql_flexible_server.main.fqdn
}

output "postgres_admin_username" {
  value = var.postgres_admin_username
}

output "postgres_admin_password" {
  value     = random_password.postgres.result
  sensitive = true
}

output "postgres_connection_string" {
  description = "libpq connection string, e.g. psql \"$(terraform output -raw postgres_connection_string)\" (requires client_ip_address)."
  value       = "host=${azurerm_postgresql_flexible_server.main.fqdn} port=5432 dbname=todos user=${var.postgres_admin_username} sslmode=require"
}
