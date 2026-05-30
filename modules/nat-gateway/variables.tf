variable "name" {
  type        = string
  description = "NAT gateway name."
}

variable "location" {
  type        = string
  description = "Region."
}

variable "resource_group_name" {
  type        = string
  description = "RG name."
}

variable "subnet_ids" {
  type        = list(string)
  description = "Subnets to attach the NAT gateway to."
}

variable "zones" {
  type        = list(string)
  description = "Availability zones for the NAT gateway + PIP."
  default     = ["1"]
}

variable "idle_timeout_in_minutes" {
  type        = number
  description = "Idle timeout."
  default     = 10
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "LAW resource ID for diagnostics."
  default     = null
}

variable "common_tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
