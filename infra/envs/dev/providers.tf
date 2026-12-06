# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
terraform {
  required_version = ">= 1.9.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.42.0, < 5.16.1"
    }
    azapi = {
      source  = "Azure/azapi"
      version = "~> 2.5"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.12"
    }
  }
  # State lives in the Azure Storage account created by infra/bootstrap/bootstrap.sh.
  # The pipeline passes the account name with -backend-config (see backend.hcl.example).
  backend "azurerm" {
    use_azuread_auth = true
    use_oidc         = true
    container_name   = "tfstate"
    key              = "railshack-dev.tfstate"
  }
}

provider "azurerm" {
  subscription_id     = var.subscription_id
  storage_use_azuread = true
  features {
    key_vault {
      purge_soft_delete_on_destroy = false # never purge secrets automatically
    }
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

provider "azapi" {
  subscription_id = var.subscription_id
}
