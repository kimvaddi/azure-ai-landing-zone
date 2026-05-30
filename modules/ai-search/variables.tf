variable "name" {
  type        = string
  description = "Search service name. Lowercase + hyphens; globally unique; 2-60 chars."
  validation {
    condition     = can(regex("^[a-z0-9-]{2,60}$", var.name))
    error_message = "Lowercase letters, digits, and hyphens; 2-60 chars."
  }
}

variable "location" {
  type        = string
  description = "Region."
}

variable "resource_group_name" {
  type        = string
  description = "RG for the search service."
}

variable "sku" {
  type        = string
  description = "Search service SKU. 'standard' is the smallest tier that supports private endpoints."
  default     = "standard"
  validation {
    condition     = contains(["basic", "standard", "standard2", "standard3", "storage_optimized_l1", "storage_optimized_l2"], var.sku)
    error_message = "Must be a valid Azure AI Search SKU."
  }
}

variable "replica_count" {
  type        = number
  description = "Number of replicas (1-12). 3+ for read SLA, 2+ for read+write SLA."
  default     = 1
}

variable "partition_count" {
  type        = number
  description = "Number of partitions (1, 2, 3, 4, 6, 12). Each partition adds index storage + write parallelism."
  default     = 1
  validation {
    condition     = contains([1, 2, 3, 4, 6, 12], var.partition_count)
    error_message = "Must be 1, 2, 3, 4, 6, or 12."
  }
}

variable "public_network_access_enabled" {
  type        = bool
  description = "Allow public network access. Set false for prod (private endpoint only)."
  default     = false
}

variable "local_authentication_enabled" {
  type        = bool
  description = "Allow API-key auth (in addition to AAD). Set false to require AAD for all calls."
  default     = true
}

variable "authentication_failure_mode" {
  type        = string
  description = "When local_authentication_enabled = true, how to respond to bad API keys: 'http401WithBearerChallenge' or 'http403'."
  default     = "http403"
}

variable "semantic_search_sku" {
  type        = string
  description = "Semantic ranker SKU: 'free' or 'standard' (paid). Null disables."
  default     = "free"
}

variable "hosting_mode" {
  type        = string
  description = "'default' or 'highDensity' (only valid on Standard3)."
  default     = "default"
}

variable "private_endpoint_subnet_id" {
  type        = string
  description = "Subnet ID for the private endpoint. Null skips PE creation."
  default     = null
}

variable "private_dns_zone_ids" {
  type        = list(string)
  description = "Private DNS zone IDs for privatelink.search.windows.net."
  default     = null
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "LAW for diagnostics. Null disables."
  default     = null
}

variable "common_tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
