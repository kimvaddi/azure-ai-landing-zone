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
  default     = "<your-org>-avd-poc-baseline"
}

variable "assignment_name" {
  type        = string
  description = "Assignment name."
  default     = "<your-org>-avd-poc-baseline-assignment"
}

variable "enforcement_mode" {
  type        = string
  description = "'Default' (enforce) or 'DoNotEnforce' (audit-only)."
  default     = "DoNotEnforce"
  validation {
    condition     = contains(["Default", "DoNotEnforce"], var.enforcement_mode)
    error_message = "enforcement_mode must be 'Default' or 'DoNotEnforce'."
  }
}

variable "common_tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
