variable "environment" {
  type        = string
  description = "Environment name."
}

variable "location" {
  type        = string
  description = "Azure region."
}

variable "location_short" {
  type        = string
  description = "Short region code (e.g., eus)."
}

variable "region_service_tag_suffix" {
  type        = string
  description = "Region-name suffix used in regional service tags (e.g., 'EastUS', 'EastUS2', 'WestEurope'). Must match the exact Azure service-tag region name — see https://learn.microsoft.com/azure/virtual-network/service-tags-overview."
}

variable "spoke_vnet_cidr" {
  type        = string
  description = "Spoke VNET address space."
}

variable "subnet_cidrs" {
  type = object({
    avd = string
    opm = string
    pe  = string
  })
  description = "Spoke subnet CIDRs."
}

variable "dns_servers" {
  type        = list(string)
  description = "Custom DNS servers (typically [NVA IP, 168.63.129.16])."
  default     = []
}

variable "next_hop_ip" {
  type        = string
  description = "Next-hop IP for the default route — typically the Palo Alto trust interface IP."
}

variable "onprem_cidrs" {
  type        = list(string)
  description = "On-prem CIDRs to route via the NVA."
  default     = []
}

variable "er_hub_cidrs" {
  type        = list(string)
  description = "ER hub address spaces to route via the NVA."
  default     = []
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "LAW resource ID for diagnostic settings."
  default     = null
}

variable "common_tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
