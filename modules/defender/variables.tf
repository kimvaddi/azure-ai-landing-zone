variable "enable_servers_p2" {
  type        = bool
  description = "Enable Defender for Servers Plan 2 (P2). Includes MDE integration, FIM, vuln assessment. ~$15/server/mo. OPT-IN — subscription-scoped paid plan."
  default     = false
}

variable "enable_storage" {
  type        = bool
  description = "Enable Defender for Storage V2 (malware scanning on upload, sensitive-data discovery). ~$10/storage account/mo. OPT-IN."
  default     = false
}

variable "enable_key_vaults" {
  type        = bool
  description = "Enable Defender for Key Vault — anomalous-access threat detection. OPT-IN."
  default     = false
}

variable "enable_arm" {
  type        = bool
  description = "Enable Defender for Resource Manager — control-plane threat detection. OPT-IN."
  default     = false
}

variable "enable_app_services" {
  type        = bool
  description = "Enable Defender for App Service. OPT-IN — this LZ doesn't ship App Service."
  default     = false
}

variable "enable_containers" {
  type        = bool
  description = "Enable Defender for Containers (AKS, ARO). OPT-IN — no AKS in scope by default."
  default     = false
}

variable "enable_cspm" {
  type        = bool
  description = "Enable Defender CSPM (Cloud Security Posture Management — agentless scanning, attack-path analysis). OPT-IN."
  default     = false
}

variable "enable_open_source_dbs" {
  type        = bool
  description = "Enable Defender for open-source relational DBs (Postgres/MySQL flexible servers). OPT-IN."
  default     = false
}

variable "enable_ai_services" {
  type        = bool
  description = "Enable Defender for AI Services (prompt-injection / data-leakage on Azure OpenAI). PREVIEW in some regions. OPT-IN."
  default     = false
}

variable "security_contact_email" {
  type        = string
  description = "Email recipient for Defender for Cloud alerts. Null disables the contact resource."
  default     = null
}

variable "security_contact_phone" {
  type        = string
  description = "Optional phone number for the security contact."
  default     = null
}

variable "enable_auto_provisioning" {
  type        = bool
  description = "Auto-provision the legacy Log Analytics agent on VMs. Set FALSE if using AMA (recommended for new deployments)."
  default     = false
}

variable "enable_mcas_integration" {
  type        = bool
  description = "Enable Microsoft Defender for Cloud Apps (MCAS) integration. OPT-IN."
  default     = false
}

variable "enable_wdatp_integration" {
  type        = bool
  description = "Enable Microsoft Defender for Endpoint (MDE/WDATP) integration — required for Servers P2 MDE features. OPT-IN."
  default     = false
}

variable "common_tags" {
  type        = map(string)
  description = "Tags. NOTE: Defender pricing resources don't take tags — kept for parity with other modules."
  default     = {}
}
