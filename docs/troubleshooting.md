# Troubleshooting

Common failure modes and fixes.

## `terraform apply` issues

### `EncryptionAtHostNotEnabled`
```
The feature 'EncryptionAtHost' is not enabled for this subscription.
```
**Fix:** Register the feature and **wait** for state = `Registered` (15+ min). Then re-apply.
```bash
az feature register --namespace Microsoft.Compute --name EncryptionAtHost
az feature show     --namespace Microsoft.Compute --name EncryptionAtHost --query properties.state
```

### `MarketplaceTermsNotAccepted` (Palo Alto)
```
Legal terms have not been accepted for this item on this subscription.
```
**Fix:**
```bash
az vm image terms accept --publisher paloaltonetworks --offer vmseries-flex --plan byol
```

### `ConflictingPeerings`
```
The remote virtual network's address space ... overlaps with ...
```
**Fix:** Confirm `hub_vnet_cidr`, `spoke_vnet_cidr`, and the ERHUB address space don't
overlap. Use `az network vnet show --query addressSpace` against all three.

### `KeyVaultAccessDenied` during apply
```
The user, group or application '...' does not have secrets get permission on key vault...
```
**Fix:** The deploying identity needs `Key Vault Secrets User` on the bootstrap KV.
```bash
SP=$(az account show --query user.name -o tsv)
az role assignment create --assignee $SP --role "Key Vault Secrets User" --scope $(terraform output -raw bootstrap_kv_id)
```

### `Cannot delete resource group ... it contains resources with purge protection`
**Fix:** Soft-deleted KVs / Storage Accounts. Purge first:
```bash
az keyvault list-deleted -o table
az keyvault purge --name <name>
```

## AVD runtime issues

### Session hosts stuck at "Unavailable"
1. Confirm UDR has bypass routes for `WindowsVirtualDesktop` and `AzureCloud.EastUS` —
   see [`networking.md`](networking.md#rt-<your-org>-POC-eus-spoke-attached-to-avd-snet-and-opm-snet).
2. On the host: open `Event Viewer → Applications and Services Logs → Microsoft → Windows →
   WindowsAzure → RDInfraAgent`. Look for connectivity errors to `*.wvd.microsoft.com`.
3. Verify the host registered to the host pool:
   ```bash
   az desktopvirtualization session-host list --host-pool-name <hp> --resource-group <rg>
   ```

### FSLogix profile fails to mount
1. On host: `Get-EventLog -LogName "Microsoft-FSLogix-Apps/Operational"` — check for `0x00000020`
   (file in use), `0x00000005` (access denied).
2. Confirm DNS:
   ```powershell
   nslookup <storage-account>.file.core.windows.net
   # Should resolve to 10.20.66.x (PE IP) — NOT a public IP.
   ```
3. Confirm Kerberos: `klist` should show a ticket for `cifs/<storage>.file.core.windows.net`.
   If empty, Entra Kerberos may not be enabled on the storage account. Re-check:
   ```bash
   az storage account show --name <sa> --query azureFilesIdentityBasedAuthentication
   # directoryServiceOptions should be "AADKERB"
   ```
4. Confirm the user has `Storage File Data SMB Share Contributor` on the share.

### Start-VM-on-Connect not working
- Verify the `Azure Virtual Desktop` enterprise app has `Desktop Virtualization Power On Off
  Contributor` role on the session host RG.
- Check Activity Log on the RG for `Microsoft.Compute/virtualMachines/start/action` events.

### Conditional Access blocks sign-in unexpectedly
- Confirm the NAT GW public IP is registered in CA "trusted locations".
- Confirm CA policy applies to the AVD enterprise app, not all apps (avoid breaking other tenants).

## Networking issues

### NSG/Policy block during deploy
```
RequestDisallowedByPolicy: Resource ... was disallowed by policy ...
```
**Fix:** Either flip `policy_enforcement_mode = "DoNotEnforce"` on first apply, OR add the failing
resource type to the policy exemption. Re-evaluate compliance after each fix:
```bash
az policy state trigger-scan --subscription <sub-id>
```

### Cannot reach session host from corp network
- Confirm peering chain Spoke ↔ Hub ↔ ERHUB ↔ ER is healthy:
  ```bash
  az network vnet peering show --vnet-name <vnet> --name <peering> --query peeringState
  # Should be "Connected"
  ```
- Confirm UDR has a `to-onprem` route per CIDR pointing at pan-vm-01.
- Run Connection Troubleshoot from the corp endpoint to the session host private IP.

### Private endpoint resolves to a public IP
- Confirm the Private DNS zone is **linked to the VNET** containing the client. `private-dns`
  module links to Hub + Spoke; if a different VNET is the client, manually link.
- Confirm there's no `A` record override in the custom DNS server (pan-vm-01).

## Cost surprises

### LAW ingestion >> estimate
Most common cause: VM Insights with `Linux` perf set or `WindowsEvent` on `Verbose`. Check:
```kusto
union withsource=TableName *
| where TimeGenerated > ago(1d)
| summarize Bytes=sum(_BilledSize) by TableName
| order by Bytes desc
```
Trim categories in `monitoring` module variables.

### NAT GW data egress >> estimate
Investigate which session host is the source:
```kusto
AzureNetworkAnalytics_CL
| where FlowDirection_s == "O" and Subnet_s == "AVD-SNET"
| summarize GB=sum(OutboundBytes_d)/1024/1024/1024 by SrcIP_s
| order by GB desc
```

## Getting help

- **Bugs:** open an issue with the [`bug_report.md`](../.github/ISSUE_TEMPLATE/bug_report.md) template.
- **Deployment failures:** use [`deployment_issue.md`](../.github/ISSUE_TEMPLATE/deployment_issue.md);
  include the full `terraform plan` and `terraform apply` log, scrubbed of subscription IDs.
- **Internal Slack:** `#cloud-platform-avd` (<your-org> internal).
