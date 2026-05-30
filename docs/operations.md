# Operations Runbook

Day-2 operations for the deployed <your-org> AVD POC environment.

## Smoke test (run after every deploy)

1. **Network**
   ```bash
   # From a jumpbox in SSRV-SNET:
   az network watcher test-connectivity --source-resource <session-host-vm-id> \
     --dest-address pan-vm-01.internal --dest-port 443
   ```
2. **AVD agent registration**
   - In Azure Portal → Azure Virtual Desktop → Host pools → `vdpool-eastus-mcpc` → Session hosts
   - Status should be **Available** for each VM within 10 min of `terraform apply` completing.
3. **FSLogix mount**
   - RDP to a session host via the AVD client.
   - Run `whoami /upn` then `Get-Volume` — expect a profile disk mounted as `O:` or `Q:`.
4. **CMK** — confirm disk encryption:
   ```bash
   az vm encryption show --name vm-mcpc-avd-001 --resource-group rg-<your-org>-POC-eus-avd
   ```
5. **Private endpoint name resolution**
   - On a session host: `nslookup mcpcstoragefslogix.file.core.windows.net`
   - Expect a `10.20.66.x` IP from PE-SNET.

## Common day-2 tasks

### Add a session host

```bash
cd environments/poc
# bump rdsh_count
$EDITOR terraform.tfvars     # rdsh_count = 3
terraform plan -out tfplan
terraform apply tfplan
```

### Rotate session host local admin password

```bash
az keyvault secret set --vault-name <bootstrap-kv> \
  --name session-host-admin-password --value "<new-pw>"
# Then re-run terraform apply to propagate via VM extension restart
terraform apply -replace=module.session_hosts.azurerm_virtual_machine_extension.aad_login[0]
```

### Refresh the golden image

```bash
# Run upstream avdaccelerator customimage to produce a new gallery version
# Update image_id in terraform.tfvars
terraform plan -out tfplan
# Apply will REPLACE session hosts — schedule outside business hours
terraform apply tfplan
```

### Scale FSLogix share

```bash
# Raise quota to 2 TiB
$EDITOR terraform.tfvars     # fslogix_quota_gb = 2048
terraform apply
```

### Patch Palo Alto (PAN-OS upgrade)

Out of Terraform scope — perform via Panorama or the Palo Alto web UI on pan-vm-01 MGMT IP.
After PAN-OS upgrade, run:

```bash
terraform plan
# expect 0 changes; if drift detected, investigate before applying
```

### Disable Palo Alto management public IP (post-bootstrap)

```bash
$EDITOR terraform.tfvars     # palo_alto_disable_mgmt_pip = true
terraform apply
```

## Monitoring queries (KQL)

Run in the central LAW.

### AVD connection failures (last 24h)
```kusto
WVDConnections
| where TimeGenerated > ago(24h)
| where State == "Failed"
| project TimeGenerated, UserName, SessionHostName, ErrorMessage = Error
| order by TimeGenerated desc
```

### Session host CPU > 80% (last hour)
```kusto
Perf
| where TimeGenerated > ago(1h)
| where ObjectName == "Processor" and CounterName == "% Processor Time"
| where InstanceName == "_Total"
| where CounterValue > 80
| summarize avg(CounterValue) by Computer, bin(TimeGenerated, 5m)
| render timechart
```

### FSLogix profile mount failures
```kusto
WVDErrors
| where ServiceError == false
| where Message contains "FSLogix" or Message contains "profile"
| project TimeGenerated, UserName, SessionHostName, Message
```

### Top NSG denies
```kusto
AzureNetworkAnalytics_CL
| where FlowStatus_s == "D"     // denied
| summarize Hits=count() by SrcIP_s, DestIP_s, DestPort_d, NSGList_s
| top 50 by Hits
```

## Alert response

| Alert | Likely cause | First steps |
|---|---|---|
| Session host CPU > 90% | Runaway user process | RDP via AVD; check Task Manager; consider scaling out |
| FSLogix mount fail | Storage PE DNS issue | Check `nslookup` on host; verify Private DNS zone link |
| KV throttle | Too many CMK reads | Check `KeyVault` table in LAW for `OperationName` counts |
| Disk < 10% free | Profile bloat / temp files | `cleanmgr.exe` on host; review FSLogix exclusions |
| NSG flow log surge | Possible reconnaissance | Pivot to `AzureNetworkAnalytics_CL` by `SrcIP_s` |

## Backup & DR

- **FSLogix profiles**: Storage Account soft-delete (14 d) + share snapshots. To restore a single
  user's profile:
  ```bash
  az storage share snapshot --account-name <sa> --name fslogix
  ```
- **VM disks**: Not backed up by default. POC assumption is that VMs are cattle. To add backup:
  attach a Recovery Services Vault and enable Azure Backup (out of repo).
- **Key Vault**: Soft-deleted 90 days, purge-protected. Recover:
  `az keyvault recover --name <kv>`.
- **Terraform state**: Versioned blobs in bootstrap Storage Account. Restore an older version
  via portal or `az storage blob restore`.

## Decommissioning

```bash
cd environments/poc
terraform destroy
```

After destroy:

```bash
# Purge soft-deleted KVs (90-day default would otherwise block re-create)
az keyvault list-deleted -o table
az keyvault purge --name <name>

# Purge soft-deleted disk encryption set (rare)
# Delete bootstrap RG last (it holds state)
az group delete --name rg-tfstate-avd-poc --yes --no-wait
```

## Upgrade path

To promote this POC to **dev** or **prod**:

1. Create `environments/dev/` from a copy of `environments/poc/` with `prefix = "mcdv"`, larger
   CIDRs, multi-region, ZRS storage, Defender for Cloud enabled.
2. Switch `policy_enforcement_mode` from `DoNotEnforce` to `Default`.
3. Enable `enable_security_insights = true` (Sentinel).
4. Enable Reserved Instances for VMs.
5. Configure ER circuit failover, Azure Site Recovery to a paired region.
