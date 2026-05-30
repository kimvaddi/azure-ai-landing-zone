variable "vault_name" {
  type        = string
  description = "Recovery Services Vault name. Max 50 chars, alphanumeric + hyphens."
}

variable "location" {
  type        = string
  description = "Region."
}

variable "resource_group_name" {
  type        = string
  description = "RG for the vault."
}

variable "cross_region_restore_enabled" {
  type        = bool
  description = "Enable cross-region restore (requires GeoRedundant storage). Cannot be disabled once set."
  default     = true
}

variable "storage_mode_type" {
  type        = string
  description = "Storage replication for vault: GeoRedundant (default), LocallyRedundant, ZoneRedundant."
  default     = "GeoRedundant"
  validation {
    condition     = contains(["GeoRedundant", "LocallyRedundant", "ZoneRedundant"], var.storage_mode_type)
    error_message = "Must be GeoRedundant, LocallyRedundant, or ZoneRedundant."
  }
}

variable "immutability_mode" {
  type        = string
  description = "Immutability for the vault: Disabled, Unlocked, or Locked. Locked is irreversible."
  default     = "Unlocked"
  validation {
    condition     = contains(["Disabled", "Unlocked", "Locked"], var.immutability_mode)
    error_message = "Must be Disabled, Unlocked, or Locked."
  }
}

variable "public_network_access_enabled" {
  type        = bool
  description = "Allow public network access to the vault. Set false + add private endpoints for regulated workloads."
  default     = true
}

variable "timezone" {
  type        = string
  description = "Time zone for backup schedules (IANA-like format)."
  default     = "UTC"
}

# --- VM policy ---
variable "enable_vm_policy" {
  type        = bool
  description = "Create the IaaS VM backup policy."
  default     = true
}

variable "vm_backup_time" {
  type        = string
  description = "Daily VM backup time, HH:MM 24h."
  default     = "23:00"
}

variable "vm_retention_daily" {
  type        = number
  description = "Daily backup retention (days)."
  default     = 30
}

variable "vm_retention_weekly" {
  type        = number
  description = "Weekly backup retention (weeks)."
  default     = 12
}

variable "vm_retention_monthly" {
  type        = number
  description = "Monthly backup retention (months)."
  default     = 12
}

variable "vm_instant_restore_retention_days" {
  type        = number
  description = "Instant restore retention (2-5 days). Higher = faster restore, more snapshot storage cost."
  default     = 2
}

variable "protected_vm_ids" {
  type        = list(string)
  description = "List of VM resource IDs to protect with the VM policy."
  default     = []
}

# --- File Share policy ---
variable "enable_file_share_policy" {
  type        = bool
  description = "Create the Azure Files (FSLogix) backup policy. Protection registration happens out-of-band — vault must be 'registered' to the storage account."
  default     = true
}

variable "file_share_backup_time" {
  type        = string
  description = "Daily Azure Files backup time, HH:MM 24h."
  default     = "22:00"
}

variable "file_share_retention_daily" {
  type        = number
  description = "Azure Files daily backup retention (days)."
  default     = 30
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "LAW for vault diagnostics. Null disables."
  default     = null
}

variable "common_tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
