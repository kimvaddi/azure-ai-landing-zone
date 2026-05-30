terraform {
  required_version = ">= 1.6.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 3.100, < 4.0"
    }
  }
}

provider "azurerm" {
  subscription_id = var.subscription_id
  tenant_id       = var.tenant_id
  features {}
}

variable "subscription_id" { type = string }
variable "tenant_id" { type = string }
variable "alerts_email" { type = string }
variable "location" {
  type    = string
  default = "eastus"
}

resource "azurerm_resource_group" "mon" {
  name     = "rg-min-mon"
  location = var.location
}

module "monitoring" {
  source                = "../../modules/monitoring"
  create_resource_group = false
  resource_group_name   = azurerm_resource_group.mon.name
  location              = var.location
  workspace_name        = "law-minimal-example"
  alerts_email          = var.alerts_email
}

module "spoke" {
  source                    = "../../modules/network-spoke"
  environment               = "min"
  location                  = var.location
  location_short            = "eus"
  region_service_tag_suffix = "EastUS"
  spoke_vnet_cidr           = "10.200.0.0/22"
  subnet_cidrs = {
    avd = "10.200.0.0/24"
    opm = "10.200.1.0/24"
    pe  = "10.200.2.0/27"
  }
  next_hop_ip                = "10.200.0.4" # placeholder — no NVA in this example
  enable_nsg_flow_logs       = false
  log_analytics_workspace_id = module.monitoring.workspace_id
}
