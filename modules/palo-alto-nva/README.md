# Module: `palo-alto-nva`

Deploys a single Palo Alto VM-Series (BYOL) NGFW with three NICs (MGMT, untrust, trust) and
boots it with a Panorama-friendly `custom_data` payload. The auth code and initial admin
password are pulled at apply-time from the bootstrap Key Vault via the user-assigned managed
identity attached to the VM.

> **Marketplace agreement (cross-state risk)**: Setting `accept_marketplace_agreement = true`
> will accept the Palo Alto VM-Series Flex agreement at the **subscription scope** — a
> single resource in Azure that any state file can own. If two compositions (e.g.
> `environments/poc/` and `environments/prod/`) deploy into the same subscription, only
> ONE of them can set `accept_marketplace_agreement = true`. The other must set it to
> `false` (or `terraform import` the existing agreement) — otherwise both apply runs will
> fight over the same resource and the second one will fail with a "resource already
> exists" error. Recommended pattern: accept in POC first, then set `false` in prod.
>
> **HA**: This module deploys a SINGLE instance — there is no HA toggle. PAN-OS
> active/active behind an Azure Load Balancer has well-documented asymmetric-flow
> issues for stateful firewall sessions (each peer maintains its own session table;
> Azure LB does 5-tuple hashing which can land the reply on the other peer). True HA
> requires either an active/passive PAN pair with API-based failover OR moving to
> Azure Firewall Premium. See [`docs/firewall-recommendations.md`](../../docs/firewall-recommendations.md).

## Required inputs

- `bootstrap_kv_id`, `auth_code_kv_secret_name`, `admin_password_kv_secret_name`
- `mgmt_subnet_id`, `untrust_subnet_id`, `trust_subnet_id`
- `mgmt_ip`, `untrust_ip`, `trust_ip` (trust IP must match the spoke UDR next hop)

## Cost

- Standard_DS3_v2 (4 vCPU): ~$210/mo compute
- BYOL license: customer-provided
- Premium OS disk: ~$20/mo
- Optional MGMT PIP: ~$3/mo
