# ============================================================
# environments/prod  —  Production-grade Azure AI Landing Zone
# ============================================================
# All POC variables are repeated here so the composition is
# self-contained (a future user can fork prod without touching poc).
# Where the production posture differs from POC, the DEFAULT is set
# to the production value (e.g., policy_enforcement_mode = "Default").
# ------------------------------------------------------------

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
  description = "Short prefix used in resource names (lowercase alphanumeric, <= 4 chars)."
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
  description = "Object ID of 'Azure Virtual Desktop' enterprise app in your tenant."
}

variable "bootstrap_kv_id" {
  type        = string
  description = "Bootstrap Key Vault resource ID (created by scripts/bootstrap-backend)."
}

variable "alerts_email" {
  type        = string
  description = "Operational alert recipient."
}

variable "security_contact_email" {
  type        = string
  description = "Recipient for Microsoft Defender for Cloud security alerts."
}

# ---------------- LOCATION ----------------

variable "environment" {
  type    = string
  default = "prod"
}

variable "location" {
  type        = string
  description = "Azure region. Must support every service used (Azure OpenAI region matrix is the most restrictive — eastus / eastus2 / swedencentral are safe defaults)."
  default     = "eastus"
}

variable "location_short" {
  type        = string
  description = "Short region code used in names."
  default     = "eus"
}

variable "region_service_tag_suffix" {
  type        = string
  description = "Region-name suffix used in regional Azure service tags. MUST match the Azure service-tag region name verbatim (e.g. 'EastUS')."
  default     = "EastUS"
}

# ---------------- ON-PREM / ER HUB ----------------

variable "er_hub_vnet_id" {
  type    = string
  default = null
}

variable "er_hub_vnet_name" {
  type    = string
  default = null
}

variable "er_hub_resource_group_name" {
  type    = string
  default = null
}

variable "er_hub_cidrs" {
  type    = list(string)
  default = []
}

variable "onprem_cidrs" {
  type    = list(string)
  default = []
}

# ---------------- NETWORK ----------------

variable "hub_vnet_cidr" {
  type    = string
  default = "10.20.0.0/20"
}

variable "hub_subnet_cidrs" {
  type = object({
    fw      = string
    mgmt    = string
    ssrv    = string
    gateway = string
  })
  default = {
    fw      = "10.20.0.0/24"
    mgmt    = "10.20.1.0/24"
    ssrv    = "10.20.2.0/24"
    gateway = "10.20.3.0/27"
  }
}

variable "spoke_vnet_cidr" {
  type    = string
  default = "10.20.64.0/18"
}

variable "spoke_subnet_cidrs" {
  type = object({
    avd = string
    opm = string
    pe  = string
  })
  default = {
    avd = "10.20.64.0/24"
    opm = "10.20.65.0/24"
    pe  = "10.20.66.0/26"
  }
}

variable "mgmt_allowed_inbound_cidrs" {
  type    = list(string)
  default = []
}

variable "enable_private_dns_zones" {
  type    = bool
  default = true
}

variable "enable_nat_gateway" {
  type    = bool
  default = true
}

# ---------------- PALO ALTO ----------------

variable "palo_alto_ips" {
  type = object({
    mgmt    = string
    untrust = string
    trust   = string
  })
  default = {
    mgmt    = "10.20.1.10"
    untrust = "10.20.0.20"
    trust   = "10.20.0.10"
  }
}

variable "palo_alto_vm_size" {
  type        = string
  description = "Production should use Standard_D8_v5 or larger for sustained >1 Gbps throughput."
  default     = "Standard_D8_v5"
}

variable "palo_alto_accept_marketplace_agreement" {
  type        = bool
  description = "Accept the PANW Flex marketplace agreement. Set FALSE if already accepted in this subscription (e.g. by the POC composition) to avoid cross-state ownership."
  default     = true
}

variable "palo_alto_authcode_kv_secret_name" {
  type    = string
  default = "panw-authcode"
}

variable "palo_alto_admin_password_kv_secret_name" {
  type    = string
  default = "panw-admin-password"
}

# ---------------- SESSION HOSTS ----------------

variable "session_host_admin_password_kv_secret_name" {
  type    = string
  default = "sh-admin-password"
}

variable "rdsh_count" {
  type        = number
  description = "Session host count. Production starts at 4 across 2 AZs; scale per capacity exercise."
  default     = 4
}

variable "rdsh_vm_size" {
  type    = string
  default = "Standard_D4s_v5"
}

variable "rdsh_custom_image_id" {
  type        = string
  description = "Custom image gallery version ID for STIG/CIS hardened image. Null = marketplace Win11 multi-session (NOT recommended for prod)."
  default     = null
}

variable "rdsh_zones" {
  type        = list(string)
  description = "Availability zones to spread session hosts across. Production should use multiple zones."
  default     = ["1", "2", "3"]
}

variable "enable_scaling_plan" {
  type    = bool
  default = true
}

variable "scaling_plan_time_zone" {
  type    = string
  default = "Eastern Standard Time"
}

# ---------------- STORAGE / FSLOGIX ----------------

variable "fslogix_share_quota_gib" {
  type        = number
  description = "Provisioned share quota in GiB. Premium files cost ~$0.16/GiB/mo. Size to peak user count * profile size + headroom."
  default     = 2048
}

variable "enable_storage_cmk" {
  type    = bool
  default = true
}

# ---------------- KEY VAULT ----------------

variable "key_vault_sku_name" {
  type        = string
  description = "premium = HSM-backed keys (recommended for prod / regulated)."
  default     = "premium"
}

# ---------------- MONITORING ----------------

variable "law_retention_days" {
  type        = number
  description = "Production default 365d. Sentinel pricing is per-GB ingested regardless."
  default     = 365
}

variable "law_daily_quota_gb" {
  type        = number
  description = "Daily ingestion cap in GB. -1 = no cap (recommended for prod so alerts/incidents are not lost)."
  default     = -1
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
  type    = bool
  default = true
}

variable "flow_logs_retention_days" {
  type    = number
  default = 90
}

variable "enable_traffic_analytics" {
  type    = bool
  default = true
}

# ---------------- POLICY ----------------

variable "policy_enforcement_mode" {
  type        = string
  description = "Production default is 'Default' (enforce). POC default is 'DoNotEnforce' (audit-only)."
  default     = "Default"
}

variable "enable_mcsb_assignment" {
  type    = bool
  default = true
}

# ---------------- SENTINEL ----------------

variable "enable_sentinel" {
  type        = bool
  description = "Onboard Microsoft Sentinel onto the central LAW with starter rules + connectors."
  default     = true
}

variable "sentinel_enable_mde_connector" {
  type        = bool
  description = "Enable MDE data connector. Requires M365 E5 / MDE licence."
  default     = true
}

variable "sentinel_enable_entra_connector" {
  type        = bool
  description = "Enable Entra ID (sign-in + audit) data connector. Requires Entra P2."
  default     = true
}

variable "sentinel_enable_defender_connector" {
  type    = bool
  default = true
}

variable "sentinel_enable_threat_intel_connector" {
  type    = bool
  default = false
}

# ---------------- DEFENDER FOR CLOUD ----------------
# Each plan is subscription-scoped and PAID. Defaults reflect a baseline
# production posture — flip individual plans off if you cost-tune.

variable "defender_enable_servers_p2" {
  type    = bool
  default = true
}

variable "defender_enable_storage" {
  type    = bool
  default = true
}

variable "defender_enable_key_vaults" {
  type    = bool
  default = true
}

variable "defender_enable_arm" {
  type    = bool
  default = true
}

variable "defender_enable_cspm" {
  type    = bool
  default = true
}

variable "defender_enable_ai_services" {
  type        = bool
  description = "Defender for AI Services (prompt-injection / data-leakage on Azure OpenAI). PREVIEW in some regions."
  default     = true
}

variable "defender_enable_wdatp_integration" {
  type    = bool
  default = true
}

# ---------------- BACKUP ----------------

variable "backup_storage_mode_type" {
  type        = string
  description = "Vault storage replication. GeoRedundant (default), LocallyRedundant, or ZoneRedundant."
  default     = "GeoRedundant"
}

variable "backup_immutability_mode" {
  type        = string
  description = "Vault immutability: Disabled, Unlocked, Locked. Locked = irreversible."
  default     = "Unlocked"
}

variable "backup_vm_retention_daily" {
  type    = number
  default = 30
}

variable "backup_vm_retention_weekly" {
  type    = number
  default = 12
}

variable "backup_vm_retention_monthly" {
  type    = number
  default = 12
}

variable "backup_file_share_retention_daily" {
  type    = number
  default = 30
}

variable "enable_session_host_backup" {
  type        = bool
  description = "Register session-host VMs for daily backup. FSLogix profiles are the real source of truth — VM backup adds DR optionality, not a primary recovery path."
  default     = true
}

variable "enable_fslogix_share_backup" {
  type        = bool
  description = "Register the FSLogix file share for daily backup (separate from soft-delete + share snapshots). Required for any RPO < 24h on profile data."
  default     = true
}

# ---------------- AI FOUNDRY (Azure OpenAI) ----------------

variable "ai_foundry_kind" {
  type        = string
  description = "Cognitive kind. 'OpenAI' for Azure OpenAI workloads (this LZ default)."
  default     = "OpenAI"
}

variable "ai_foundry_sku_name" {
  type    = string
  default = "S0"
}

variable "ai_foundry_local_auth_enabled" {
  type        = bool
  description = "Allow API-key auth in addition to AAD. Production default is false (AAD-only for compliance)."
  default     = false
}

variable "model_deployments" {
  description = <<-EOT
    Map of model deployments to create on the AI Foundry account. Key = deployment name.
    scale_type values: "Standard", "GlobalStandard", "DataZoneStandard", "ProvisionedManaged".
    capacity is in thousands of TPM (tokens per minute) for Standard / GlobalStandard tiers; in PTU for ProvisionedManaged.

    Default ships a small GPT-4o deployment + a text-embedding-3-large deployment.
  EOT
  type = map(object({
    format          = string
    name            = string
    version         = string
    scale_type      = string
    capacity        = number
    rai_policy_name = optional(string)
  }))
  default = {
    "gpt-4o" = {
      format     = "OpenAI"
      name       = "gpt-4o"
      version    = "2024-08-06"
      scale_type = "Standard"
      capacity   = 30
    }
    "text-embedding-3-large" = {
      format     = "OpenAI"
      name       = "text-embedding-3-large"
      version    = "1"
      scale_type = "Standard"
      capacity   = 30
    }
  }
}

# ---------------- AI SEARCH ----------------

variable "ai_search_sku" {
  type        = string
  description = "AI Search SKU. 'standard' is the smallest tier supporting private endpoints."
  default     = "standard"
}

variable "ai_search_replica_count" {
  type        = number
  description = "Replicas. >=3 for read SLA, >=2 for read+write SLA."
  default     = 3
}

variable "ai_search_partition_count" {
  type    = number
  default = 1
}

variable "ai_search_local_authentication_enabled" {
  type        = bool
  description = "Allow API-key auth in addition to AAD. Production default is false (AAD-only)."
  default     = false
}

variable "ai_search_semantic_search_sku" {
  type    = string
  default = "free"
}

# ---------------- TAGS ----------------

variable "common_tags" {
  type = map(string)
  default = {
    Workload   = "AI-Landing-Zone"
    Owner      = "cloud-platform"
    CostCenter = "PROD"
    Compliance = "MCSB"
    ManagedBy  = "Terraform"
  }
}
