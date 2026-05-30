variable "name" {
  type        = string
  description = "Key Vault name (globally unique, 3-24 chars)."
}

variable "location" {
  type        = string
  description = "Region."
}

variable "resource_group_name" {
  type        = string
  description = "RG name."
}

variable "sku_name" {
  type        = string
  description = "Key Vault SKU. 'premium' = HSM-backed keys (recommended for production/regulated workloads). 'standard' = software-protected keys."
  default     = "premium"
  validation {
    condition     = contains(["standard", "premium"], var.sku_name)
    error_message = "sku_name must be 'standard' or 'premium'."
  }
}

variable "public_network_access_enabled" {
  type        = bool
  description = "Allow public network access. Off by default — uses PE."
  default     = false
}

variable "allowed_ip_rules" {
  type        = list(string)
  description = "CIDRs allowed when public access is on (e.g., deploy runners)."
  default     = []
}

variable "grant_deployer_admin" {
  type        = bool
  description = "Grant the current Terraform principal Key Vault Administrator."
  default     = true
}

variable "create_disk_cmk" {
  type        = bool
  description = "Create a disk-CMK key + DES."
  default     = true
}

variable "create_storage_cmk" {
  type        = bool
  description = "Create a storage-CMK key."
  default     = true
}

variable "private_endpoint_subnet_id" {
  type        = string
  description = "Subnet ID for the KV private endpoint. Null = skip PE."
  default     = null
}

variable "private_dns_zone_ids" {
  type        = list(string)
  description = "Private DNS zone IDs for vault PE (privatelink.vaultcore.azure.net)."
  default     = null
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "LAW resource ID for diag settings."
  default     = null
}

variable "common_tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
