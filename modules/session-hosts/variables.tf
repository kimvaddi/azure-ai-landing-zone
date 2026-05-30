variable "name_prefix" {
  type        = string
  description = "VM resource name prefix (e.g., vm-mdravd-poc)."
}

variable "computer_name_prefix" {
  type        = string
  description = "Windows computer name prefix (max 11 chars before suffix)."
  default     = "MDRAVD"
}

variable "host_count" {
  type        = number
  description = "Number of session hosts."
  default     = 2
}

variable "location" {
  type        = string
  description = "Region."
}

variable "resource_group_name" {
  type        = string
  description = "RG name for session hosts."
}

variable "subnet_id" {
  type        = string
  description = "AVD subnet ID."
}

variable "vm_size" {
  type        = string
  description = "VM size."
  default     = "Standard_D4s_v5"
}

variable "zones" {
  type        = list(string)
  description = "Zones to spread VMs across (null = no zone)."
  default     = ["1", "2", "3"]
}

variable "admin_username" {
  type        = string
  description = "Local admin username."
  default     = "avdadmin"
}

variable "bootstrap_kv_id" {
  type        = string
  description = "Bootstrap Key Vault ID."
}

variable "admin_password_kv_secret_name" {
  type        = string
  description = "KV secret name for the session-host local admin password."
}

variable "os_disk_type" {
  type        = string
  description = "OS disk type."
  default     = "Premium_LRS"
}

variable "disk_encryption_set_id" {
  type        = string
  description = "DES ID for CMK-encrypted OS disks. Null = platform-managed."
  default     = null
}

variable "marketplace_image" {
  type = object({
    publisher = string
    offer     = string
    sku       = string
    version   = string
  })
  description = "Marketplace image (used when custom_image_id is null)."
  default = {
    publisher = "MicrosoftWindowsDesktop"
    offer     = "windows-11"
    sku       = "win11-23h2-avd"
    version   = "latest"
  }
}

variable "custom_image_id" {
  type        = string
  description = "Compute Gallery image version ID to use instead of marketplace."
  default     = null
}

variable "host_pool_name" {
  type        = string
  description = "AVD host pool name."
}

variable "host_pool_registration_token" {
  type        = string
  description = "Host pool registration token from avd-workload."
  sensitive   = true
}

variable "enable_intune_enrollment" {
  type        = bool
  description = "Auto-enroll session hosts into Intune via AADJ extension MDM ID."
  default     = true
}

variable "data_collection_rule_id" {
  type        = string
  description = "DCR ID to associate (from monitoring module). Null = skip."
  default     = null
}

variable "enable_vm_insights" {
  type        = bool
  description = "Whether to wire up the DCR association for VM Insights. Must be a plan-time known bool because the DCR id is computed."
  default     = false
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "LAW resource ID for VM diag settings."
  default     = null
}

variable "enable_diagnostics" {
  type        = bool
  description = "Whether to create diagnostic settings on each VM. Must be a plan-time known bool because the LAW id is computed."
  default     = false
}

variable "common_tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
