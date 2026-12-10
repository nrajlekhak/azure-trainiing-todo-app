variable "subscription_id" {
  description = "Azure subscription ID. Leave null to use ARM_SUBSCRIPTION_ID."
  type        = string
  default     = null
}

variable "project" {
  description = "Short name used as a prefix in resource names (lowercase letters and digits)."
  type        = string
  default     = "todo"

  validation {
    condition     = can(regex("^[a-z0-9]{2,10}$", var.project))
    error_message = "project must be 2-10 lowercase letters or digits."
  }
}

variable "location" {
  description = "Region for the resource group, App Service and PostgreSQL."
  type        = string
  default     = "eastasia"
}

variable "static_web_app_location" {
  description = "Region for the Static Web App. Only some regions are allowed: westus2, centralus, eastus2, westeurope, eastasia."
  type        = string
  default     = "eastasia"
}

variable "app_service_sku" {
  description = "App Service plan SKU. F1 avoids the dedicated B1 quota requirement."
  type        = string
  default     = "F1"
}

variable "postgres_sku" {
  description = "PostgreSQL Flexible Server SKU (B_Standard_B2s is the default Burstable SKU)."
  type        = string
  default     = "B_Standard_B2s"
}

variable "postgres_version" {
  description = "PostgreSQL major version."
  type        = string
  default     = "16"
}

variable "postgres_admin_username" {
  description = "Administrator login for PostgreSQL."
  type        = string
  default     = "todoadmin"
}

variable "client_ip_address" {
  description = "Optional: your public IP, so you can connect to PostgreSQL with psql. Find it with `curl -s ifconfig.me`."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default = {
    purpose = "azure-training"
  }
}
