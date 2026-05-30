variable "create_resource_group" {
  type        = bool
  description = "Create the monitoring RG (set false to reuse an existing one)."
  default     = true
}

variable "resource_group_name" {
  type        = string
  description = "RG for the monitoring resources."
}

variable "location" {
  type        = string
  description = "Region."
}

variable "workspace_name" {
  type        = string
  description = "LAW name."
}

variable "retention_in_days" {
  type        = number
  description = "LAW retention."
  default     = 90
}

variable "daily_quota_gb" {
  type        = number
  description = "Daily ingestion cap in GiB. -1 = no cap."
  default     = -1
}

variable "enable_avd_insights" {
  type        = bool
  description = "Enable Azure Virtual Desktop Insights solution."
  default     = true
}

variable "enable_change_tracking" {
  type        = bool
  description = "Enable Change Tracking solution."
  default     = true
}

variable "enable_security_insights" {
  type        = bool
  description = "Enable Microsoft Sentinel (SecurityInsights) on the LAW."
  default     = false
}

variable "enable_vm_insights_dcr" {
  type        = bool
  description = "Create a DCR with perf counters + event logs for session hosts."
  default     = true
}

variable "alerts_email" {
  type        = string
  description = "Email recipient for action group."
}

variable "alert_target_vm_ids" {
  type        = list(string)
  description = "VM resource IDs to wire to the sample CPU alert."
  default     = []
}

variable "common_tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
