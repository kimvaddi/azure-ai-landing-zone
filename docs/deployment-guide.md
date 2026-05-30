# Deployment Guide

End-to-end deployment of the Azure AI Landing Zone. Assumes you have completed
[`prerequisites.md`](prerequisites.md).

## Phase 0 — Bootstrap

```bash
# Clone the repo
git clone https://github.com/<your-org>/azure-ai-landing-zone.git
cd azure-ai-landing-zone

# Run the bootstrap helper — creates state RG, Storage Account, KV, and generates backend.hcl
./scripts/bootstrap-backend.sh --location eastus

# Register required subscription features (EncryptionAtHost can take 15+ minutes)
./scripts/register-features.sh

# Verify everything is in place
./scripts/validate-prereqs.sh
```

## Phase 1 — Populate variables

```bash
cd environments/poc
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and fill in the values marked `# REQUIRED`. The minimum set is:

| Variable | Example |
|---|---|
| `subscription_id` | `xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx` |
| `tenant_id` | `yyyyyyyy-yyyy-yyyy-yyyy-yyyyyyyyyyyy` |
| `prefix` | `ailz` (≤4 chars, lowercase) |
| `location` | `eastus` |
| `avd_users_group_object_id` | `<from Phase 0>` |
| `avd_admins_group_object_id` | `<from Phase 0>` |
| `avd_enterprise_app_object_id` | `<from get-avd-sp-objectid.sh>` |
| `er_hub_vnet_id` | `/subscriptions/.../virtualNetworks/<your-er-hub-vnet>` |
| `onprem_cidrs` | `["10.0.0.0/8", "172.16.0.0/12"]` |
| `palo_alto_authcode_kv_secret_name` | `palo-alto-authcode` |
| `palo_alto_admin_password_kv_secret_name` | `palo-alto-admin-password` |
| `session_host_admin_password_kv_secret_name` | `session-host-admin-password` |
| `image_id` | `null` *(uses marketplace if null and `use_marketplace_image = true`)* |
| `alerts_email` | `cloud-platform-alerts@example.com` |

See [`variables.md`](variables.md) for the full reference (50+ optional knobs).

## Phase 2 — Pre-load secrets

The Key Vault created in Phase 0 (`kv-tfstate-ailz…`) is also where bootstrap secrets live.
Run once:

```bash
KV=$(cat ../../scripts/.bootstrap.env | grep KV_NAME | cut -d= -f2)

az keyvault secret set --vault-name $KV --name palo-alto-authcode          --value "<your-authcode>"
az keyvault secret set --vault-name $KV --name palo-alto-admin-password    --value "<strong-pw-1>"
az keyvault secret set --vault-name $KV --name session-host-admin-password --value "<strong-pw-2>"
```

## Phase 3 — Plan

```bash
terraform init -backend-config=../../backend.hcl
terraform plan -out tfplan
```

**Expected plan size:** ~110–130 resources. Review carefully with your Network + Security
reviewers. The plan must show:

- No `azurerm_public_ip` resources except the NAT GW PIP and (optionally) the Palo Alto MGMT PIP.
- Every storage / KV resource has a `azurerm_private_endpoint`.
- Every VM has `encryption_at_host_enabled = true` and a `disk_encryption_set_id`.
- Every diagnostic-capable resource has an `azurerm_monitor_diagnostic_setting`.

## Phase 4 — Apply

```bash
terraform apply tfplan
```

Typical apply time: **35–55 minutes**. The session host VM creation is the long pole
(~6 minutes per VM, sequential by default to avoid AVD agent registration races).

## Phase 5 — Post-deploy

Done by the deployer, not Terraformed (out of scope by design):

1. **Conditional Access on the AVD enterprise app**
   - Require compliant device
   - Trusted location = NAT GW public IP (`terraform output nat_gateway_public_ip`)
2. **M365 Trusted Network Location (Level 3)** — add the NAT GW public IP to the M365 admin centre.
3. **Pilot user smoke test** (see [`operations.md`](operations.md#smoke-test)).
4. **Tag the release**:
   ```bash
   cd ../..
   git tag -a v0.1.0 -m "Initial POC deployment"
   git push origin v0.1.0
   ```

## Phase 6 — Destroy (POC teardown)

```bash
cd environments/poc
terraform destroy
```

⚠️ Some resources have **soft-delete enabled** and will leave purge-protected artefacts for 90 days:

- Key Vaults (purge with `az keyvault purge` after destroy)
- Storage Accounts (versioning retained 30 days)
- Disk Encryption Sets (CMK referenced; purge KV keys separately)

Plan POC teardown timing accordingly.
