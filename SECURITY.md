# Security Policy

## Reporting a vulnerability

If you discover a security vulnerability in this repository (Terraform misconfiguration that
exposes data, leaked secrets, RBAC over-grant, missing private endpoint, etc.), **DO NOT** open
a public GitHub issue.

Instead, email **security@<your-org>.com** with:

- A description of the issue
- The module / file path affected
- Steps to reproduce
- Suggested remediation if you have one

You will receive an acknowledgement within **2 business days** and a remediation plan within
**10 business days** for high/critical findings.

## Security model

This repo encodes the <your-org> Azure POC zero-trust design:

| Control area | Enforcement |
|---|---|
| Identity | Microsoft Entra ID only — no domain controllers |
| Network egress | All traffic forced through Palo Alto NGFW (UDR `0.0.0.0/0 → pan-vm-01`) |
| Data plane | Private endpoints only — no public IPs on Storage, Key Vault, AVD app group |
| Disk encryption | Customer-managed keys via Key Vault + Disk Encryption Set + EncryptionAtHost |
| Guest hardening | Trusted Launch, Secure Boot, vTPM |
| Secrets | Azure Key Vault with PE; rotation via TF-managed expiry tags |
| Audit | Diagnostic settings on every resource → central LAW; immutable retention 90 days |
| Policy | Azure Policy assignments (see `modules/policy/`) deny public IPs, require UDR, enforce HTTPS |

## Known acceptable exceptions

| Exception | Why | Compensating control |
|---|---|---|
| NAT Gateway public IP | AVD clients must reach `*.wvd.microsoft.com` from a known IP for M365 trust | IP whitelisted at M365 trusted-network L3; firewall rules limit destinations |
| Palo Alto management public IP | Required for initial bootstrap of BYOL | Disabled post-bootstrap; remove via `palo_alto_disable_mgmt_pip = true` after day-1 |
| Bootstrap state Storage Account | Holds Terraform state | RBAC-restricted to deployment SP; key in KV; soft-delete + versioning enabled |

## Supported versions

| Version | Supported |
|---|---|
| `main` (HEAD) | ✅ |
| Tagged releases ≥ v1.0.0 | ✅ for 12 months from release |
| Pre-release / RC tags | ❌ |
