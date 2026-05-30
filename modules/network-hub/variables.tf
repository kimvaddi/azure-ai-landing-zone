variable "environment" {
  type        = string
  description = "Environment name tag (e.g., poc, dev, prod)."
}

variable "location" {
  type        = string
  description = "Azure region."
}

variable "location_short" {
  type        = string
  description = "Short region code used in resource names (e.g., eus)."
}

variable "hub_vnet_cidr" {
  type        = string
  description = "Hub VNET address space."
}

variable "subnet_cidrs" {
  type = object({
    fw      = string
    mgmt    = string
    ssrv    = string
    gateway = string
  })
  description = "Hub subnet CIDRs."
}

variable "dns_servers" {
  type        = list(string)
  description = "Custom DNS servers for the VNET (typically NVA IP + Azure DNS)."
  default     = []
}

variable "mgmt_allowed_inbound_cidrs" {
  type        = list(string)
  description = "Source CIDRs allowed inbound to the MGMT subnet (Palo Alto MGMT, jumpbox)."
  default     = []
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "LAW resource ID for diagnostic settings. Set to null to skip diag."
  default     = null
}

variable "common_tags" {
  type        = map(string)
  description = "Tags to apply to all resources."
  default     = {}
}
