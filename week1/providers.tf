terraform {
  required_version = ">= 1.9"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  backend "azurerm" {
    resource_group_name  = "rg-ds-md"
    storage_account_name = "sttfstate3285728076"
    container_name       = "tfstate"
    key                  = "aks-lab.tfstate"
    use_azuread_auth     = true
  }
}

provider "azurerm" {
  features {}
  resource_provider_registrations = "none" # we registered them with az in Part 1
  # subscription_id comes from the ARM_SUBSCRIPTION_ID environment variable
}