# Container Apps Environment
resource "azurerm_container_app_environment" "main" {
  name                           = local.container_app_env_name
  location                       = var.location
  resource_group_name            = var.resource_group
  log_analytics_workspace_id     = azurerm_log_analytics_workspace.main.id
  infrastructure_subnet_id       = local.container_apps_subnet_id
  internal_load_balancer_enabled = var.container_apps_internal_load_balancer
  public_network_access          = "Disabled"
  tags                           = var.tags

  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }

  lifecycle {
    ignore_changes = [
      workload_profile,
      infrastructure_resource_group_name
    ]
  }
}

resource "azurerm_private_endpoint" "container_app_environment" {
  name                = "PE-${local.container_app_env_name}"
  location            = var.location
  resource_group_name = var.resource_group
  subnet_id           = local.private_subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "PSC-${local.container_app_env_name}"
    private_connection_resource_id = azurerm_container_app_environment.main.id
    is_manual_connection           = false
    subresource_names              = ["managedEnvironments"]
  }

  dynamic "private_dns_zone_group" {
    for_each = lookup(var.private_dns_zone_ids, "container_apps", null) != null ? [1] : []
    content {
      name                 = "dns-zone-group"
      private_dns_zone_ids = [var.private_dns_zone_ids["container_apps"]]
    }
  }

  depends_on = [azurerm_container_app_environment.main]
}

# Container Registry credentials are provided via variables

# API Container App
resource "azurerm_container_app" "api" {
  name                         = local.ca_api_name
  container_app_environment_id = azurerm_container_app_environment.main.id
  resource_group_name          = var.resource_group
  revision_mode                = "Single"

  identity {
    type = "SystemAssigned"
  }

  registry {
    server               = var.harbor_host
    username             = var.harbor_username
    password_secret_name = "harbor-password"
  }

  secret {
    name  = "harbor-password"
    value = var.harbor_password
  }

  secret {
    name  = "jwt-secret"
    value = random_password.secret.result
  }

  secret {
    name  = "encryption-secret"
    value = random_password.encryption_secret.result
  }

  secret {
    name  = "mongo-uri"
    value = var.mongo_uri
  }

  template {
    container {
      name   = "api"
      image  = "${var.harbor_host}/core/api:${var.image_tag}"
      cpu    = var.api_cpu
      memory = var.api_memory

      env {
        name  = "NODE_ENV"
        value = "production"
      }
      env {
        name  = "IS_API"
        value = "1"
      }
      env {
        name  = "BASE_URI"
        value = "https://${local.api_hostname}"
      }
      env {
        name  = "CUSTOM_CODE_RUNNER_URI"
        value = "https://${azurerm_container_app.custom_code_runner.latest_revision_fqdn}"
      }
      env {
        name  = "AUTH0_DOMAIN"
        value = var.auth0_domain
      }
      env {
        name  = "AUTH0_CLIENT_ID"
        value = var.auth0_client_id
      }
      env {
        name  = "AUTH0_CLIENT_SECRET"
        value = var.auth0_client_secret
      }
      env {
        name  = "TMP_S3_BUCKET"
        value = azurerm_storage_container.tmp.name
      }
      env {
        name  = "CONNECTORS_S3_BUCKET"
        value = azurerm_storage_container.connectors.name
      }
      env {
        name  = "STATIC_S3_BUCKET"
        value = "$web"
      }
      env {
        name  = "BASE_STATIC_URI"
        value = "https://${local.static_hostname}"
      }
      env {
        name  = "REDIS_URI"
        # Legacy Redis: "rediss://:${azurerm_redis_cache.main.primary_access_key}@${azurerm_redis_cache.main.hostname}:6380"
        value = "rediss://:${azurerm_managed_redis.managed_redis.default_database[0].primary_access_key}@${azurerm_managed_redis.managed_redis.hostname}:10000"
      }
      env {
        name  = "PORT"
        value = "5000"
      }
      env {
        name  = "HOST"
        value = "0.0.0.0"
      }
      env {
        name  = "AZURE_STORAGE_ACCOUNT_NAME"
        value = azurerm_storage_account.main.name
      }
      env {
        name  = "AZURE_STORAGE_CONNECTION_STRING"
        value = azurerm_storage_account.main.primary_connection_string
      }
      env {
        name        = "SECRET"
        secret_name = "jwt-secret"
      }
      env {
        name        = "ENCRYPTION_SECRET"
        secret_name = "encryption-secret"
      }
      env {
        name        = "MONGO_URI"
        secret_name = "mongo-uri"
      }
      env {
        name  = "STORAGE_PROVIDER"
        value = "abs"
      }
    }

    min_replicas = var.api_min_replicas
    max_replicas = var.api_max_replicas
  }

  ingress {
    external_enabled = true
    target_port      = 5000
    transport        = "http"

    traffic_weight {
      percentage      = 100
      latest_revision = true
    }
  }

  tags = var.tags
}

# UI Container App
resource "azurerm_container_app" "ui" {
  name                         = local.ca_ui_name
  container_app_environment_id = azurerm_container_app_environment.main.id
  resource_group_name          = var.resource_group
  revision_mode                = "Single"

  registry {
    server               = var.harbor_host
    username             = var.harbor_username
    password_secret_name = "harbor-password"
  }

  secret {
    name  = "harbor-password"
    value = var.harbor_password
  }

  template {
    container {
      name   = "ui"
      image  = "${var.harbor_host}/core/ui:${var.image_tag}"
      cpu    = var.ui_cpu
      memory = var.ui_memory

      env {
        name  = "NEXT_PUBLIC_ENGINE_URI"
        value = "https://${local.api_hostname}"
      }
      env {
        name  = "PORT"
        value = "5000"
      }
    }

    min_replicas = var.ui_min_replicas
    max_replicas = var.ui_max_replicas
  }

  ingress {
    external_enabled = true
    target_port      = 5000
    transport        = "http"

    traffic_weight {
      percentage      = 100
      latest_revision = true
    }
  }

  tags = var.tags
}

# Console Container App
resource "azurerm_container_app" "console" {
  name                         = local.ca_console_name
  container_app_environment_id = azurerm_container_app_environment.main.id
  resource_group_name          = var.resource_group
  revision_mode                = "Single"

  registry {
    server               = var.harbor_host
    username             = var.harbor_username
    password_secret_name = "harbor-password"
  }

  secret {
    name  = "harbor-password"
    value = var.harbor_password
  }

  template {
    container {
      name   = "console"
      image  = "${var.harbor_host}/core/console:${var.image_tag}"
      cpu    = var.console_cpu
      memory = var.console_memory

      env {
        name  = "NODE_VERSION"
        value = "20.18.1"
      }
      env {
        name  = "NEXT_PUBLIC_BASE_URI"
        value = "https://${local.console_hostname}"
      }
      env {
        name  = "NEXT_PUBLIC_AUTH0_DOMAIN"
        value = var.auth0_domain
      }
      env {
        name  = "NEXT_PUBLIC_ENGINE_API_URI"
        value = "https://${local.api_hostname}"
      }
      env {
        name  = "NEXT_PUBLIC_ENGINE_UI_URI"
        value = "https://${local.ui_hostname}"
      }
      env {
        name  = "NEXT_PUBLIC_AUTH0_CLIENT_ID"
        value = var.auth0_client_id
      }
      env {
        name  = "PORT"
        value = "5000"
      }
    }

    min_replicas = var.console_min_replicas
    max_replicas = var.console_max_replicas
  }

  ingress {
    external_enabled = true
    target_port      = 5000
    transport        = "http"

    traffic_weight {
      percentage      = 100
      latest_revision = true
    }
  }

  tags = var.tags
}

# Custom Code Runner Container App
resource "azurerm_container_app" "custom_code_runner" {
  name                         = local.ca_runner_name
  container_app_environment_id = azurerm_container_app_environment.main.id
  resource_group_name          = var.resource_group
  revision_mode                = "Single"

  registry {
    server               = var.harbor_host
    username             = var.harbor_username
    password_secret_name = "harbor-password"
  }

  secret {
    name  = "harbor-password"
    value = var.harbor_password
  }

  template {
    container {
      name   = "custom-code-runner"
      image  = "${var.harbor_host}/core/custom-code-runner:${var.image_tag}"
      cpu    = var.runner_cpu
      memory = var.runner_memory

      env {
        name  = "PORT"
        value = "5000"
      }
    }

    min_replicas = var.runner_min_replicas
    max_replicas = var.runner_max_replicas
  }

  ingress {
    external_enabled = false
    target_port      = 5000
    transport        = "http"

    traffic_weight {
      percentage      = 100
      latest_revision = true
    }
  }

  tags = var.tags
}

# Instant Tasks Worker Container App
resource "azurerm_container_app" "instant_tasks_worker" {
  name                         = local.ca_instant_worker_name
  container_app_environment_id = azurerm_container_app_environment.main.id
  resource_group_name          = var.resource_group
  revision_mode                = "Single"

  registry {
    server               = var.harbor_host
    username             = var.harbor_username
    password_secret_name = "harbor-password"
  }

  secret {
    name  = "harbor-password"
    value = var.harbor_password
  }

  secret {
    name  = "jwt-secret"
    value = random_password.secret.result
  }

  secret {
    name  = "encryption-secret"
    value = random_password.encryption_secret.result
  }

  secret {
    name  = "mongo-uri"
    value = var.mongo_uri
  }

  template {
    container {
      name   = "instant-tasks-worker"
      image  = "${var.harbor_host}/core/api:${var.image_tag}"
      cpu    = var.instant_tasks_worker_cpu
      memory = var.instant_tasks_worker_memory

      env {
        name  = "NODE_ENV"
        value = "production"
      }
      env {
        name  = "IS_INSTANT_TASKS_WORKER"
        value = "1"
      }
      env {
        name  = "BASE_URI"
        value = "https://${local.api_hostname}"
      }
      env {
        name  = "BASE_URI_INTERNAL"
        value = "https://${local.api_hostname}"
      }
      env {
        name  = "CUSTOM_CODE_RUNNER_URI"
        value = "https://${azurerm_container_app.custom_code_runner.latest_revision_fqdn}"
      }
      env {
        name  = "AUTH0_DOMAIN"
        value = var.auth0_domain
      }
      env {
        name  = "AUTH0_CLIENT_ID"
        value = var.auth0_client_id
      }
      env {
        name  = "AUTH0_CLIENT_SECRET"
        value = var.auth0_client_secret
      }
      env {
        name  = "TMP_S3_BUCKET"
        value = azurerm_storage_container.tmp.name
      }
      env {
        name  = "CONNECTORS_S3_BUCKET"
        value = azurerm_storage_container.connectors.name
      }
      env {
        name  = "STATIC_S3_BUCKET"
        value = "$web"
      }
      env {
        name  = "BASE_STATIC_URI"
        value = "https://${local.static_hostname}"
      }
      env {
        name  = "REDIS_URI"
        value = "rediss://:${azurerm_managed_redis.managed_redis.default_database[0].primary_access_key}@${azurerm_managed_redis.managed_redis.hostname}:10000"
      }
      env {
        name  = "PORT"
        value = "5000"
      }
      env {
        name  = "HOST"
        value = "0.0.0.0"
      }
      env {
        name  = "AZURE_STORAGE_ACCOUNT_NAME"
        value = azurerm_storage_account.main.name
      }
      env {
        name  = "AZURE_STORAGE_CONNECTION_STRING"
        value = azurerm_storage_account.main.primary_connection_string
      }
      env {
        name        = "SECRET"
        secret_name = "jwt-secret"
      }
      env {
        name        = "ENCRYPTION_SECRET"
        secret_name = "encryption-secret"
      }
      env {
        name        = "MONGO_URI"
        secret_name = "mongo-uri"
      }
      env {
        name  = "STORAGE_PROVIDER"
        value = "abs"
      }
    }

    min_replicas = var.instant_tasks_worker_min_replicas
    max_replicas = var.instant_tasks_worker_max_replicas
  }

  tags = var.tags
}

# Queued Tasks Worker Container App
resource "azurerm_container_app" "queued_tasks_worker" {
  name                         = local.ca_queued_worker_name
  container_app_environment_id = azurerm_container_app_environment.main.id
  resource_group_name          = var.resource_group
  revision_mode                = "Single"

  registry {
    server               = var.harbor_host
    username             = var.harbor_username
    password_secret_name = "harbor-password"
  }

  secret {
    name  = "harbor-password"
    value = var.harbor_password
  }

  secret {
    name  = "jwt-secret"
    value = random_password.secret.result
  }

  secret {
    name  = "encryption-secret"
    value = random_password.encryption_secret.result
  }

  secret {
    name  = "mongo-uri"
    value = var.mongo_uri
  }

  template {
    container {
      name   = "queued-tasks-worker"
      image  = "${var.harbor_host}/core/api:${var.image_tag}"
      cpu    = var.queued_tasks_worker_cpu
      memory = var.queued_tasks_worker_memory

      env {
        name  = "NODE_ENV"
        value = "production"
      }
      env {
        name  = "IS_QUEUED_TASKS_WORKER"
        value = "1"
      }
      env {
        name  = "BASE_URI"
        value = "https://${local.api_hostname}"
      }
      env {
        name  = "BASE_URI_INTERNAL"
        value = "https://${local.api_hostname}"
      }
      env {
        name  = "CUSTOM_CODE_RUNNER_URI"
        value = "https://${azurerm_container_app.custom_code_runner.latest_revision_fqdn}"
      }
      env {
        name  = "AUTH0_DOMAIN"
        value = var.auth0_domain
      }
      env {
        name  = "AUTH0_CLIENT_ID"
        value = var.auth0_client_id
      }
      env {
        name  = "AUTH0_CLIENT_SECRET"
        value = var.auth0_client_secret
      }
      env {
        name  = "TMP_S3_BUCKET"
        value = azurerm_storage_container.tmp.name
      }
      env {
        name  = "CONNECTORS_S3_BUCKET"
        value = azurerm_storage_container.connectors.name
      }
      env {
        name  = "STATIC_S3_BUCKET"
        value = "$web"
      }
      env {
        name  = "BASE_STATIC_URI"
        value = "https://${local.static_hostname}"
      }
      env {
        name  = "REDIS_URI"
        value = "rediss://:${azurerm_managed_redis.managed_redis.default_database[0].primary_access_key}@${azurerm_managed_redis.managed_redis.hostname}:10000"
      }
      env {
        name  = "PORT"
        value = "5000"
      }
      env {
        name  = "HOST"
        value = "0.0.0.0"
      }
      env {
        name  = "AZURE_STORAGE_ACCOUNT_NAME"
        value = azurerm_storage_account.main.name
      }
      env {
        name  = "AZURE_STORAGE_CONNECTION_STRING"
        value = azurerm_storage_account.main.primary_connection_string
      }
      env {
        name        = "SECRET"
        secret_name = "jwt-secret"
      }
      env {
        name        = "ENCRYPTION_SECRET"
        secret_name = "encryption-secret"
      }
      env {
        name        = "MONGO_URI"
        secret_name = "mongo-uri"
      }
      env {
        name  = "STORAGE_PROVIDER"
        value = "abs"
      }
      env {
        name  = "MAX_QUEUED_TASKS_MEMORY_MB"
        value = "1024"
      }
      env {
        name  = "MAX_QUEUED_TASKS_PROCESS_TIME_SECONDS"
        value = "3000"
      }
    }

    min_replicas = var.queued_tasks_worker_min_replicas
    max_replicas = var.queued_tasks_worker_max_replicas
  }

  tags = var.tags
}

# Orchestrator Container App
resource "azurerm_container_app" "orchestrator" {
  name                         = local.ca_orchestrator_name
  container_app_environment_id = azurerm_container_app_environment.main.id
  resource_group_name          = var.resource_group
  revision_mode                = "Single"

  registry {
    server               = var.harbor_host
    username             = var.harbor_username
    password_secret_name = "harbor-password"
  }

  secret {
    name  = "harbor-password"
    value = var.harbor_password
  }

  secret {
    name  = "jwt-secret"
    value = random_password.secret.result
  }

  secret {
    name  = "encryption-secret"
    value = random_password.encryption_secret.result
  }

  secret {
    name  = "mongo-uri"
    value = var.mongo_uri
  }

  template {
    container {
      name   = "orchestrator"
      image  = "${var.harbor_host}/core/api:${var.image_tag}"
      cpu    = var.orchestrator_cpu
      memory = var.orchestrator_memory

      env {
        name  = "NODE_ENV"
        value = "production"
      }
      env {
        name  = "IS_ORCHESTRATOR"
        value = "1"
      }
      env {
        name  = "BASE_URI"
        value = "https://${local.api_hostname}"
      }
      env {
        name  = "BASE_URI_INTERNAL"
        value = "https://${local.api_hostname}"
      }
      env {
        name  = "CUSTOM_CODE_RUNNER_URI"
        value = "https://${azurerm_container_app.custom_code_runner.latest_revision_fqdn}"
      }
      env {
        name  = "AUTH0_DOMAIN"
        value = var.auth0_domain
      }
      env {
        name  = "AUTH0_CLIENT_ID"
        value = var.auth0_client_id
      }
      env {
        name  = "AUTH0_CLIENT_SECRET"
        value = var.auth0_client_secret
      }
      env {
        name  = "TMP_S3_BUCKET"
        value = azurerm_storage_container.tmp.name
      }
      env {
        name  = "CONNECTORS_S3_BUCKET"
        value = azurerm_storage_container.connectors.name
      }
      env {
        name  = "STATIC_S3_BUCKET"
        value = "$web"
      }
      env {
        name  = "BASE_STATIC_URI"
        value = "https://${local.static_hostname}"
      }
      env {
        name  = "REDIS_URI"
        value = "rediss://:${azurerm_managed_redis.managed_redis.default_database[0].primary_access_key}@${azurerm_managed_redis.managed_redis.hostname}:10000"
      }
      env {
        name  = "PORT"
        value = "5000"
      }
      env {
        name  = "HOST"
        value = "0.0.0.0"
      }
      env {
        name  = "AZURE_STORAGE_ACCOUNT_NAME"
        value = azurerm_storage_account.main.name
      }
      env {
        name  = "AZURE_STORAGE_CONNECTION_STRING"
        value = azurerm_storage_account.main.primary_connection_string
      }
      env {
        name        = "SECRET"
        secret_name = "jwt-secret"
      }
      env {
        name        = "ENCRYPTION_SECRET"
        secret_name = "encryption-secret"
      }
      env {
        name        = "MONGO_URI"
        secret_name = "mongo-uri"
      }
      env {
        name  = "STORAGE_PROVIDER"
        value = "abs"
      }
    }

    min_replicas = var.orchestrator_min_replicas
    max_replicas = var.orchestrator_max_replicas
  }

  tags = var.tags
}

# Log Analytics Workspace for Container Apps
resource "azurerm_log_analytics_workspace" "main" {
  name                = local.log_analytics_name
  location            = var.location
  resource_group_name = var.resource_group
  sku                 = "PerGB2018"
  retention_in_days   = 30

  tags = var.tags
}

# Random passwords for secrets
resource "random_password" "secret" {
  length  = 32
  special = false
}

resource "random_password" "encryption_secret" {
  length  = 32
  special = false
}
