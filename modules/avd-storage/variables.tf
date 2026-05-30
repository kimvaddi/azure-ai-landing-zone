variable "storage_account_name" {
  type        = string
  description = "Storage account name (3-24 lowercase alphanumerics, globally unique)."
}

variable "location" {
  type        = string
  description = "Region."
}

variable "resource_group_name" {
  type        = string
  description = "RG name."
}

variable "file_share_name" {
  type        = string
  description = "FSLogix share name."
  default     = "fslogix"
}

variable "share_quota_gib" {
  type        = number
  description = "Premium file share quota in GiB."
  default     = 1024
}

variable "allowed_subnet_ids" {
  type        = list(string)
  description = "Subnet IDs allowed via service endpoint (kept empty for PE-only)."
  default     = []
}

variable "private_endpoint_subnet_id" {
  type        = string
  description = "PE subnet. Null to skip PE (not recommended)."
  default     = null
}

variable "private_dns_zone_ids" {
  type        = list(string)
  description = "Private DNS zone IDs for `file` PE (privatelink.file.core.windows.net)."
  default     = null
}

variable "storage_cmk_id" {
  type        = string
  description = "KV key ID for storage CMK. Null = Microsoft-managed."
  default     = null
}

variable "storage_cmk_uai_id" {
  type        = string
  description = "User-assigned identity ID with access to the CMK."
  default     = null
}

variable "avd_users_group_object_id" {
  type        = string
  description = "Entra group object ID for AVD users."
  default     = null
}

variable "avd_admins_group_object_id" {
  type        = string
  description = "Entra group object ID for AVD admins."
  default     = null
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "LAW resource ID for diag."
  default     = null
}

variable "common_tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
