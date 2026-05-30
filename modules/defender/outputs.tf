output "enabled_plans" {
  description = "Map of resource types that have a Defender plan enabled."
  value       = { for k, _ in local.active_plans : k => "Standard" }
}

output "security_contact_email" {
  description = "Configured security contact email (null if not set)."
  value       = var.security_contact_email
}
