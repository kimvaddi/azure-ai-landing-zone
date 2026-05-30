variable "environment" {
  type        = string
  description = "Environment name."
}

variable "location" {
  type        = string
  description = "Region."
}

variable "resource_group_name" {
  type        = string
  description = "RG name."
}

variable "workspace_name" {
  type        = string
  description = "AVD workspace name."
}

variable "workspace_friendly_name" {
  type        = string
  description = "Display name in client."
  default     = "<your-org> AVD"
}

variable "host_pool_name" {
  type        = string
  description = "Host pool name."
}

variable "host_pool_friendly_name" {
  type        = string
  description = "Host pool display name."
  default     = "POC Pooled Host Pool"
}

variable "max_sessions_per_host" {
  type        = number
  description = "Max sessions per host."
  default     = 8
}

variable "custom_rdp_properties" {
  type        = string
  description = "Custom RDP properties string."
  default     = "audiocapturemode:i:1;audiomode:i:0;drivestoredirect:s:;redirectclipboard:i:1;redirectprinters:i:0;targetisaadjoined:i:1;enablerdsaadauth:i:1"
}

variable "public_network_access_enabled" {
  type        = bool
  description = "Allow public network access to workspace/host pool."
  default     = true
}

variable "dag_name" {
  type        = string
  description = "Desktop application group name."
}

variable "desktop_display_name" {
  type        = string
  description = "Friendly name for the published desktop."
  default     = "<your-org> Desktop"
}

variable "avd_users_group_object_id" {
  type        = string
  description = "Entra group object ID for AVD users."
  default     = null
}

variable "avd_enterprise_app_object_id" {
  type        = string
  description = "Object ID of the 'Azure Virtual Desktop' enterprise app — for VM Contributor on session hosts RG."
  default     = null
}

variable "session_host_resource_group_id" {
  type        = string
  description = "Resource group ID containing session hosts."
  default     = null
}

variable "enable_scaling_plan" {
  type        = bool
  description = "Create a scaling plan with default 7×5 business-hours schedule."
  default     = true
}

variable "scaling_plan_name" {
  type        = string
  description = "Scaling plan name."
  default     = "sp-avd-business-hours"
}

variable "scaling_plan_time_zone" {
  type        = string
  description = "Time zone (Windows ID)."
  default     = "Eastern Standard Time"
}

variable "scaling_plan_schedules" {
  type = list(object({
    name                                 = string
    days_of_week                         = list(string)
    ramp_up_start_time                   = string
    ramp_up_minimum_hosts_percent        = number
    ramp_up_capacity_threshold_percent   = number
    peak_start_time                      = string
    ramp_down_start_time                 = string
    ramp_down_minimum_hosts_percent      = number
    ramp_down_capacity_threshold_percent = number
    off_peak_start_time                  = string
  }))
  description = "Scaling plan schedules."
  default = [{
    name                                 = "weekdays"
    days_of_week                         = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"]
    ramp_up_start_time                   = "07:00"
    ramp_up_minimum_hosts_percent        = 20
    ramp_up_capacity_threshold_percent   = 60
    peak_start_time                      = "09:00"
    ramp_down_start_time                 = "18:00"
    ramp_down_minimum_hosts_percent      = 10
    ramp_down_capacity_threshold_percent = 90
    off_peak_start_time                  = "20:00"
  }]
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "LAW resource ID for diag settings."
  default     = null
}

variable "common_tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
