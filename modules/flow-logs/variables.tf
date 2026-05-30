variable "location" {
  type        = string
  description = "Region the NSGs (and storage account) live in. Must match the Network Watcher region."
}

variable "resource_group_name" {
  type        = string
  description = "RG for the flow log storage account."
}

variable "storage_account_name" {
  type        = string
  description = "Globally-unique name (3-24 lowercase alphanumerics) for the flow log storage account."
}

variable "nsg_ids" {
  type        = map(string)
  description = "Logical name => NSG resource ID. One azurerm_network_watcher_flow_log is created per entry."
}

variable "network_watcher_name" {
  type        = string
  description = "Network Watcher name. Null = use the Azure default 'NetworkWatcher_<region>'."
  default     = null
}

variable "network_watcher_resource_group_name" {
  type        = string
  description = "RG of the Network Watcher. Null = use the Azure default 'NetworkWatcherRG'."
  default     = null
}

variable "retention_days" {
  type        = number
  description = "Days to retain raw flow log records in the storage account."
  default     = 30
}

variable "enable_traffic_analytics" {
  type        = bool
  description = "Wire Traffic Analytics into the LAW for visual analytics + threat indicators."
  default     = true
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "LAW resource ID. Required if enable_traffic_analytics = true."
  default     = null
}

variable "log_analytics_workspace_customer_id" {
  type        = string
  description = "LAW customer_id (GUID). Required if enable_traffic_analytics = true."
  default     = null
}

variable "traffic_analytics_interval_minutes" {
  type        = number
  description = "Traffic Analytics processing interval. Allowed: 10 or 60."
  default     = 10
  validation {
    condition     = contains([10, 60], var.traffic_analytics_interval_minutes)
    error_message = "traffic_analytics_interval_minutes must be 10 or 60."
  }
}

variable "common_tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
