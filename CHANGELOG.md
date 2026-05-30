# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2026-05-30

### Added
- Initial scaffold of the <your-org> AVD POC Terraform repository.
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
