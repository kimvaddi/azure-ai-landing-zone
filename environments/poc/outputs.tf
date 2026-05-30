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

output "log_analytics_workspace_id" {
  description = "LAW ID."
  value       = module.monitoring.workspace_id
}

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
