variable "log_analytics_workspace_id" {
  type        = string
  description = "Resource ID of the LAW to onboard Sentinel onto."
}

variable "enable_mde_connector" {
  type        = bool
  description = "Enable the Microsoft Defender for Endpoint (MDE) data connector. Requires an MDE/M365 E5 tenant licence."
  default     = true
}

variable "enable_entra_connector" {
  type        = bool
  description = "Enable the Entra ID (sign-in + audit) data connector. Requires P2."
  default     = true
}

variable "enable_defender_connector" {
  type        = bool
  description = "Enable the Microsoft Defender for Cloud alerts data connector."
  default     = true
}

variable "enable_threat_intel_connector" {
  type        = bool
  description = "Enable the Threat Intelligence Platforms (TAXII) data connector stub. You still need to provide a TAXII feed config out-of-band."
  default     = false
}

variable "enable_fusion_rule" {
  type        = bool
  description = "Enable the Microsoft Fusion ML alert rule (multi-stage attack detection)."
  default     = true
}

variable "enable_defender_incident_rule" {
  type        = bool
  description = "Create Sentinel incidents from Defender for Cloud alerts (High/Med/Low)."
  default     = true
}

variable "common_tags" {
  type        = map(string)
  description = "Tags. NOTE: Sentinel onboarding doesn't take tags — kept for parity."
  default     = {}
}
