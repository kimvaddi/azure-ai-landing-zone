variable "hub_resource_group_name" {
  type        = string
  description = "RG of the hub VNET."
}

variable "hub_vnet_name" {
  type        = string
  description = "Hub VNET name."
}

variable "hub_vnet_id" {
  type        = string
  description = "Hub VNET resource ID."
}

variable "spoke_resource_group_name" {
  type        = string
  description = "RG of the spoke VNET."
}

variable "spoke_vnet_name" {
  type        = string
  description = "Spoke VNET name."
}

variable "spoke_vnet_id" {
  type        = string
  description = "Spoke VNET resource ID."
}

variable "hub_has_gateway" {
  type        = bool
  description = "Set true once an ER/VPN gateway is deployed in the hub GatewaySubnet."
  default     = false
}

variable "er_hub_vnet_id" {
  type        = string
  description = "Existing ER hub VNET resource ID. Null to skip."
  default     = null
}

variable "er_hub_vnet_name" {
  type        = string
  description = "Existing ER hub VNET name (required for reverse peer)."
  default     = null
}

variable "er_hub_resource_group_name" {
  type        = string
  description = "Existing ER hub VNET RG name (required for reverse peer)."
  default     = null
}
