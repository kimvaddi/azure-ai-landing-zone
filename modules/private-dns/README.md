# Module: `private-dns`

Creates the private DNS zones required by Azure Files, Key Vault, and AVD private link, and
links them to both the hub and spoke VNETs.

Default zones:

- `privatelink.file.core.windows.net`
- `privatelink.vaultcore.azure.net`
- `privatelink.wvd.microsoft.com`
- `privatelink-global.wvd.microsoft.com`

## Usage

```hcl
module "private_dns" {
  source              = "../../modules/private-dns"
  resource_group_name = module.network_hub.resource_group_name
  vnet_links = {
    hub   = module.network_hub.vnet_id
    spoke = module.network_spoke.vnet_id
  }
  common_tags = local.common_tags
}
```

## Cost

Private DNS zones are ~$0.50/zone/month + $0.40 per 1M queries.
