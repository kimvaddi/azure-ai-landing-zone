# Module: `peering`

Builds the bidirectional Hub↔Spoke peering and (optionally) Hub↔ER-hub peering.

Inputs include `hub_has_gateway` — flip to `true` after deploying an ExpressRoute or VPN gateway
in the hub `GatewaySubnet`. The spoke side automatically uses remote gateways.

## Usage

```hcl
module "peering" {
  source = "../../modules/peering"

  hub_resource_group_name = module.network_hub.resource_group_name
  hub_vnet_name           = module.network_hub.vnet_name
  hub_vnet_id             = module.network_hub.vnet_id

  spoke_resource_group_name = module.network_spoke.resource_group_name
  spoke_vnet_name           = module.network_spoke.vnet_name
  spoke_vnet_id             = module.network_spoke.vnet_id

  er_hub_vnet_id             = var.er_hub_vnet_id
  er_hub_vnet_name           = var.er_hub_vnet_name
  er_hub_resource_group_name = var.er_hub_resource_group_name
}
```

## Cost

Peerings themselves are free; **inter-VNET data transfer** is $0.01/GiB each direction.
