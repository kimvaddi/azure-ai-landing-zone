# ---------- network ----------
output "hub_vnet_id" {
  description = "Hub VNET resource ID."
  value       = module.network_hub.vnet_id
}

output "spoke_vnet_id" {
  description = "Spoke VNET resource ID."
  value       = module.network_spoke.vnet_id
}

output "palo_alto_trust_ip" {
  description = "Palo Alto trust IP (next-hop for spoke UDR)."
  value       = module.palo_alto_nva.trust_ip
}

# ---------- monitoring ----------
output "log_analytics_workspace_id" {
  description = "Central LAW resource ID."
  value       = module.monitoring.workspace_id
}

# ---------- AVD ----------
output "fslogix_unc_path" {
  description = "FSLogix UNC path."
  value       = module.avd_storage.fslogix_unc_path
}

output "host_pool_id" {
  description = "AVD host pool ID."
  value       = module.avd_workload.host_pool_id
}

output "workspace_id" {
  description = "AVD workspace ID."
  value       = module.avd_workload.workspace_id
}

output "session_host_vm_names" {
  description = "Session host VM names."
  value       = module.session_hosts.vm_names
}

# ---------- backup ----------
output "recovery_vault_id" {
  description = "Recovery Services Vault ID."
  value       = module.backup.vault_id
}

# ---------- AI ----------
output "ai_foundry_endpoint" {
  description = "Azure OpenAI / Cognitive endpoint URL."
  value       = module.ai_foundry.endpoint
}

output "ai_foundry_id" {
  description = "Azure OpenAI / Cognitive account resource ID."
  value       = module.ai_foundry.id
}

output "ai_search_endpoint" {
  description = "Azure AI Search endpoint URL."
  value       = module.ai_search.endpoint
}

output "ai_search_id" {
  description = "Azure AI Search resource ID."
  value       = module.ai_search.id
}

output "model_deployment_ids" {
  description = "Map of model deployment names => resource IDs."
  value       = module.ai_foundry.model_deployment_ids
}
