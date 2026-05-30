variable "resource_group_name" {
  type        = string
  description = "RG that holds the private DNS zones (typically the hub RG)."
}

variable "zones" {
  type        = list(string)
  description = "Private DNS zones to create. Defaults to the 4 zones used by this POC."
  default     = []
}

variable "vnet_links" {
  type        = map(string)
  description = "Map of friendly link name → VNET ID to link each zone to."
}

variable "common_tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
