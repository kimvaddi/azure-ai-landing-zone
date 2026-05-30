# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.2.4] - 2026-05-30

### Changed — CI dependency hygiene round
- **GitHub Actions bumps** (via Dependabot, merged as PRs #1–#5):
  - `actions/checkout` v4 → v6
  - `azure/login` v2 → v3
  - `hashicorp/setup-terraform` v3 → v4
  - `terraform-linters/setup-tflint` v4 → v6
  - `actions/upload-artifact` v4 → v7
  Keeps the pipeline on actions runtimes that GitHub will still default to
  after the **Node 16/18 → Node 24 cutover on 2026-06-16**.
- **`.github/dependabot.yml`**: added an `ignore` block for
  `hashicorp/azurerm` `version-update:semver-major` on both `environments/poc`
  and `environments/prod` (previously prod was not watched at all). Major
  provider bumps will be handled as a tracked milestone instead of as a
  Dependabot drive-by — see PR #6, which was closed because Dependabot
  rewrote the lock file to `azurerm 4.x` without touching the `~> 3.x`
  constraints in every module's `versions.tf`, leaving `init` unable to
  reconcile and `prod`'s lock untouched.

### Fixed — tflint hygiene across new modules
- Added a `versions.tf` (with `required_version = ">= 1.6.0"` and the
  azurerm `>= 3.100, < 4.0` constraint, matching the rest of the repo) to
  every module that was missing one:
  `modules/ai-foundry`, `modules/ai-search`, `modules/backup`,
  `modules/defender`, `modules/flow-logs`, `modules/sentinel`.
- Removed dead `local.tags` declarations from `modules/defender/main.tf`
  and `modules/sentinel/main.tf` (flagged by
  `terraform_unused_declarations`).
- Result: tflint runs clean on `main`; CI fully green.

## [0.2.3] - 2026-05-30

### Added — hand-crafted hero architecture diagram (Microsoft Fluent design)
- **`docs/diagrams/architecture-hero.svg`**: new 1400×950 static SVG, embedded
  as the primary diagram at the top of the README **Architecture** section.
  Fluent-UI-style design with:
  - Header band carrying the **Microsoft 4-square logo** (the canonical
    `#F25022 / #7FBA00 / #00A4EF / #FFB900` four-colour mark) and the repo title.
  - Five logical zones rendered as colour-coded cards on a single canvas:
    Hub VNET, Spoke VNET, AVD Workload, AI Services, and a full-width
    Security & Operations band laid out as a six-tile pill grid (Defender,
    Sentinel, Recovery Services Vault, Log Analytics, Azure Policy, Private DNS).
  - Curved Bézier flow arrows for **Users → AVD** (HTTPS) and
    **On-prem / ExpressRoute → Hub** (gw transit), plus inline peering and
    `via PE` connectors.
  - Drop-shadow filter, rounded corners, gradient header bars, and a colour
    legend strip — same Fluent palette as the Mermaid diagrams
    (`#0078D4 / #00BCF2 / #5C2D91 / #E73C49 / #107C10 / #FFB900`).
  - Pure XML — no external dependencies, no Graphviz / Python required.
  - Honest representation: every component shown maps to a module that the
    Terraform actually deploys (no aspirational components).

### Changed
- **README**: hero SVG is now the primary diagram (rendered inline via
  `<img src="docs/diagrams/architecture-hero.svg">`). The interactive Mermaid
  diagram is preserved as the **editable source**, moved inside a collapsed
  `<details>` block so the page stays scannable while contributors can still
  edit the Mermaid live. The ASCII fallback `<details>` block is unchanged.
- **README**: corrected a stale caption that referred to "nodes in green dashes"
  — that wording was a leftover from a much earlier diagram style and no longer
  matched either the SVG or the current Mermaid diagram. Replaced with an
  accurate, plain-English `prod-only vs both compositions` legend.

## [0.2.2] - 2026-05-30

### Changed — architecture diagram refresh (Microsoft brand palette + abstract view)
- **README**: replaced the dense single-pane Mermaid diagram with a high-level
  abstract view (~10 nodes vs ~20), grouped into five logical zones — Networking,
  AVD Workload, AI Services, Security & Operations, plus external Users / On-prem.
  Applied the Microsoft Fluent / Azure brand colour palette via `classDef`:
  Azure Blue `#0078D4` (networking), Azure Cyan `#00BCF2` (compute / data),
  Microsoft Purple `#5C2D91` (AI services), Defender Red `#E73C49` (security & ops),
  with `Segoe UI` font and Fluent neutrals for external actors. The detailed
  wire-level diagram (subnets, UDRs, private DNS, diag flows) now lives in
  `docs/architecture.md`, also restyled.
- **`docs/architecture.md`**: same brand palette applied to the existing detailed
  diagram (no node changes — only theming + emoji glyphs).
- **`docs/diagrams/architecture.mmd`**: standalone source updated to match
  `docs/architecture.md` so the off-README artifact stays in lock-step.
- **README**: ASCII-art fallback retained (in collapsed `<details>`) for plain-text
  viewers; no functional change.

### Validated
- All three Mermaid sources parse cleanly with `mmdc` v11; rendered SVGs contain
  all four brand colours in the expected node classes.

## [0.2.1] - 2026-05-30

### Fixed
- **Module count**: ADR #12 and the dependency-graph listing both said "17 modules" but
  there are 18 (the `flow-logs` module was omitted from the count). Corrected in
  `docs/architecture.md`. The CHANGELOG `[0.2.0]` entry below is kept as-shipped for
  historical accuracy — only this `[0.2.1]` block reflects the corrected count.

### Changed — documentation scrub (generic / placeholder naming)
- **README**: rewrote both Mermaid and ASCII architecture diagrams to reflect prod
  composition (adds AOAI / Search / Defender / Sentinel / RSV as prod-only nodes), shows
  both POC and prod CIDRs, removes leftover customer-specific NVA/hub names. Module count
  fixed to 18. Quick-start clone URL uses `<your-org>/azure-ai-landing-zone`.
- **`docs/architecture.md`**: Mermaid now renders all 18 modules (added Private DNS and
  NSG Flow Logs as nodes). Dropped aspirational "Jumpbox" label from SSRV-SNET.
- **`docs/diagrams/architecture.mmd`**: replaced with the prod-aware version. Stale
  `architecture.svg` and `architecture.png` renderings deleted (they contained
  pre-sanitization customer-specific identifiers baked into the binary).
- **All docs and module READMEs**: replaced placeholder org/customer naming
  with generic strings (`<your-org>`, `<your-er-hub-vnet>`, "the NVA" / "the
  ER hub" labels; AVD-prefixed group names normalized to `AVD-Users` /
  `AVD-Admins`).
- **Module defaults that emit into Azure resources**: `modules/policy` baseline initiative
  renamed `azure-ai-lz-baseline` (display name + assignment + metadata category); workspace
  / desktop display names changed to "AVD Workspace" / "AVD Desktop". Existing deployments
  using defaults will see an in-place update on next `terraform apply` (non-destructive).
- **`LICENSE`**: copyright holder set to `<your-organization>` placeholder.
- **`.github/CODEOWNERS`** and **`.github/ISSUE_TEMPLATE/config.yml`**: all org handles
  switched to `<your-org>` placeholder.

## [0.2.0] - 2026-06-15

### Changed — production-grade AI landing zone reframing
- Reframed the repo from "AVD POC" into a **production-grade Azure AI Landing Zone** with two
  shipping compositions: `environments/poc/` (first-deployment / demo posture, unchanged)
  and `environments/prod/` (new — see below).
- Top-level README rewritten: dropped invented use-cases (workshop / lunch-and-learn /
  end-to-end learning fixture), added evidence-based primary and secondary use-cases sourced
  directly from the design ADRs, added when-NOT-to-use section, added two-composition table.
- `docs/architecture.md` regeneralised: removed internal-doc pinning, refreshed the module
  dependency graph to include all 17 modules (now includes defender / sentinel / backup /
  ai-foundry / ai-search), added AI inference + RAG flow, refreshed data residency and DR
  tables, refreshed "out of scope" section.
- `docs/assumptions.md`: section 6 (PANW) updated with marketplace-agreement cross-state
  guidance + pointer to firewall-recommendations.md; sections 8.3 and 8.5
  (Sentinel / Defender) updated to reflect prod-composition defaults; section 10 (out of scope)
  rewritten as "out of scope for POC composition" with pointers to where prod covers each gap;
  new section 11 added — full POC→prod overrides table.
- `modules/palo-alto-nva/README.md`: added cross-state risk warning on the marketplace
  agreement and an explicit "HA not in this module" callout.

### Added — modules
- `modules/defender` — Microsoft Defender for Cloud plan enablement (Servers P2, Storage, KV,
  ARM, App Service, Containers, CSPM, open-source DBs, AI Services) + security contact +
  optional auto-provisioning + MCAS / WDATP integration. All plan toggles default to `false`
  (subscription-scoped paid resources — explicit opt-in at the composition layer).
- `modules/sentinel` — Microsoft Sentinel onboarding via the modern
  `azurerm_sentinel_log_analytics_workspace_onboarding` resource, plus MDE / Entra ID /
  Defender for Cloud / Threat Intelligence data connectors, Fusion ML rule, and a Defender
  for Cloud → Sentinel incident-creation rule.
- `modules/backup` — Recovery Services Vault (GeoRedundant, Unlocked immutability, CMK-ready)
  + VM backup policy (daily + weekly + monthly) + Azure Files backup policy + protected_vm
  loop over a list of VM resource IDs + diagnostic settings.
- `modules/ai-foundry` — Azure OpenAI / Cognitive account (kind = `OpenAI` /
  `CognitiveServices` / `ContentSafety`; the unified `AIServices` kind requires azurerm 4.x
  and is intentionally rejected by the kind validator) + custom subdomain + system-assigned
  MI + private endpoint + private DNS zone wiring + CMK option + diagnostic settings + map
  of model deployments using the 3.x `scale { type, capacity }` schema.
- `modules/ai-search` — Azure AI Search (basic → standard3 → storage_optimized SKUs) +
  system-assigned MI + private endpoint + private DNS zone wiring + diagnostic settings +
  AAD-only auth option + semantic ranker toggle.

### Added — environments/prod composition
- `environments/prod/` — full production-grade composition root, 21 KB main.tf.
  - Inherits the POC topology (hub + spoke + PANW + peering + NAT GW + AVD + FSLogix + KV +
    CMK + Policy + Flow Logs) but moves CIDR to `10.20.0.0/16` so prod can coexist with POC
    in the same tenant peered to the same ER hub.
  - Adds defender (sub-scope plans on by default), sentinel (4 connectors + 2 rules), backup
    (RSV + VM protection + FSLogix file-share registration), ai-foundry (PE-only, AAD-only,
    `gpt-4o` + `text-embedding-3-large` deployments), ai-search (PE-only, AAD-only, 3
    replicas).
  - Hardcodes `enable_security_insights = false` on the monitoring module so the new sentinel
    module owns the modern onboarding (prevents dual-write to the legacy onboardingStates
    resource).
  - Passes an explicit `zones` list to the private-dns module (4 POC defaults + 3 AI
    privatelink zones — `privatelink.openai.azure.com`,
    `privatelink.cognitiveservices.azure.com`, `privatelink.search.windows.net`) — does NOT
    mutate the module defaults (POC backward compat).
  - Wires the AOAI system-assigned MI with `Search Index Data Reader` on AI Search via
    `azurerm_role_assignment.aoai_to_search` — enables keyless on-your-data / RAG flows
    out of the box.
  - Wires FSLogix file-share backup with the correct RBAC sequence: vault MI gets
    `Storage Account Backup Contributor` on the FSLogix SA → `time_sleep` 60 s for RBAC
    propagation → `azurerm_backup_container_storage_account` registers the SA →
    `azurerm_backup_protected_file_share` protects the share.
  - `providers.tf` adds conservative `recovery_service` and `cognitive_account` features:
    `vm_backup_stop_protection_and_retain_data_on_destroy = true`,
    `purge_protected_items_from_vault_on_destroy = false`,
    cognitive `purge_soft_delete_on_destroy = false`. See `docs/teardown.md` for the
    "to actually destroy, flip these THEN apply THEN destroy" ritual.
  - `variables.tf` provides production-posture defaults: `policy_enforcement_mode = "Default"`,
    `law_retention_days = 365`, `law_daily_quota_gb = -1`, `key_vault_sku_name = "premium"`,
    `rdsh_count = 4` across zones `["1","2","3"]`, defender plans (Servers P2 / Storage /
    KV / ARM / CSPM / AI Services / WDATP integration) all default to `true`,
    `ai_foundry_local_auth_enabled = false`, `ai_search_local_authentication_enabled = false`.
  - `outputs.tf` exposes 14 outputs (network IDs, LAW ID, FSLogix UNC, AVD IDs, RSV ID,
    AI Foundry endpoint + ID + model deployment IDs, AI Search endpoint + ID).
  - `README.md` fully rewritten (was a 10-line stub) covering the delta-from-POC table,
    quick-start, minimum tfvars, ~$3,070/mo fixed-cost estimate, and teardown pointer.

### Added — docs
- `docs/firewall-recommendations.md` — explains why PANW HA is intentionally **not** in
  scope, recommends Azure Firewall Premium for true active/active HA, documents alternative
  Options B (BYOL PANW HA, customer-owned) and C (vendor-managed NVA). Includes a
  "contribution guard" — the repo will not accept a PR that adds an `ha_mode = true` toggle
  to the panw module without addressing session-sync end-to-end.
- `docs/teardown.md` — soft-delete cheatsheet (KV 90 d, Cognitive 48 h, RSV 14 d), backup
  vault destroy ritual, subscription-scope persistence list (marketplace agreement,
  Defender plans, Sentinel onboarding), recommended destroy order, restore commands for
  each soft-deleted resource type.
- `docs/ai-workloads.md` — DNS resolution check, Azure OpenAI consumption samples in Python
  / PowerShell / .NET with AAD-only auth, AI Search Python sample, end-to-end "on your data"
  RAG pattern that uses the pre-wired AOAI → AI Search role assignment, KQL diagnostic
  queries, 5 common gotchas (region capacity, model version pinning, semantic ranker tier,
  PE DNS resolution, RAG indexer permissions).

### Removed
- Removed all AWS references from the repo (sweep across README, docs, comments).
- Dropped invented "workshop / lunch-and-learn / 2-3 hours / production-style POC"
  framing from README (was not in the ADRs).

### Migration notes
- POC composition is **unchanged on the wire** — existing POC states will plan-clean against
  this release.
- `private-dns` module defaults are unchanged (4 POC zones). Prod opts in to the AI zones via
  explicit `zones` variable.
- If you are deploying both POC and prod into the same subscription, set
  `palo_alto_accept_marketplace_agreement = false` in whichever composition you apply
  second. The marketplace agreement is sub-scope and must only be owned by one state.

## [0.1.0] - 2026-05-30

### Added
- Initial scaffold of the AVD POC Terraform repository.
- Modules: network-hub, network-spoke, peering, palo-alto-nva, private-dns, nat-gateway,
  monitoring, key-vault, avd-storage, avd-workload, session-hosts, policy, flow-logs.
- POC environment composition root (`environments/poc/`) — 136-resource plan-clean against live Azure.
- Bootstrap scripts for Terraform backend, feature registration, and AVD enterprise app lookup.
- GitHub Actions CI: terraform-validate, terraform-plan, terraform-apply.
- Documentation set: architecture, components, networking, security, variables, deployment,
  prerequisites, cost estimate, operations, troubleshooting, assumptions.
- Rendered architecture diagram (Mermaid + SVG).
- Microsoft Cloud Security Benchmark (MCSB) policy initiative assignment + custom AVD baseline policies.
- Customer-managed keys (CMK) for OS disks and FSLogix storage.
- Diagnostic settings and VM Insights wired across every resource; toggleable via bool inputs.
- Community-health files: README, LICENSE (MIT), CONTRIBUTING, CODE_OF_CONDUCT, SECURITY, SUPPORT,
  CODEOWNERS, dependabot.yml, ISSUE_TEMPLATE (bug/feature/deployment + config.yml), PR template.

### Security
- Genericized customer PII (org name, emails, reviewer names, CIDR, resource prefixes, ER hub name)
  in both working tree and git history. Repo is publishable as a generic reference template.
