# flow-logs

Enables [NSG Flow Logs v2](https://learn.microsoft.com/azure/network-watcher/nsg-flow-logs-overview)
on one or more NSGs, with optional [Traffic Analytics](https://learn.microsoft.com/azure/network-watcher/traffic-analytics)
into a Log Analytics workspace.

Closes **MCSB LT-4** ("Enable network logging for security investigation").

## What it creates

| Resource | Why |
|---|---|
| `azurerm_storage_account` (1) | Dedicated `StorageV2 / Standard_LRS` account holding raw flow log records — TLS 1.2, infra-encryption ON, no public blob, 7-day blob soft-delete |
| `azurerm_network_watcher_flow_log` (per NSG) | v2 records, 30-day retention by default, Traffic Analytics every 10 min |

> ℹ️ The flow log storage account intentionally keeps `shared_access_key_enabled` enabled because the Network Watcher service writes flow log records via Storage Account Key. There is no Entra-auth alternative for flow logs today.

## Usage

```hcl
module "flow_logs" {
  source               = "../../modules/flow-logs"
  location             = "eastus"
  resource_group_name  = "rg-<your-org>-POC-eus-mon"
  storage_account_name = "stmdrpoceusflow1234"
  nsg_ids = {
    avd-spoke = module.network_spoke.nsg_ids.avd
    opm-spoke = module.network_spoke.nsg_ids.opm
    pe-spoke  = module.network_spoke.nsg_ids.pe
    fw-hub    = module.network_hub.nsg_ids.fw
    mgmt-hub  = module.network_hub.nsg_ids.mgmt
    ssrv-hub  = module.network_hub.nsg_ids.ssrv
  }
  log_analytics_workspace_id          = module.monitoring.workspace_id
  log_analytics_workspace_customer_id = module.monitoring.workspace_customer_id
  common_tags                         = local.common_tags
}
```

## Network Watcher discovery

Azure auto-creates a Network Watcher named `NetworkWatcher_<region>` in resource
group `NetworkWatcherRG` the first time a VNet is created in a region. This module
looks it up via `data "azurerm_network_watcher"`. If your org has disabled the
default, supply your own via `network_watcher_name` + `network_watcher_resource_group_name`.
