# Module: `defender`

Enables **Microsoft Defender for Cloud** plans at the **subscription scope** and wires the
security contact. All plans are individually toggleable. **All paid plans default to `false`**
because they are subscription-scoped resources — destroying this module **disables** the plans
and removes paid protection. The composition root MUST opt in explicitly.

> **Subscription-scope gotcha**: If two Terraform states (POC and prod) manage the same
> subscription, they will fight over Defender pricing. Manage Defender from ONE state per
> subscription. The POC composition currently does NOT use this module; the prod composition does.

## What it can enable

| Plan | Default | What it does |
|---|---|---|
| Defender for Servers P2 | ❌ off | MDE integration, FIM, vuln assessment, JIT, adaptive app control |
| Defender for Storage V2 | ❌ off | Malware scanning on upload, sensitive-data discovery |
| Defender for Key Vault | ❌ off | Anomalous-access threat detection |
| Defender for Resource Manager | ❌ off | Control-plane threat detection |
| Defender CSPM | ❌ off | Agentless scanning, attack-path analysis |
| Defender for AI Services | ❌ off | Prompt-injection / data-leakage monitoring on Azure OpenAI |
| Defender for App Service | ❌ off | Off — this LZ doesn't ship App Service |
| Defender for Containers | ❌ off | Off — no AKS in scope |
| Defender for OSS DBs | ❌ off | Off — no PostgreSQL/MySQL in scope |

The **prod composition** explicitly enables: Servers P2, Storage V2, Key Vault, ARM, CSPM, AI Services,
plus MCAS and MDE/WDATP integrations.

## Cost note

Plans are billed at the **subscription level** by Microsoft, not by Terraform. Destroying this
module **disables** the plans — which removes paid protection. Review the
[Defender for Cloud pricing page](https://azure.microsoft.com/pricing/details/defender-for-cloud/)
before flipping defaults.

## Required inputs

None — all variables have safe defaults (everything off). Set `security_contact_email` to receive alerts.

## Outputs

- `enabled_plans` — map of `{ resource_type => tier }` for plans that were turned on
- `security_contact_email` — for reference

## MCSB mapping

- **DS-1 / DS-2** — Data discovery and classification (Defender for Storage)
- **IM-7** — Use only secure authentication for endpoints (Defender for Servers + MDE)
- **PV-7** — Conduct regular red-team operations (CSPM attack-path analysis)
- **GS-1** — Align roles, responsibilities and accountabilities (security contact)
