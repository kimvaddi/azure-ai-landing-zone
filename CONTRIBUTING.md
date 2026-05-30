# Contributing to Azure AI Landing Zone

Thank you for your interest in contributing! This repo is internally owned by the Cloud
Platform team but accepts contributions from any team member and external partners.

## Ground rules

1. **One concern per module.** New functionality belongs in its own `modules/<name>/` folder, not
   bolted onto an existing module. Modules must be standalone-usable.
2. **No hardcoded environment values** in modules. Everything environment-specific belongs in
   `environments/<env>/terraform.tfvars`.
3. **No secrets in code, ever.** All secrets must come from Key Vault references at apply-time.
4. **Diagnostic settings are mandatory** for every Azure resource a module creates that supports
   them. Plug them into the central LAW via the `monitoring` module.
5. **Tag every resource** using the `common_tags` map propagated from the composition root.
6. **No public IPs** unless the resource fundamentally cannot work without one (e.g. NAT GW
   public IP, Palo Alto MGMT in greenfield bring-up). Document the exception in the module README.

## Development workflow

```bash
# 1. Branch from main
git checkout -b feat/<short-description>

# 2. Install the local hooks (one-time)
pre-commit install

# 3. Make changes, then format and validate
terraform fmt -recursive
cd modules/<your-module>
terraform init -backend=false
terraform validate

# 4. For composition changes
cd environments/poc
terraform init -backend=false
terraform validate
terraform plan -var-file=../../examples/full-poc/terraform.tfvars.example -out tfplan

# 5. Commit using Conventional Commits
git commit -m "feat(network-spoke): add ipv6 dual-stack support"

# 6. Open PR — fill out the PR template, including a `terraform plan` summary
```

## Conventional Commits

We use [Conventional Commits](https://www.conventionalcommits.org/) for changelog automation.
Allowed types: `feat`, `fix`, `docs`, `refactor`, `test`, `chore`, `ci`, `perf`, `security`.

Scope SHOULD be the module name, e.g. `feat(palo-alto-nva): support PAN-OS 11.2`.

## Module conventions

Every module under `modules/` must contain:

| File | Purpose |
|---|---|
| `main.tf` | Resources |
| `variables.tf` | All inputs, each with `description`, `type`, and either `default` or no default |
| `outputs.tf` | All outputs, each with `description` |
| `versions.tf` | `terraform { required_version, required_providers }` block |
| `README.md` | Purpose, inputs, outputs, example usage, cost notes |

Naming: `kebab-case` for module folders, `snake_case` for Terraform identifiers, Azure resource
names follow naming convention `<prefix>-<env>-<region>-<role>-<nnn>` (where `<prefix>` defaults to `cto`).

## Pull-request checklist

- [ ] `terraform fmt -recursive` produces no diff
- [ ] `terraform validate` passes in every touched module
- [ ] `tflint` and `checkov` clean (CI will gate)
- [ ] Module README updated
- [ ] Variable reference (`docs/variables.md`) regenerated if inputs changed
- [ ] `CHANGELOG.md` entry added under `## [Unreleased]`
- [ ] No secrets committed (CI runs `gitleaks`)

## Reviewers

Default reviewers per area are in [`.github/CODEOWNERS`](.github/CODEOWNERS).

## Code of Conduct

This project follows the [Contributor Covenant](CODE_OF_CONDUCT.md).
