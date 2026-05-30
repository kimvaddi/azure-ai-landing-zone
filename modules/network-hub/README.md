# Module: `network-hub`

Deploys the **Hub VNET** of the <your-org> AVD POC landing zone with four subnets:

| Subnet | Default CIDR | Purpose |
|---|---|---|
| `FW-SNET` | `10.20.0.0/24` | Palo Alto data-plane interfaces (untrust/trust) |
| `MGMT-SNET` | `10.20.1.0/24` | Palo Alto MGMT interface, jumpbox, NAT GW |
| `SSRV-SNET` | `10.20.2.0/24` | LAW collectors, AMA, shared services |
| `GatewaySubnet` | `10.20.3.0/27` | Reserved for future ER/VPN gateway |

Each subnet gets a deny-all-by-default NSG with explicit `VirtualNetwork` allow rules.

## Usage

```hcl
module "network_hub" {
  source = "../../modules/network-hub"

  environment    = "poc"
  location       = "eastus"
  location_short = "eus"
  hub_vnet_cidr  = "10.20.0.0/20"
  subnet_cidrs = {
    fw      = "10.20.0.0/24"
    mgmt    = "10.20.1.0/24"
    ssrv    = "10.20.2.0/24"
    gateway = "10.20.3.0/27"
  }
  dns_servers                = ["10.20.0.10", "168.63.129.16"]
  mgmt_allowed_inbound_cidrs = ["203.0.113.0/24"]   # <your-org> corp egress
  log_analytics_workspace_id = module.monitoring.workspace_id
  common_tags                = local.common_tags
}
```

## Cost

| Resource | Monthly |
|---|---|
| VNET + subnets + NSGs | $0 (free) |
| Diagnostic settings ingestion to LAW | ~$0.50 |
