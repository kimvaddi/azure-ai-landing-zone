variable "name" {
  type        = string
  description = "VM name (e.g., pan-vm-01)."
}

variable "location" {
  type        = string
  description = "Azure region."
}

variable "resource_group_name" {
  type        = string
  description = "RG name."
}

variable "vm_size" {
  type        = string
  description = "VM size. PAN-OS 11+ supports Standard_D3_v2 or D-series with sufficient NICs."
  default     = "Standard_DS3_v2"
}

variable "zones" {
  type        = list(string)
  description = "Availability zones."
  default     = ["1"]
}

variable "image_sku" {
  type        = string
  description = "Marketplace SKU. byol = bring-your-own-license."
  default     = "byol"
}

variable "image_version" {
  type        = string
  description = "PAN-OS image version."
  default     = "latest"
}

variable "accept_marketplace_agreement" {
  type        = bool
  description = "Whether to accept the marketplace agreement (only needed once per subscription)."
  default     = false
}

variable "admin_username" {
  type        = string
  description = "Initial admin username for PAN-OS."
  default     = "panadmin"
}

variable "mgmt_subnet_id" {
  type        = string
  description = "MGMT subnet ID."
}

variable "untrust_subnet_id" {
  type        = string
  description = "Untrust subnet ID."
}

variable "trust_subnet_id" {
  type        = string
  description = "Trust subnet ID."
}

variable "mgmt_ip" {
  type        = string
  description = "Static MGMT IP (e.g., 10.10.1.10)."
}

variable "untrust_ip" {
  type        = string
  description = "Static untrust IP."
}

variable "trust_ip" {
  type        = string
  description = "Static trust IP (the spoke UDR next hop) — e.g., 10.10.0.10."
}

variable "enable_mgmt_public_ip" {
  type        = bool
  description = "Attach a public IP to the MGMT NIC. Off by default."
  default     = false
}

variable "bootstrap_kv_id" {
  type        = string
  description = "Bootstrap Key Vault holding the auth code and admin password."
}

variable "auth_code_kv_secret_name" {
  type        = string
  description = "KV secret holding the PAN-OS BYOL auth code."
}

variable "admin_password_kv_secret_name" {
  type        = string
  description = "KV secret holding the PAN-OS admin password."
}

variable "vm_auth_key" {
  type        = string
  description = "Panorama VM auth key for bootstrap."
  default     = ""
}

variable "panorama_primary" {
  type        = string
  description = "Primary Panorama IP/FQDN."
  default     = ""
}

variable "panorama_secondary" {
  type        = string
  description = "Secondary Panorama IP/FQDN."
  default     = ""
}

variable "panorama_template" {
  type        = string
  description = "Panorama template stack name."
  default     = ""
}

variable "panorama_device_group" {
  type        = string
  description = "Panorama device group name."
  default     = ""
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "LAW resource ID for diagnostics."
  default     = null
}

variable "enable_diagnostics" {
  type        = bool
  description = "Whether to create the diagnostic setting that streams metrics to LAW. Must be a plan-time known bool because the LAW id is computed in the same plan."
  default     = false
}

variable "common_tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
