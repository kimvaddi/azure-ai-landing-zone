# Module: `palo-alto-nva`

Deploys a single Palo Alto VM-Series (BYOL) NGFW with three NICs (MGMT, untrust, trust) and
boots it with a Panorama-friendly `custom_data` payload. The auth code and initial admin
password are pulled at apply-time from the bootstrap Key Vault via the user-assigned managed
identity attached to the VM.

> **Marketplace agreement**: Setting `accept_marketplace_agreement = true` will accept the
> Palo Alto VM-Series Flex agreement at the subscription scope. Only do this once per
> subscription. Set it to `false` after first apply to make the resource a no-op.

## Required inputs

- `bootstrap_kv_id`, `auth_code_kv_secret_name`, `admin_password_kv_secret_name`
- `mgmt_subnet_id`, `untrust_subnet_id`, `trust_subnet_id`
- `mgmt_ip`, `untrust_ip`, `trust_ip` (trust IP must match the spoke UDR next hop)

## Cost

- Standard_DS3_v2 (4 vCPU): ~$210/mo compute
- BYOL license: customer-provided
- Premium OS disk: ~$20/mo
- Optional MGMT PIP: ~$3/mo
