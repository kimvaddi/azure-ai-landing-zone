# Module: `sentinel`

Onboards **Microsoft Sentinel** onto an existing Log Analytics Workspace and wires the standard
data connectors + a starter set of analytic rules.

## What it enables (by default)

- Sentinel onboarding on the supplied LAW
- **Data connectors**: MDE, Entra ID (sign-in + audit), Defender for Cloud alerts
- **Fusion rule** — ML-driven multi-stage attack detection (free)
- **Defender for Cloud → Sentinel incident** rule (High/Med/Low severities)

Off by default but available via toggle:

- Threat Intelligence Platforms (TAXII) connector — you still need a TAXII feed config

## Cost note

Sentinel is billed per-GB ingested into the LAW (separate line item from LAW analytics charges).
At default POC sizing (~5 GB/day ingest) expect **~$60-100/month** of incremental Sentinel cost
on top of the LAW. See [pricing](https://azure.microsoft.com/pricing/details/microsoft-sentinel/).

You can cap exposure with `daily_quota_gb` on the LAW (set by the `monitoring` module).

## Required inputs

- `log_analytics_workspace_id` — the LAW to onboard

## Outputs

- `workspace_id` — confirms onboarding target
- `connectors_enabled` — which connectors are on

## Prerequisites

- The LAW must already exist (deploy `modules/monitoring` first).
- Entra ID connector requires **Microsoft Entra ID P2**.
- MDE connector requires an **M365 E5** or standalone **MDE** licence in the tenant.
- The principal running Terraform needs **Microsoft Sentinel Contributor** (or higher) on the LAW's RG.
