variable "subscription_id" {
  type        = string
  description = "Subscription to assign the initiative to."
}

variable "location" {
  type        = string
  description = "Region for the assignment's system-assigned identity."
}

variable "initiative_name" {
  type        = string
  description = "Initiative (policy set) name."
  default     = "azure-ai-lz-baseline"
}

variable "assignment_name" {
  type        = string
  description = "Assignment name."
  default     = "azure-ai-lz-baseline-assignment"
}

variable "enforcement_mode" {
  type        = string
  description = "'Default' (enforce) or 'DoNotEnforce' (audit-only). Applies to the custom baseline. MCSB is always audit-only."
  default     = "DoNotEnforce"
  validation {
    condition     = contains(["Default", "DoNotEnforce"], var.enforcement_mode)
    error_message = "enforcement_mode must be 'Default' or 'DoNotEnforce'."
  }
}

variable "enable_mcsb_assignment" {
  type        = bool
  description = "Layer the Azure built-in Microsoft Cloud Security Benchmark (MCSB) initiative on top of the custom baseline. MCSB is audit-only and surfaces findings in Defender for Cloud."
  default     = true
}

variable "mcsb_assignment_name" {
  type        = string
  description = "MCSB subscription policy assignment name."
  default     = "mcsb-baseline-assignment"
}
