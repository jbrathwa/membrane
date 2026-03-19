resource "azurerm_managed_redis" "managed_redis" {
  name                = local.redis_name
  resource_group_name = var.resource_group
  location            = var.location
  sku_name            = "Balanced_B0"

  default_database {
    access_keys_authentication_enabled = true
    client_protocol                    = "Encrypted"
    clustering_policy                  = "EnterpriseCluster"
    eviction_policy                    = "NoEviction"
  }

  tags = var.tags
}

resource "azurerm_private_endpoint" "redis" {
  name                = "PE-${local.redis_name}"
  location            = var.location
  resource_group_name = var.resource_group
  subnet_id           = local.private_subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "PSC-${local.redis_name}"
    private_connection_resource_id = azurerm_managed_redis.managed_redis.id
    subresource_names              = ["redisEnterprise"]
    is_manual_connection           = false
  }

  dynamic "private_dns_zone_group" {
    for_each = lookup(var.private_dns_zone_ids, "redis", null) != null ? [1] : []
    content {
      name                 = "dns-zone-group"
      private_dns_zone_ids = [var.private_dns_zone_ids["redis"]]
    }
  }
}
