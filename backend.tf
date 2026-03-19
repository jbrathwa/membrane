terraform {
  backend "azurerm" {
    resource_group_name  = "<REPLACE: resource group containing the storage account>"
    storage_account_name = "<REPLACE: storage account name>"
    container_name       = "<REPLACE: blob container name>"
    key                  = "membrane/terraform.tfstate"
  }
}
