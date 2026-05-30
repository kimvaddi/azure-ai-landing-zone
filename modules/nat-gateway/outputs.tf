output "id" {
  description = "NAT gateway resource ID."
  value       = azurerm_nat_gateway.this.id
}

output "public_ip_address" {
  description = "NAT gateway egress public IP."
  value       = azurerm_public_ip.natgw.ip_address
}
