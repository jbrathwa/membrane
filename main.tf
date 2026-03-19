terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.51.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}


data "azurerm_client_config" "current" {}

locals {
  domain_prefix = var.environment == "prod" ? "" : "${var.environment}."

  api_hostname     = "api.${local.domain_prefix}${var.domain_name}"
  ui_hostname      = "ui.${local.domain_prefix}${var.domain_name}"
  console_hostname = "console.${local.domain_prefix}${var.domain_name}"
  static_hostname  = "static.${local.domain_prefix}${var.domain_name}"
}
