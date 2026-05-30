# Module: `monitoring`

Centralised observability for the landing zone:

- Log Analytics Workspace (PerGB2018, 90d retention, configurable daily cap)
- AVD Insights solution (workbooks for host pool, session hosts, FSLogix)
- Change Tracking solution
- Optional Microsoft Sentinel (`enable_security_insights = true`)
- Data Collection Rule for AMA → perf counters + critical event logs
- Action group (email)
- Sample VM CPU > 85% alert per session host

Every other module accepts `log_analytics_workspace_id` and wires a `azurerm_monitor_diagnostic_setting`.

## Cost

- LAW PerGB2018: $2.76/GiB ingested + $0.12/GiB/month retention beyond 31 days
- AVD Insights / Change Tracking: free solution, billed on ingestion
- Sentinel: +$2/GiB on top of LAW
- Action group: free for email
