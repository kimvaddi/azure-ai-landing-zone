# Variable Reference

All variables defined in `environments/poc/variables.tf`. Variables without a default value
are **required** — Terraform will prompt or error at plan time.

## Required (you must supply)

| Variable | Type | Description |
|---|---|---|
| `subscription_id` | `string` | POC subscription GUID. |
| `tenant_id` | `string` | Entra ID tenant GUID. |
| `prefix` | `string` | Resource name prefix (≤4 chars, lowercase alphanumeric). |
| `avd_users_group_object_id` | `string` | Entra ID security group object ID for AVD end users. |
| `avd_admins_group_object_id` | `string` | Entra ID security group object ID for AVD admins. |
| `avd_enterprise_app_object_id` | `string` | Object ID of the `Azure Virtual Desktop` enterprise app in your tenant. |
| `ERHUB_vnet_id` | `string` | Full resource ID of the ERHUB ER hub VNET (peering target). |
| `onprem_cidrs` | `list(string)` | On-prem CIDR ranges to route via the NGFW. |
| `palo_alto_authcode_kv_secret_name` | `string` | KV secret name holding the Palo Alto BYOL authcode. |
| `palo_alto_admin_password_kv_secret_name` | `string` | KV secret name holding the Palo Alto admin password. |
| `session_host_admin_password_kv_secret_name` | `string` | KV secret name holding the session host local admin password. |
| `bootstrap_kv_id` | `string` | Resource ID of the bootstrap KV (created by `scripts/bootstrap-backend.sh`). |
| `avd_public_dns_zone` | `string` | <your-org>-owned DNS suffix for AVD workspace feed. **NOT** `poc.eus.com`. |
| `alerts_email` | `string` | Email address (or DL) for monitoring alerts. |

## Optional — environment

| Variable | Type | Default | Description |
|---|---|---|---|
| `location` | `string` | `"eastus"` | Azure region. |
| `environment` | `string` | `"poc"` | Environment tag value. |
| `common_tags` | `map(string)` | `{ ManagedBy = "Terraform", CostCenter = "POC", Owner = "cloud-platform@<your-org>.com" }` | Tags propagated to every resource. |

## Optional — networking

| Variable | Type | Default | Description |
|---|---|---|---|
| `hub_vnet_cidr` | `string` | `"10.20.0.0/20"` | Hub VNET address space. |
| `spoke_vnet_cidr` | `string` | `"10.20.64.0/18"` | Spoke VNET address space. |
| `subnet_cidrs.fw` | `string` | `"10.20.0.0/24"` | Palo Alto data-plane subnet. |
| `subnet_cidrs.mgmt` | `string` | `"10.20.1.0/24"` | Palo Alto MGMT subnet (and NAT GW). |
| `subnet_cidrs.ssrv` | `string` | `"10.20.2.0/24"` | Shared services subnet. |
| `subnet_cidrs.gateway` | `string` | `"10.20.3.0/27"` | Future ExpressRoute/VPN gateway subnet. |
| `subnet_cidrs.avd` | `string` | `"10.20.64.0/24"` | AVD session-host subnet. |
| `subnet_cidrs.opm` | `string` | `"10.20.65.0/24"` | On-prem mocks subnet. |
| `subnet_cidrs.pe` | `string` | `"10.20.66.0/27"` | Private-endpoint subnet. |
| `enable_nat_gateway` | `bool` | `true` | Toggle NAT Gateway deployment. |
| `enable_avd_private_link` | `bool` | `false` | Deploy AVD workspace PE + DNS zones. |
| `enable_nsg_flow_logs` | `bool` | `true` | Stream NSG flow logs to the LAW. |

## Optional — Palo Alto NVA

| Variable | Type | Default | Description |
|---|---|---|---|
| `enable_palo_alto_nva` | `bool` | `true` | If `false`, no NVA is deployed; supply `next_hop_ip` instead. |
| `next_hop_ip` | `string` | `"10.20.0.10"` | NVA IP used by the UDR; defaults to the value the NVA module assigns. |
| `palo_alto_vm_size` | `string` | `"Standard_D3_v2"` | PAN VM-Series-supported SKU. |
| `palo_alto_disable_mgmt_pip` | `bool` | `false` | Set `true` after bootstrap to remove the management public IP. |
| `palo_alto_image_sku` | `string` | `"byol"` | `byol`, `bundle1`, or `bundle2`. |

## Optional — AVD workload

| Variable | Type | Default | Description |
|---|---|---|---|
| `rdsh_count` | `number` | `2` | Number of session hosts. |
| `vm_size` | `string` | `"Standard_D4s_v5"` | Session-host SKU. |
| `host_pool_type` | `string` | `"Pooled"` | `Pooled` or `Personal`. |
| `host_pool_load_balancer_type` | `string` | `"BreadthFirst"` | `BreadthFirst`, `DepthFirst`, or `Persistent`. |
| `host_pool_max_sessions_per_host` | `number` | `8` | Max sessions per multi-session host. |
| `use_marketplace_image` | `bool` | `true` | If `true`, use Win11 23H2 multi-session + M365; if `false`, require `image_id`. |
| `image_id` | `string` | `null` | Compute Gallery image resource ID (required when `use_marketplace_image = false`). |
| `enable_avd_scaling_plan` | `bool` | `true` | Deploy scaling plan with weekday 7×5 schedule. |
| `enable_start_vm_on_connect` | `bool` | `true` | Enable Start-VM-on-Connect. |

## Optional — storage (FSLogix)

| Variable | Type | Default | Description |
|---|---|---|---|
| `fslogix_quota_gb` | `number` | `1024` | FSLogix share quota (GiB). |
| `fslogix_storage_tier` | `string` | `"Premium"` | `Premium` or `Standard`. |
| `fslogix_redundancy` | `string` | `"LRS"` | `LRS`, `ZRS`, `GRS`, `GZRS`. |
| `enable_storage_cmk` | `bool` | `true` | Use CMK for storage encryption. |

## Optional — monitoring

| Variable | Type | Default | Description |
|---|---|---|---|
| `log_retention_days` | `number` | `90` | LAW retention. |
| `law_sku` | `string` | `"PerGB2018"` | LAW pricing SKU. |
| `enable_security_insights` | `bool` | `false` | Deploy Sentinel solution. |
| `enable_change_tracking` | `bool` | `true` | Deploy Change Tracking solution. |
| `alert_action_webhook_url` | `string` | `null` | Optional webhook for action group. |

## Optional — Key Vault

| Variable | Type | Default | Description |
|---|---|---|---|
| `key_vault_sku` | `string` | `"standard"` | `standard` or `premium` (HSM-backed). |
| `key_vault_soft_delete_retention_days` | `number` | `90` | KV soft-delete window. |
| `key_vault_purge_protection_enabled` | `bool` | `true` | Cannot be disabled once enabled. |
| `cmk_rotation_days` | `number` | `90` | Auto-rotation cadence for CMKs. |

## Optional — Azure Policy

| Variable | Type | Default | Description |
|---|---|---|---|
| `enable_azure_policy` | `bool` | `true` | Deploy the policy initiative. |
| `policy_assignment_scope` | `string` | `null` | If `null`, assigned at subscription scope. |
| `policy_enforcement_mode` | `string` | `"DoNotEnforce"` | `"Default"` (deny) or `"DoNotEnforce"` (audit only). |

> **Recommendation:** start with `DoNotEnforce` for the first apply cycle, review the
> compliance report, then flip to `Default` once clean.

## Optional — private DNS

| Variable | Type | Default | Description |
|---|---|---|---|
| `enable_private_dns_zones` | `bool` | `true` | If `false`, supply existing zone IDs. |
| `existing_private_dns_zone_file_id` | `string` | `null` | Existing `privatelink.file.core.windows.net` zone ID. |
| `existing_private_dns_zone_kv_id` | `string` | `null` | Existing `privatelink.vaultcore.azure.net` zone ID. |
| `existing_private_dns_zone_avd_id` | `string` | `null` | Existing `privatelink.wvd.microsoft.com` zone ID. |
| `existing_private_dns_zone_avd_global_id` | `string` | `null` | Existing `privatelink-global.wvd.microsoft.com` zone ID. |

## Outputs

After `terraform apply`, run `terraform output` from `environments/poc` to see:

| Output | Description |
|---|---|
| `nat_gateway_public_ip` | Public IP to register at M365 trusted-network L3. |
| `avd_workspace_id` | Resource ID of the AVD workspace. |
| `avd_host_pool_id` | Resource ID of the AVD host pool. |
| `key_vault_uri` | KV DNS name for downstream pipelines. |
| `fslogix_storage_account_name` | Storage account name for FSLogix. |
| `log_analytics_workspace_id` | LAW resource ID (for hooking up additional resources). |
| `palo_alto_mgmt_ip` | pan-vm-01 management IP (delete after bootstrap). |
| `policy_assignment_id` | ID of the deployed policy initiative assignment. |
