locals {
  name_prefix = "${var.name}-${var.environment}"

  max_name_lengths = {
    key_vault               = 24
    storage_account         = 24
    container_app           = 32
    container_app_env       = 63
    log_analytics_workspace = 63
    redis                   = 63
  }

  effective_prefixes = {
    key_vault               = lookup(var.resource_prefixes, "key_vault", var.resource_prefix)
    storage_account         = lookup(var.resource_prefixes, "storage_account", var.resource_prefix)
    container_app           = lookup(var.resource_prefixes, "container_app", var.resource_prefix)
    container_app_env       = lookup(var.resource_prefixes, "container_app_env", lookup(var.resource_prefixes, "container_app", var.resource_prefix))
    log_analytics_workspace = lookup(var.resource_prefixes, "log_analytics_workspace", var.resource_prefix)
    redis                   = lookup(var.resource_prefixes, "redis", var.resource_prefix)
  }

  key_vault_name       = substr("${local.effective_prefixes.key_vault}-${local.name_prefix}", 0, local.max_name_lengths.key_vault)
  storage_account_name = lower(substr(replace("${local.effective_prefixes.storage_account}${local.name_prefix}", "-", ""), 0, local.max_name_lengths.storage_account))

  container_app_env_name = substr("${local.effective_prefixes.container_app_env}-${local.name_prefix}", 0, local.max_name_lengths.container_app_env)
  log_analytics_name     = substr("${local.effective_prefixes.log_analytics_workspace}-${local.name_prefix}", 0, local.max_name_lengths.log_analytics_workspace)
  redis_name             = substr("${local.effective_prefixes.redis}-${local.name_prefix}", 0, local.max_name_lengths.redis)

  ca_api_name            = substr("${local.effective_prefixes.container_app}-api-${local.name_prefix}", 0, local.max_name_lengths.container_app)
  ca_ui_name             = substr("${local.effective_prefixes.container_app}-ui-${local.name_prefix}", 0, local.max_name_lengths.container_app)
  ca_console_name        = substr("${local.effective_prefixes.container_app}-console-${local.name_prefix}", 0, local.max_name_lengths.container_app)
  ca_runner_name         = substr("${local.effective_prefixes.container_app}-runner-${local.name_prefix}", 0, local.max_name_lengths.container_app)
  ca_instant_worker_name = substr("${local.effective_prefixes.container_app}-instant-worker-${local.name_prefix}", 0, local.max_name_lengths.container_app)
  ca_queued_worker_name  = substr("${local.effective_prefixes.container_app}-queued-worker-${local.name_prefix}", 0, local.max_name_lengths.container_app)
  ca_orchestrator_name   = substr("${local.effective_prefixes.container_app}-orchestrator-${local.name_prefix}", 0, local.max_name_lengths.container_app)

  container_apps_subnet_id = var.existing_subnets.container_apps_subnet_id
  private_subnet_id        = var.existing_subnets.private_subnet_id
}
