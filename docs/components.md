# Components & Services

Complete bill of materials for the <your-org> AVD POC deployment. Resource counts assume default
POC sizing (`rdsh_count = 2`, single host pool).

## By module

### `modules/network-hub`
| Azure resource | Count | Notes |
|---|---|---|
| `azurerm_resource_group` | 1 | `rg-<your-org>-POC-eus-hub` |
| `azurerm_virtual_network` | 1 | `vnet-<your-org>-POC-eus-hub` (10.20.0.0/20) |
| `azurerm_subnet` | 4 | FW-SNET, SSRV-SNET, GW-SNET, MGMT-SNET |
| `azurerm_network_security_group` | 4 | One per subnet, hardened defaults |
| `azurerm_subnet_network_security_group_association` | 4 | |
| `azurerm_monitor_diagnostic_setting` | 1 | VNet → LAW |

### `modules/network-spoke`
| Azure resource | Count | Notes |
|---|---|---|
| `azurerm_resource_group` | 1 | `rg-<your-org>-POC-eus-spoke` |
| `azurerm_virtual_network` | 1 | `vnet-<your-org>-POC-eus-spoke` (10.20.64.0/18) |
| `azurerm_subnet` | 3 | AVD-SNET, OPM-SNET, PE-SNET |
| `azurerm_network_security_group` | 3 | |
| `azurerm_route_table` | 1 | `rt-<your-org>-POC-eus-spoke` — forces 0/0 → pan-vm-01 with bypasses |
| `azurerm_route` | 8 | One per service-tag bypass + on-prem + default |
| `azurerm_subnet_route_table_association` | 2 | AVD-SNET + OPM-SNET (PE-SNET excluded by design) |
| `azurerm_monitor_diagnostic_setting` | 1 | VNet → LAW |

### `modules/peering`
| Azure resource | Count |
|---|---|
| `azurerm_virtual_network_peering` (Hub→Spoke + Spoke→Hub) | 2 |
| `azurerm_virtual_network_peering` (Hub→ERHUB + ERHUB→Hub) | 2 |

### `modules/palo-alto-nva`
| Azure resource | Count | Notes |
|---|---|---|
| `azurerm_linux_virtual_machine` | 1 | pan-vm-01, VM-Series 10.2 BYOL |
| `azurerm_network_interface` | 3 | mgmt, untrust, trust |
| `azurerm_public_ip` | 1 | mgmt (deletable post-bootstrap) |
| `azurerm_managed_disk` | 1 | Premium SSD 60 GiB |
| `azurerm_user_assigned_identity` | 1 | For KV secret fetch (authcode) |
| `azurerm_role_assignment` | 1 | KV Secrets User on bootstrap KV |

### `modules/private-dns`
| Azure resource | Count | Notes |
|---|---|---|
| `azurerm_private_dns_zone` | 4 | `privatelink.file.core.windows.net`, `privatelink.vaultcore.azure.net`, `privatelink.wvd.microsoft.com`, `privatelink-global.wvd.microsoft.com` |
| `azurerm_private_dns_zone_virtual_network_link` | 8 | Each zone linked to Hub + Spoke |

### `modules/nat-gateway`
| Azure resource | Count |
|---|---|
| `azurerm_public_ip` | 1 |
| `azurerm_nat_gateway` | 1 |
| `azurerm_subnet_nat_gateway_association` | 1 |

### `modules/monitoring`
| Azure resource | Count | Notes |
|---|---|---|
| `azurerm_resource_group` | 1 | `rg-<your-org>-POC-eus-monitor` |
| `azurerm_log_analytics_workspace` | 1 | 90-day retention, PerGB2018 SKU |
| `azurerm_log_analytics_solution` | 3 | AVD Insights, SecurityInsights, ChangeTracking |
| `azurerm_monitor_action_group` | 1 | Email + webhook |
| `azurerm_monitor_metric_alert` | 4 | CPU>90%, Disk<10%, FSLogix mount fail, KV throttle |

### `modules/key-vault`
| Azure resource | Count |
|---|---|
| `azurerm_key_vault` | 1 |
| `azurerm_key_vault_key` | 2 | Disk CMK, Storage CMK |
| `azurerm_disk_encryption_set` | 1 |
| `azurerm_private_endpoint` | 1 |
| `azurerm_role_assignment` | 3 | DES → KV Crypto Officer + Service Encryption + Reader |
| `azurerm_monitor_diagnostic_setting` | 1 |

### `modules/avd-storage`
| Azure resource | Count |
|---|---|
| `azurerm_storage_account` | 1 | Premium FileStorage, ZRS-disabled (LRS for POC cost) |
| `azurerm_storage_share` | 1 | `fslogix` (1 TiB default) |
| `azurerm_private_endpoint` | 1 |
| `azurerm_role_assignment` | 2 | AVD-Users group → SMB Share Contributor; AVD-Admins → Elevated Contributor |
| `azurerm_monitor_diagnostic_setting` | 1 |

### `modules/avd-workload`
| Azure resource | Count |
|---|---|
| `azurerm_virtual_desktop_host_pool` | 1 |
| `azurerm_virtual_desktop_workspace` | 1 |
| `azurerm_virtual_desktop_application_group` | 1 | Desktop (multi-session) |
| `azurerm_virtual_desktop_workspace_application_group_association` | 1 |
| `azurerm_virtual_desktop_scaling_plan` | 1 |
| `azurerm_role_assignment` | 2 | AVD-Users → Desktop Virtualization User; AVD-Admins → Contributor |
| `azurerm_monitor_diagnostic_setting` | 3 | host pool, app group, workspace → LAW |

### `modules/session-hosts`
| Azure resource | Count (per VM) | Notes |
|---|---|---|
| `azurerm_windows_virtual_machine` | `var.rdsh_count` (2) | Trusted Launch, vTPM, Secure Boot, EncryptionAtHost |
| `azurerm_network_interface` | `var.rdsh_count` | Private only |
| `azurerm_application_security_group` | 1 | `asg-<your-org>-POC-eus-avd` |
| `azurerm_virtual_machine_extension` (AVDAgent + AVDBootloader) | 2 × rdsh_count | |
| `azurerm_virtual_machine_extension` (AzureMonitorWindowsAgent) | rdsh_count | |
| `azurerm_virtual_machine_extension` (AADLoginForWindows) | rdsh_count | |
| `azurerm_monitor_diagnostic_setting` | rdsh_count | VM-level diag → LAW |

### `modules/policy`
| Azure resource | Count |
|---|---|
| `azurerm_policy_definition` | 4 |
| `azurerm_policy_set_definition` | 1 |
| `azurerm_subscription_policy_assignment` | 1 |

Policies included (see [`modules/policy/definitions/`](../modules/policy/definitions/)):
- `deny-public-ip-on-nic` — denies any NIC with a public IP attached
- `require-udr-on-subnet` — audits subnets missing a route table (`policyEffect = AuditIfNotExists`)
- `enforce-https-on-storage` — denies `supportsHttpsTrafficOnly = false`
- `require-private-endpoint-storage` — audits storage accounts with public network access
- `enforce-encryption-at-host-vm` — denies VM creation without `encryptionAtHost`

## Resource totals

At default POC sizing (`rdsh_count=2`):

| Category | Count |
|---|---|
| Resource Groups | 5 |
| Virtual Networks | 2 |
| Subnets | 7 |
| NSGs | 7 |
| Route Tables | 1 |
| Public IPs | 2 (NAT GW + Palo Alto MGMT bootstrap) |
| Virtual Machines | 3 (1 NVA + 2 session hosts) |
| Storage Accounts | 1 |
| Key Vaults | 1 |
| Private Endpoints | 2 (KV + Storage) |
| Private DNS Zones | 4 |
| Log Analytics Workspaces | 1 |
| Diagnostic Settings | 14+ |
| Policy Assignments | 1 (initiative with 5 policies) |
| **Approximate total resources** | **120–135** |

## What you can opt out of

| Toggle variable | Default | Effect when `false` |
|---|---|---|
| `enable_palo_alto_nva` | `true` | Skips pan-vm-01; UDR points at `next_hop_ip` you supply (e.g., Azure Firewall) |
| `enable_nat_gateway` | `true` | No NAT GW; AVD clients use Internet egress (less secure) |
| `enable_private_dns_zones` | `true` | Assumes you have central zones; pass `existing_private_dns_zone_*_id` |
| `enable_azure_policy` | `true` | Skip policy module (e.g., if assigned at MG scope) |
| `use_marketplace_image` | `true` | Use marketplace `Win11-23H2-AVD-M365` instead of `image_id` |
| `enable_security_insights` | `false` | Adds Sentinel-equivalent solution to LAW |
| `enable_avd_scaling_plan` | `true` | Disables scaling plan (saves nothing; just no auto-shutdown) |
