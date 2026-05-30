variable "account_name" {
  type        = string
  description = "Cognitive account name. Lowercase + hyphens; becomes part of the custom subdomain."
}

variable "location" {
  type        = string
  description = "Region. Must be a region that supports OpenAI/AIServices (e.g. eastus, eastus2, swedencentral)."
}

variable "resource_group_name" {
  type        = string
  description = "RG for the account."
}

variable "kind" {
  type        = string
  description = "Cognitive account kind. Use 'OpenAI' for Azure OpenAI workloads (GPT-4o, embeddings, etc.). 'CognitiveServices' = multi-service account, 'ContentSafety' = content safety only. The unified 'AIServices' kind requires azurerm 4.x — out of scope here."
  default     = "OpenAI"
  validation {
    condition     = contains(["OpenAI", "CognitiveServices", "ContentSafety"], var.kind)
    error_message = "Must be OpenAI, CognitiveServices, or ContentSafety (azurerm 3.x compatible). For the unified 'AIServices' kind, upgrade to azurerm 4.x."
  }
}

variable "sku_name" {
  type        = string
  description = "SKU. 'S0' is the standard pay-as-you-go tier."
  default     = "S0"
}

variable "custom_subdomain_name" {
  type        = string
  description = "REQUIRED for private endpoints. Must be globally unique; lowercase + hyphens; becomes <name>.openai.azure.com / <name>.cognitiveservices.azure.com."
}

variable "public_network_access_enabled" {
  type        = bool
  description = "Allow public network access. Set false for prod (private endpoint only)."
  default     = false
}

variable "local_auth_enabled" {
  type        = bool
  description = "Allow API-key auth (in addition to AAD). Set false to require AAD for all calls."
  default     = true
}

variable "outbound_network_access_restricted" {
  type        = bool
  description = "Restrict outbound calls from the account (e.g. for 'on-your-data' scenarios — restricts to allowed FQDNs)."
  default     = false
}

variable "allowed_ip_rules" {
  type        = list(string)
  description = "Public IPs/CIDRs allowed when public_network_access_enabled = true."
  default     = []
}

variable "allowed_subnet_ids" {
  type        = list(string)
  description = "Subnet IDs allowed via service endpoint (legacy; prefer private endpoints)."
  default     = []
}

variable "private_endpoint_subnet_id" {
  type        = string
  description = "Subnet ID for the private endpoint. Null to skip (e.g. dev with public access)."
  default     = null
}

variable "private_dns_zone_ids" {
  type        = list(string)
  description = "Private DNS zone IDs for privatelink.openai.azure.com, privatelink.cognitiveservices.azure.com, privatelink.services.ai.azure.com."
  default     = null
}

variable "cmk_key_vault_key_id" {
  type        = string
  description = "Versionless KV key URI for CMK encryption. Null = Microsoft-managed key."
  default     = null
}

variable "cmk_identity_client_id" {
  type        = string
  description = "Client ID of the UAI that has Crypto Service Encryption User on the KV key."
  default     = null
}

variable "model_deployments" {
  description = <<-EOT
    Map of model deployments to create. Key = deployment name.
    scale_type values: "Standard", "GlobalStandard", "DataZoneStandard", "ProvisionedManaged".
    capacity is in thousands of TPM (tokens per minute) for standard/global; in PTU for provisioned.
  EOT
  type = map(object({
    format          = string
    name            = string
    version         = string
    scale_type      = string
    capacity        = number
    rai_policy_name = optional(string)
  }))
  default = {}
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "LAW for diagnostics. Null disables."
  default     = null
}

variable "common_tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
