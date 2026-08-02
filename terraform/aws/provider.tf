terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  backend "azurerm" { 
      resource_group_name = "rg-terraform-state"
      storage_account_name = "tfstatepersonalxgao"
      container_name = "tfstate"
      key = "infra/aws.tfstate"
  }
}

provider "aws" {
  region = "ap-southeast-2"
} 