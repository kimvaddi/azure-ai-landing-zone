# Scripts

| Script | Purpose |
| --- | --- |
| `bootstrap-backend.sh` / `.ps1` | One-time: creates the Terraform state RG + storage account + bootstrap Key Vault. Writes `environments/poc/backend.hcl` and `.bootstrap.env`. |
| `register-features.sh` / `.ps1` | Registers Azure resource providers (Microsoft.DesktopVirtualization, etc.). |
| `get-avd-sp-objectid.sh` | Returns the object ID of the AVD enterprise application — needed for the `avd_enterprise_app_object_id` variable. |
| `validate-prereqs.sh` | Pre-flight sanity check before `terraform apply`. |

## Suggested order

```bash
# 1. Sign in
az login

# 2. Register providers
SUBSCRIPTION_ID=00000000-0000-0000-0000-000000000000 ./scripts/register-features.sh

# 3. Bootstrap state + secrets vault
SUBSCRIPTION_ID=00000000-0000-0000-0000-000000000000 ./scripts/bootstrap-backend.sh

# 4. Look up the AVD SP object ID and put it in your tfvars
./scripts/get-avd-sp-objectid.sh

# 5. Validate
./scripts/validate-prereqs.sh

# 6. Deploy
cd environments/poc
terraform init -backend-config=backend.hcl
terraform apply
```
