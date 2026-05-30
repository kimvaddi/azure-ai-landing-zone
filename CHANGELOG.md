# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Initial scaffold of the <your-org> AVD POC Terraform repository.
- Modules: network-hub, network-spoke, peering, palo-alto-nva, private-dns, nat-gateway,
  monitoring, key-vault, avd-storage, avd-workload, session-hosts, policy.
- POC environment composition root (`environments/poc/`).
- Bootstrap scripts for Terraform backend, feature registration, and AVD enterprise app lookup.
- GitHub Actions CI for fmt / validate / tflint / checkov / gitleaks.
- Documentation: architecture, components, networking, security, variables, deployment,
  prerequisites, cost estimate, operations, troubleshooting.

## [0.1.0] - YYYY-MM-DD
- Repository created from the V2 design document.
