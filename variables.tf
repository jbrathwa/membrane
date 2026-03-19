variable "subscription_id" {
  description = "Azure subscription ID"
  type        = string
}

variable "resource_group" {
  description = "Name of the pre-existing Azure resource group to deploy membrane into"
  type        = string
}

variable "name" {
  description = "Application name used as first segment of resource name prefix (e.g. 'membrane')"
  type        = string
  default     = "membrane"
}

variable "environment" {
  description = "Environment name (e.g., dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "germanywestcentral"
}

variable "resource_prefix" {
  description = "Global fallback prefix applied to all resource names when no per-resource override is set"
  type        = string
  default     = "rolai"
}

variable "resource_prefixes" {
  description = "Per-resource-type prefix overrides. Supported keys: key_vault, storage_account, container_app, container_app_env, log_analytics_workspace, redis. When a key is set it takes precedence over resource_prefix for that resource type."
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Tags applied to all resources"
  type        = map(string)
  default     = {}
}

variable "container_apps_internal_load_balancer" {
  description = "Enable internal load balancer for the Container Apps Environment. Set to true for private/VNet-only deployments."
  type        = bool
  default     = true
}

variable "existing_subnets" {
  description = "Subnet resource IDs supplied by the eCW networking team"
  type = object({
    container_apps_subnet_id = string
    private_subnet_id        = string
  })
}


variable "private_dns_zone_ids" {
  description = "Map of externally managed Private DNS Zone resource IDs. Supported keys: redis, container_apps, key_vault, blob_storage, table_storage. When a key is provided the private endpoint registers in that zone; when absent DNS must be configured manually."
  type        = map(string)
  default     = {}
}

variable "auth0_domain" {
  description = "Auth0 domain"
  type        = string
}

variable "auth0_client_id" {
  description = "Auth0 client ID"
  type        = string
}

variable "auth0_client_secret" {
  description = "Auth0 client secret"
  type        = string
  sensitive   = true
}

variable "mongo_uri" {
  description = "MongoDB URI"
  type        = string
  sensitive   = true
}

variable "harbor_username" {
  description = "Harbor username"
  type        = string
}

variable "harbor_password" {
  description = "Harbor password"
  type        = string
  sensitive   = true
}

variable "image_tag" {
  description = "Docker image tag for all container apps"
  type        = string
  default     = "latest"
}

variable "harbor_host" {
  description = "Harbor registry host"
  type        = string
  default     = "harbor.integration.app"
}

variable "domain_name" {
  description = "Base domain name for custom domains"
  type        = string
  default     = "azure.int-membrane.com"
}

# Container App - API
variable "api_cpu" {
  description = "CPU allocation for API container"
  type        = number
  default     = 1
}

variable "api_memory" {
  description = "Memory allocation for API container"
  type        = string
  default     = "2Gi"
}

variable "api_min_replicas" {
  description = "Minimum number of replicas for API"
  type        = number
  default     = 1
}

variable "api_max_replicas" {
  description = "Maximum number of replicas for API"
  type        = number
  default     = 1
}

# Container App - UI
variable "ui_cpu" {
  description = "CPU allocation for UI container"
  type        = number
  default     = 0.25
}

variable "ui_memory" {
  description = "Memory allocation for UI container"
  type        = string
  default     = "0.5Gi"
}

variable "ui_min_replicas" {
  description = "Minimum number of replicas for UI"
  type        = number
  default     = 1
}

variable "ui_max_replicas" {
  description = "Maximum number of replicas for UI"
  type        = number
  default     = 10
}

# Container App - Console
variable "console_cpu" {
  description = "CPU allocation for Console container"
  type        = number
  default     = 0.25
}

variable "console_memory" {
  description = "Memory allocation for Console container"
  type        = string
  default     = "0.5Gi"
}

variable "console_min_replicas" {
  description = "Minimum number of replicas for Console"
  type        = number
  default     = 1
}

variable "console_max_replicas" {
  description = "Maximum number of replicas for Console"
  type        = number
  default     = 10
}

# Container App - Custom Code Runner
variable "runner_cpu" {
  description = "CPU allocation for Custom Code Runner container"
  type        = number
  default     = 0.25
}

variable "runner_memory" {
  description = "Memory allocation for Custom Code Runner container"
  type        = string
  default     = "0.5Gi"
}

variable "runner_min_replicas" {
  description = "Minimum number of replicas for Custom Code Runner"
  type        = number
  default     = 1
}

variable "runner_max_replicas" {
  description = "Maximum number of replicas for Custom Code Runner"
  type        = number
  default     = 10
}

# Container App - Instant Tasks Worker
variable "instant_tasks_worker_cpu" {
  description = "CPU allocation for Instant Tasks Worker container"
  type        = number
  default     = 0.5
}

variable "instant_tasks_worker_memory" {
  description = "Memory allocation for Instant Tasks Worker container"
  type        = string
  default     = "1Gi"
}

variable "instant_tasks_worker_min_replicas" {
  description = "Minimum number of replicas for Instant Tasks Worker"
  type        = number
  default     = 2
}

variable "instant_tasks_worker_max_replicas" {
  description = "Maximum number of replicas for Instant Tasks Worker"
  type        = number
  default     = 10
}

# Container App - Queued Tasks Worker
variable "queued_tasks_worker_cpu" {
  description = "CPU allocation for Queued Tasks Worker container"
  type        = number
  default     = 0.5
}

variable "queued_tasks_worker_memory" {
  description = "Memory allocation for Queued Tasks Worker container"
  type        = string
  default     = "1Gi"
}

variable "queued_tasks_worker_min_replicas" {
  description = "Minimum number of replicas for Queued Tasks Worker"
  type        = number
  default     = 2
}

variable "queued_tasks_worker_max_replicas" {
  description = "Maximum number of replicas for Queued Tasks Worker"
  type        = number
  default     = 10
}

# Container App - Orchestrator
variable "orchestrator_cpu" {
  description = "CPU allocation for Orchestrator container"
  type        = number
  default     = 0.5
}

variable "orchestrator_memory" {
  description = "Memory allocation for Orchestrator container"
  type        = string
  default     = "1Gi"
}

variable "orchestrator_min_replicas" {
  description = "Minimum number of replicas for Orchestrator"
  type        = number
  default     = 2
}

variable "orchestrator_max_replicas" {
  description = "Maximum number of replicas for Orchestrator"
  type        = number
  default     = 2
}
