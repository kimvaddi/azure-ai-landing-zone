# Module: `network-spoke`

Deploys the **Spoke VNET** with AVD, OPM, and PE subnets, the force-tunnel UDR with mandatory
service-tag bypasses, and hardened NSGs. See [`docs/networking.md`](../../docs/networking.md) for
the full design.

## What you get

- 1 VNET (default `10.10.64.0/18`) with 3 subnets
- Route table forcing `0.0.0.0/0` through the NVA, with bypasses for AVD control plane,
  Azure Monitor, Storage, Key Vault, AzureActiveDirectory, AzureCloud.<region>
- Per-subnet hardened NSGs (deny-all default, explicit allows for AVD service tags)
- Optional NSG flow logs + traffic analytics

## Why no UDR on PE-SNET

Attaching a `0.0.0.0/0 → NVA` UDR to a private endpoint subnet breaks PE name resolution and the
PE flow itself. This is documented Azure behaviour. Keep PE-SNET on the platform default route.

## Usage

```hcl
module "network_spoke" {
  source = "../../modules/network-spoke"

  environment    = "poc"
  location       = "eastus"
  location_short = "eus"
  spoke_vnet_cidr = "10.10.64.0/18"
  subnet_cidrs = {
    avd = "10.10.64.0/24"
    opm = "10.10.65.0/24"
    pe  = "10.10.66.0/27"
  }
  dns_servers       = ["10.10.0.10", "168.63.129.16"]
  next_hop_ip       = "10.10.0.10"
  onprem_cidrs      = ["10.0.0.0/8", "172.16.0.0/12"]
  er_hub_cidrs = ["10.200.0.0/16"]
  log_analytics_workspace_id = module.monitoring.workspace_id
  common_tags                = local.common_tags
}
```

## Cost

VNETs, subnets, NSGs, and route tables are free. NSG flow logs cost ~$0.10/GiB stored +
traffic analytics ingest to LAW.
