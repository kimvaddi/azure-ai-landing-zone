# ---------------- REQUIRED ----------------

variable "subscription_id" {
  type        = string
  description = "Azure subscription ID to deploy into."
}

variable "tenant_id" {
  type        = string
  description = "Entra ID tenant ID."
}

variable "prefix" {
  type        = string
  description = "Short prefix used in resource names (e.g., cto)."
  default     = "cto"
}

variable "avd_users_group_object_id" {
  type        = string
  description = "Entra group of AVD end-users."
}

variable "avd_admins_group_object_id" {
  type        = string
  description = "Entra group of AVD admins."
}

variable "avd_enterprise_app_object_id" {
  type        = string
  description = "Object ID of 'Azure Virtual Desktop' enterprise app in your tenant. See scripts/get-avd-sp-objectid.sh."
}

variable "er_hub_vnet_id" {
  type        = string
  description = "Existing ER hub VNET resource ID (use null to skip peering)."
  default     = null
}

variable "er_hub_vnet_name" {
  type        = string
  description = "Existing ER hub VNET name."
  default     = null
}

variable "er_hub_resource_group_name" {
  type        = string
  description = "Existing ER hub VNET RG name."
  default     = null
}

variable "er_hub_cidrs" {
  type        = list(string)
  description = "ER hub address spaces — routed via NVA."
  default     = []
}

variable "onprem_cidrs" {
  type        = list(string)
  description = "On-prem CIDRs routed via NVA."
  default     = []
}

variable "palo_alto_authcode_kv_secret_name" {
  type        = string
  description = "Bootstrap KV secret holding the Palo Alto BYOL auth code."
  default     = "panw-authcode"
}

variable "palo_alto_admin_password_kv_secret_name" {
  type        = string
  description = "Bootstrap KV secret holding the PAN-OS admin password."
  default     = "panw-admin-password"
}

variable "session_host_admin_password_kv_secret_name" {
  type        = string
  description = "Bootstrap KV secret holding the session-host local admin password."
  default     = "sh-admin-password"
}

variable "bootstrap_kv_id" {
  type        = string
  description = "Bootstrap Key Vault resource ID (created by scripts/bootstrap-backend)."
}

variable "alerts_email" {
  type        = string
  description = "Operational alert recipient."
}

# ---------------- OPTIONAL ----------------

variable "environment" {
  type        = string
  description = "Environment tag."
  default     = "poc"
}

variable "location" {
  type        = string
  description = "Azure region."
  default     = "eastus"
}

variable "location_short" {
  type        = string
  description = "Short region code used in names."
  default     = "eus"
}

variable "region_service_tag_suffix" {
  type        = string
  description = "Region-name suffix used in regional Azure service tags (e.g., 'EastUS', 'EastUS2', 'WestEurope'). Must match the exact Azure service-tag region name."
  default     = "EastUS"
}

variable "hub_vnet_cidr" {
  type    = string
  default = "10.10.0.0/20"
}

variable "hub_subnet_cidrs" {
  type = object({
    fw      = string
    mgmt    = string
    ssrv    = string
    gateway = string
  })
  default = {
    fw      = "10.10.0.0/24"
    mgmt    = "10.10.1.0/24"
    ssrv    = "10.10.2.0/24"
    gateway = "10.10.3.0/27"
  }
}

variable "spoke_vnet_cidr" {
  type    = string
  default = "10.10.64.0/18"
}

variable "spoke_subnet_cidrs" {
  type = object({
    avd = string
    opm = string
    pe  = string
  })
  default = {
    avd = "10.10.64.0/24"
    opm = "10.10.65.0/24"
    pe  = "10.10.66.0/27"
  }
}

variable "palo_alto_ips" {
  type = object({
    mgmt    = string
    untrust = string
    trust   = string
  })
  default = {
    mgmt    = "10.10.1.10"
    untrust = "10.10.0.20"
    trust   = "10.10.0.10"
  }
}

variable "palo_alto_vm_size" {
  type    = string
  default = "Standard_DS3_v2"
}

variable "palo_alto_accept_marketplace_agreement" {
  type    = bool
  default = true
}

variable "mgmt_allowed_inbound_cidrs" {
  type        = list(string)
  description = "Source CIDRs allowed inbound to MGMT-SNET (corp egress, admin jumpbox)."
  default     = []
}

variable "rdsh_count" {
  type    = number
  default = 2
}

variable "rdsh_vm_size" {
  type    = string
  default = "Standard_D4s_v5"
}

variable "rdsh_custom_image_id" {
  type        = string
  description = "Compute Gallery image version ID; null = Microsoft Windows 11 multi-session marketplace."
  default     = null
}

variable "enable_private_dns_zones" {
  type    = bool
  default = true
}

variable "enable_nat_gateway" {
  type    = bool
  default = true
}

variable "law_retention_days" {
  type    = number
  default = 90
}

variable "law_daily_quota_gb" {
  type    = number
  default = -1
}

variable "enable_sentinel" {
  type    = bool
  default = false
}

variable "enable_scaling_plan" {
  type    = bool
  default = true
}

variable "scaling_plan_time_zone" {
  type    = string
  default = "Eastern Standard Time"
}

variable "fslogix_share_quota_gib" {
  type    = number
  default = 1024
}

variable "policy_enforcement_mode" {
  type    = string
  default = "DoNotEnforce"
}

variable "enable_mcsb_assignment" {
  type        = bool
  description = "Layer the built-in Microsoft Cloud Security Benchmark initiative (audit-only) on top of the custom baseline. Findings surface in Defender for Cloud."
  default     = true
}

variable "key_vault_sku_name" {
  type        = string
  description = "Key Vault SKU. 'premium' = HSM-backed keys (recommended for prod / regulated workloads). 'standard' is cheaper but software-only."
  default     = "premium"
}

variable "law_internet_ingestion_enabled" {
  type        = bool
  description = "Allow log ingestion from the public internet. Set false + deploy an AMPLS for regulated workloads."
  default     = true
}

variable "law_internet_query_enabled" {
  type        = bool
  description = "Allow log queries from the public internet (Azure RBAC always enforced)."
  default     = true
}

variable "enable_flow_logs" {
  type        = bool
  description = "Provision NSG Flow Logs + Traffic Analytics for every hub and spoke NSG. Requires that the default Network Watcher exists in the region."
  default     = true
}

variable "enable_storage_cmk" {
  type        = bool
  description = "Encrypt the FSLogix storage account with a customer-managed key from the workload Key Vault, via a dedicated user-assigned managed identity."
  default     = true
}

variable "enable_traffic_analytics" {
  type        = bool
  description = "Wire Traffic Analytics into the LAW (visual flow analytics + threat indicators)."
  default     = true
}

variable "flow_logs_retention_days" {
  type        = number
  description = "Days to retain raw flow log records in the dedicated storage account."
  default     = 30
}

variable "common_tags" {
  type = map(string)
  default = {
    Workload   = "AVD"
    Owner      = "cloud-platform"
    CostCenter = "POC"
    ManagedBy  = "Terraform"
  }
}
