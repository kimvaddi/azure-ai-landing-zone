# Cost Estimate

Estimates for **East US**, USD, billed monthly, 730-hour utilisation unless noted. Numbers are
**indicative** — get an authoritative quote from the
[Azure Pricing Calculator](https://azure.microsoft.com/pricing/calculator/) for procurement.

## Default POC sizing (`rdsh_count = 2`)

| Component | SKU / size | Qty | Unit / month | Subtotal |
|---|---|---|---|---|
| Session host VMs | `Standard_D4s_v5` (4 vCPU, 16 GiB), Win11 multi-session | 2 | ~$140 | $280 |
| Session host OS disks | Premium SSD P10 (128 GiB) | 2 | ~$20 | $40 |
| Palo Alto VM-Series VM | `Standard_D3_v2` (4 vCPU, 14 GiB) | 1 | ~$170 | $170 |
| Palo Alto OS disk | Premium SSD P10 (60 GiB) | 1 | ~$15 | $15 |
| Palo Alto BYOL licence | (Customer brings) | 1 | $0 in Azure | $0 |
| Azure Files Premium (FSLogix) | 1 TiB provisioned, FileStorage | 1 | ~$190 | $190 |
| Azure Files transactions | Estimated 10M ops | — | included | included |
| Key Vault Standard | Standard ops | 1 | ~$3 + ops | $5 |
| Key Vault HSM keys (if Premium) | 2 keys | 2 | $1 | $2 |
| NAT Gateway | Hourly + data | 1 | $32 hrs + $45 data (avg 1 TB) | $77 |
| Public IPs (Standard) | Static | 2 | $3.65 | $7 |
| Private endpoints | Hours + data | 2 | $7.30 + data | ~$20 |
| Private DNS zones | First 25 free per sub | 4 | $0 | $0 |
| Log Analytics Workspace | PerGB2018 — 5 GiB/day @ 90-day retention | 1 | $2.76/GiB + retention | ~$420 *(see notes)* |
| Action Group + alerts | Email + 4 metric alerts | 5 | $0.10 per alert/month | $0.50 |
| Storage (TF state) | Standard LRS, ~10 GB | 1 | ~$0.20 | $0.20 |
| Compute Gallery image | First 1000 hosts × image free | 1 | included | $0 |
| **Subtotal** | | | | **~$1,226** |
| **+ Azure egress** | ~100 GB → internet (NAT GW path) | | $0.087/GB | ~$9 |
| **+ Reserved capacity (1-yr RI, ~37% off VMs)** | optional | | | (-$170) |
| **Estimated total monthly (POC, on-demand)** | | | | **≈ $1,650 – $2,100** |

> **Single biggest cost lever**: Log Analytics ingestion. 5 GiB/day across 3 VMs is conservative;
> if you enable VM Insights with all perf counters, expect 1–1.5 GiB/day **per VM**. Either trim
> categories in `var.host_pool_log_categories` or pre-buy a Commitment Tier (100 GB/day for
> ~$219/day — only worth it at large scale).

## Cost-reduction levers

| Lever | Saving | Trade-off |
|---|---|---|
| Switch FSLogix to **Standard FileStorage** (`fslogix_storage_tier = "Standard"`) | ~$140/mo | Higher latency, slower profile load |
| Reduce FSLogix quota to 512 GiB | ~$95/mo | Less profile headroom |
| Use **B-series burstable** for session hosts (e.g. `Standard_B4ms`) | ~$60/mo per VM | Throttled under sustained load — POC only |
| **Auto-shutdown** non-business hours via scaling plan | Up to 60% of VM cost | None for POC |
| Drop NAT GW (`enable_nat_gateway = false`) | ~$77/mo | Less secure egress; M365 trusted-network L3 not possible |
| **Commitment tier** LAW at 100 GB/day | ~25% LAW saving | Only economical when actually ingesting >100 GB/day |
| Reserved Instances (1-yr) on VMs | ~37% on VM compute | Locked into the sizing for a year |
| Spot VMs for session hosts | Up to 80% | Not supported by AVD (host evictions break sessions) |

## Cost-monitoring setup (recommended, out of repo)

Add to your post-deploy:

```bash
# Budget alert on the POC subscription at $2,500/month
az consumption budget create \
  --budget-name avd-poc-monthly \
  --amount 2500 \
  --time-grain Monthly \
  --start-date $(date +%Y-%m-01) \
  --end-date $(date -d "+1 year" +%Y-%m-01) \
  --notification \
      Enabled=true,Operator=GreaterThan,Threshold=80,ContactEmails=cloud-platform-alerts@<your-org>.com \
  --notification \
      Enabled=true,Operator=GreaterThan,Threshold=100,ContactEmails=cloud-platform-alerts@<your-org>.com
```

## Pricing calculator template URL

Below is a manually-crafted Azure pricing calculator link approximating the above. Open in browser
to tweak SKUs and refresh per current pricing:

<https://azure.microsoft.com/pricing/calculator/?service=virtual-machines%2Cstorage%2Ckey-vault%2Cmonitor%2Cnat-gateway%2Cvirtual-desktop>

(Calculator share links are per-session; export a saved estimate to a <your-org> shared
location after building.)

## What's NOT in this estimate

- Microsoft 365 / Windows licences for AVD users (typically already entitled via M365 E3/E5)
- Microsoft Defender for Cloud (Standard tier ~$15/VM/mo; recommended for prod)
- ExpressRoute circuit charges (consumed from ERHUB)
- DDoS Network Protection ($2,944/mo per sub, only justified for prod-grade public-facing)
- Backup vault (FSLogix profiles are the recovery unit; backup is optional)
- Azure Site Recovery (DR is out of POC scope)
