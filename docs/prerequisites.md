# Prerequisites

Complete this checklist **before** running `terraform apply`. Steps marked 🛑 will fail the deploy
late and slowly if skipped — knock them out at the start.

> 📋 **Companion doc:** [`assumptions.md`](assumptions.md) lists the 30+ design decisions
> baked into the defaults (Entra-join only, no AD DS, single NVA, audit-mode policy, etc).
> Read it alongside this one — overriding an assumption before plan is much cheaper than after apply.

## 1. Identity & access

- [ ] You have an **Owner** RBAC role assignment on the target POC subscription.
      *Why:* the deployment creates RBAC role assignments, Disk Encryption Sets, and policy assignments
      which require Owner (User Access Administrator + Contributor).
- [ ] The identity you run `terraform apply` as has **MFA disabled or app-password configured**.
      Many AVD-related AAD operations fail with interactive MFA. Use a workload identity / SP.
- [ ] You have created two Entra ID security groups and captured their **object IDs**:
  | Purpose | Suggested name | Variable |
  |---|---|---|
  | AVD end-users | `AVD-POC-Users` | `avd_users_group_object_id` |
  | AVD admins | `AVD-POC-Admins` | `avd_admins_group_object_id` |

  ```bash
  az ad group create --display-name AVD-POC-Users  --mail-nickname avd-poc-users
  az ad group create --display-name AVD-POC-Admins --mail-nickname avd-poc-admins
  az ad group show --group AVD-POC-Users  --query id -o tsv
  ```

- [ ] You have looked up the **Object ID of the "Azure Virtual Desktop" enterprise app** in your tenant:
  ```bash
  ./scripts/get-avd-sp-objectid.sh
  # or: az ad sp show --id 9cdead84-a844-4324-93f2-b2e6bb768d07 --query id -o tsv
  ```

## 2. Subscription features & providers 🛑

`scripts/register-features.sh` does this for you. Or run manually:

```bash
az feature register --namespace Microsoft.Compute --name EncryptionAtHost
# wait until State == Registered (can take 15+ minutes)
az feature show     --namespace Microsoft.Compute --name EncryptionAtHost --query properties.state

for p in Microsoft.DesktopVirtualization Microsoft.Compute Microsoft.Network \
         Microsoft.Storage Microsoft.KeyVault Microsoft.OperationalInsights \
         Microsoft.Insights Microsoft.PolicyInsights Microsoft.ManagedIdentity; do
  az provider register --namespace $p
done
```

## 3. Networking inputs from the <your-org> Networking team

- [ ] Confirm the CIDR block `10.20.0.0/16` (or your allocation) is reserved for the POC and
      will not collide with on-prem or other Azure subscriptions.
- [ ] Capture the **ERHUB ER hub VNET resource ID** for peering:
  ```bash
  az network vnet show --name ERHUB --resource-group <its-rg> --query id -o tsv
  ```
- [ ] Confirm the **on-prem CIDR list** that should route via pan-vm-01.
- [ ] Confirm the **public DNS zone** for the AVD workspace feed — **must be a <your-org>-owned
      domain**, e.g. `poc.eastus.azure.<your-org>.com`. *Do NOT use `poc.eus.com`* (not <your-org>-owned).

## 4. Palo Alto VM-Series prerequisites

- [ ] **BYOL auth code** purchased and available from the Palo Alto support portal.
- [ ] Marketplace terms accepted for the Palo Alto VM-Series image:
  ```bash
  az vm image terms accept --publisher paloaltonetworks \
    --offer vmseries-flex --plan byol
  ```
- [ ] Admin password defined (16+ chars, complexity rules per Palo Alto). Store in the KV created
      by `scripts/bootstrap-backend.sh` under secret name `palo-alto-admin-password`.

## 5. Custom AVD image (optional but recommended)

If you want a hardened custom image (recommended over marketplace), run the upstream avdaccelerator
custom-image build **first**:

```bash
git clone https://github.com/Azure/avdaccelerator.git ../avdaccelerator-upstream
cd ../avdaccelerator-upstream/workload/terraform/customimage
# populate terraform.tfvars per upstream readme
terraform init && terraform apply
```

Capture the resulting image's **resource ID** for the `image_id` variable. If you skip this, set
`use_marketplace_image = true` and the session-hosts module will use Win11 23H2 multi-session + M365.

## 6. Terraform backend 🛑

`scripts/bootstrap-backend.sh` creates a dedicated RG, Storage Account (versioning + soft-delete),
container, and Key Vault for state. **Do this once per environment**, then commit the generated
`backend.hcl` (it contains no secrets — only resource names).

```bash
./scripts/bootstrap-backend.sh \
  --location eastus \
  --rg-name rg-tfstate-avd-poc \
  --sa-prefix tfstateavdpoc \
  --kv-prefix kv-tfstate-avdpoc
```

## 7. Tooling versions

| Tool | Minimum | Tested with |
|---|---|---|
| Terraform CLI | 1.6.0 | 1.9.x |
| Azure CLI | 2.55.0 | 2.62.x |
| azurerm provider | 3.100 | 3.110.x |
| azuread provider | 2.50 | 2.53.x |
| pre-commit | 3.6 | 3.7.x (optional, contributors only) |
| tflint | 0.51 | 0.52.x (optional, contributors only) |
| checkov | 3.2 | 3.2.x (optional, contributors only) |

## 8. Pre-flight script

Run this and fix anything it complains about:

```bash
./scripts/validate-prereqs.sh
```

When all sections are ✅, proceed to [`deployment-guide.md`](deployment-guide.md).
