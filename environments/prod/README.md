# Environment: `prod`

Reserved for the **production promotion** of the POC composition. Currently empty.

For prod, you should additionally:

- Set `policy_enforcement_mode = "Default"`
- Set `enable_sentinel = true`
- Multi-zone session hosts (`zones = ["1","2","3"]`)
- Increase `rdsh_count` and use the scaling plan
- Increase `fslogix_share_quota_gib` based on actual user profile sizes
- Enable NSG flow logs (`enable_nsg_flow_logs = true`) — requires a Network Watcher and a flow-logs storage account
- Consider HA Palo Alto pair (two `palo-alto-nva` instances behind an Azure Load Balancer)
