# Networking — VNETs, Subnets, UDRs, NSGs

This page is the authoritative reference for the network design that this repo implements.

## IP plan

| Tier | Resource | CIDR | Usable IPs | Purpose |
|---|---|---|---|---|
| Allocation | (from <your-org> Networking) | `10.20.0.0/16` | 65 533 | POC umbrella |
| Hub VNET | `vnet-<your-org>-POC-eus-hub` | `10.20.0.0/20` | 4 091 | Shared services + NVA |
|   ↳ subnet | `FW-SNET` | `10.20.0.0/24` | 251 | Palo Alto VM-Series (pan-vm-01 at `.10`) |
|   ↳ subnet | `MGMT-SNET` | `10.20.1.0/24` | 251 | Palo Alto MGMT interface |
|   ↳ subnet | `SSRV-SNET` | `10.20.2.0/24` | 251 | LAW collectors, AMA, jumpbox |
|   ↳ subnet | `GatewaySubnet` | `10.20.3.0/27` | 27 | Future ExpressRoute/VPN GW |
| Spoke VNET | `vnet-<your-org>-POC-eus-spoke` | `10.20.64.0/18` | 16 379 | Workload |
|   ↳ subnet | `AVD-SNET` | `10.20.64.0/24` | 251 | Entra-ID joined session hosts |
|   ↳ subnet | `OPM-SNET` | `10.20.65.0/24` | 251 | On-prem service mocks |
|   ↳ subnet | `PE-SNET` | `10.20.66.0/27` | 27 | Storage + KV private endpoints |
| Reserved | (future spokes) | `10.20.16.0/20`, `10.20.32.0/20`, `10.20.48.0/20` | | Per-project growth |

**Why a `/27` for PE-SNET**: Azure private endpoints consume 1 IP each. POC needs 2 (Storage,
KV). `/27` (27 usable) leaves headroom for ~24 future PEs without resizing. Azure does NOT allow
shrinking a subnet once allocated.

## Peering

| Source | Destination | Allow Forwarded Traffic | Allow GW Transit | Use Remote GW |
|---|---|---|---|---|
| Hub → Spoke | spoke | true | true | false |
| Spoke → Hub | hub | true | false | true |
| Hub → ERHUB | ERHUB | true | false | true |
| ERHUB → Hub | hub | true | true | false |

This makes ERHUB the **gateway provider** for the entire Hub-and-Spoke. Spoke traffic to
on-prem traverses Spoke → Hub → ERHUB → ExpressRoute.

## Route Tables (UDRs)

### `rt-<your-org>-POC-eus-spoke` (attached to AVD-SNET and OPM-SNET)

| Route name | Address prefix | Next hop type | Next hop IP |
|---|---|---|---|
| `default` | `0.0.0.0/0` | VirtualAppliance | `10.20.0.10` (pan-vm-01) |
| `bypass-avd-control` | `WindowsVirtualDesktop` *(svc tag)* | Internet | — |
| `bypass-azure-cloud-eus` | `AzureCloud.EastUS` *(svc tag)* | Internet | — |
| `bypass-azure-monitor` | `AzureMonitor` *(svc tag)* | Internet | — |
| `bypass-storage-eus` | `Storage.EastUS` *(svc tag)* | Internet | — |
| `bypass-keyvault-eus` | `AzureKeyVault.EastUS` *(svc tag)* | Internet | — |
| `bypass-aad` | `AzureActiveDirectory` *(svc tag)* | Internet | — |
| `to-ERHUB` | `<ERHUB CIDR from var>` | VirtualAppliance | `10.20.0.10` |
| `to-onprem` *(per CIDR)* | `<each onprem_cidr>` | VirtualAppliance | `10.20.0.10` |

> **Why the bypasses are non-negotiable**: AVD agents register over `WindowsVirtualDesktop`
> service tag, FSLogix mounts over `Storage.EastUS`, CMK reads from `AzureKeyVault.EastUS`,
> AMA streams to `AzureMonitor`. If any of these are force-tunnelled through pan-vm-01 without an
> explicit allow rule, the corresponding service will fail with no useful client-side error.

### PE-SNET routing

Intentionally has **no UDR attached** — private endpoint traffic uses the platform default
route. Attaching a force-tunnel UDR to a PE subnet breaks PE name-resolution and outbound flows.

## Network Security Groups

Module `network-spoke` deploys these NSGs with deny-all defaults and explicit allows:

### `nsg-avd-snet`
| Priority | Name | Direction | Protocol | Src | Dst | Port | Action |
|---|---|---|---|---|---|---|---|
| 100 | `AllowVnetInbound` | Inbound | Any | VirtualNetwork | VirtualNetwork | * | Allow |
| 110 | `AllowAVDControlOut` | Outbound | TCP | * | WindowsVirtualDesktop | 443 | Allow |
| 120 | `AllowAzureCloudOut` | Outbound | TCP | * | AzureCloud.EastUS | 443 | Allow |
| 130 | `AllowStorageOut` | Outbound | TCP | * | Storage.EastUS | 445 | Allow |
| 140 | `AllowKVOut` | Outbound | TCP | * | AzureKeyVault.EastUS | 443 | Allow |
| 150 | `AllowMonitorOut` | Outbound | TCP | * | AzureMonitor | 443 | Allow |
| 160 | `AllowAADOut` | Outbound | TCP | * | AzureActiveDirectory | 443 | Allow |
| 170 | `AllowDNSOut` | Outbound | UDP | * | * | 53 | Allow |
| 4000 | `DenyAllInbound` | Inbound | Any | * | * | * | Deny |
| 4000 | `DenyAllOutbound` | Outbound | Any | * | * | * | Deny |

### `nsg-pe-snet`
| Priority | Name | Direction | Action |
|---|---|---|---|
| 100 | `AllowVnetInbound` | Inbound | Allow |
| 4000 | `DenyAllInbound` | Inbound | Deny |
| 4000 | `DenyAllOutbound` | Outbound | Deny |

(PEs accept inbound from VNET, do not originate outbound.)

### `nsg-opm-snet`
Same template as `nsg-avd-snet` minus AVD service-tag rules; allows traffic to on-prem CIDRs
only and denies internet egress.

### Hub NSGs (`nsg-fw-snet`, `nsg-mgmt-snet`, `nsg-ssrv-snet`)
- `FW-SNET`: deny inbound from internet except UDP 4501/4500 (IPsec) and TCP 443 (mgmt) **only
  from MGMT-SNET**.
- `MGMT-SNET`: allow TCP 22/443 from <your-org> corporate egress CIDRs only.
- `SSRV-SNET`: allow inbound from VNet only; deny all others.

## DNS

### Public DNS zone
- `var.avd_public_dns_zone` — **must** be a <your-org>-owned subdomain
  (e.g. `poc.eastus.azure.<your-org>.com`). The AVD workspace feed URL is published here.
- *Anti-pattern*: `poc.eus.com` (from V2 doc draft) is **not** <your-org>-owned and was flagged in
  document review. Do not use.

### Private DNS zones (created by `private-dns` module, linked to both Hub and Spoke)
- `privatelink.file.core.windows.net` — Azure Files PE
- `privatelink.vaultcore.azure.net` — Key Vault PE
- `privatelink.wvd.microsoft.com` — AVD workspace PE (if `enable_avd_private_link = true`)
- `privatelink-global.wvd.microsoft.com` — AVD global feed PE

### Custom DNS strategy

The spoke VNET `dhcp_options.dns_servers` is set to `[10.20.0.10, 168.63.129.16]` —
pan-vm-01 first, Azure-provided DNS second. Configure pan-vm-01 with conditional forwarders for:
- `file.core.windows.net` → `168.63.129.16`
- `vaultcore.azure.net` → `168.63.129.16`
- `wvd.microsoft.com` → `168.63.129.16`

…to ensure PE name resolution works even when traffic egresses the firewall.

## NAT Gateway

Attached to a small dedicated subnet in the Hub (`MGMT-SNET`) — exclusively for outbound
egress of management traffic and AVD client/portal access. Its public IP is the value to
register with M365 trusted-network L3.

```bash
terraform output -raw nat_gateway_public_ip
# Use this in M365 Admin Center → Settings → Org settings → Org-wide settings → Trusted IPs
```
