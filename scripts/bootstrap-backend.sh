#!/usr/bin/env bash
# Bootstraps the Terraform state backend + the bootstrap Key Vault that holds
# secrets consumed by the modules (PAN-OS auth code/password, session-host
# admin password). Run ONCE per subscription before `terraform init`.
#
# Outputs:
#   environments/poc/backend.hcl       (consumed by `terraform init -backend-config=...`)
#   .bootstrap.env                     (env-var dump for later scripts)
#
# Required env vars:
#   SUBSCRIPTION_ID          — target Azure subscription
#   LOCATION                 — region (default: eastus)
#   PREFIX                   — short prefix (default: cto)
#
# Optional env vars:
#   STATE_RG_NAME            — defaults to rg-${PREFIX}-tfstate
#   STATE_SA_NAME            — defaults to st${PREFIX}tfstate$(rand)
#   STATE_CONTAINER          — defaults to tfstate
#   BOOTSTRAP_KV_NAME        — defaults to kv-${PREFIX}-bootstrap-$(rand)

set -euo pipefail

: "${SUBSCRIPTION_ID:?SUBSCRIPTION_ID is required}"
LOCATION="${LOCATION:-eastus}"
PREFIX="${PREFIX:-cto}"
RAND="$(head -c 2 /dev/urandom | xxd -p)"

STATE_RG_NAME="${STATE_RG_NAME:-rg-${PREFIX}-tfstate}"
STATE_SA_NAME="${STATE_SA_NAME:-st${PREFIX}tfstate${RAND}}"
STATE_CONTAINER="${STATE_CONTAINER:-tfstate}"
BOOTSTRAP_KV_NAME="${BOOTSTRAP_KV_NAME:-kv-${PREFIX}-bootstrap-${RAND}}"

echo "==> Subscription:        $SUBSCRIPTION_ID"
echo "==> Region:              $LOCATION"
echo "==> State RG:            $STATE_RG_NAME"
echo "==> State SA:            $STATE_SA_NAME"
echo "==> State container:     $STATE_CONTAINER"
echo "==> Bootstrap Key Vault: $BOOTSTRAP_KV_NAME"

az account set --subscription "$SUBSCRIPTION_ID"
TENANT_ID="$(az account show --query tenantId -o tsv)"

echo "==> Creating state RG"
az group create --name "$STATE_RG_NAME" --location "$LOCATION" -o none

echo "==> Creating state storage account"
az storage account create \
  --resource-group "$STATE_RG_NAME" \
  --name "$STATE_SA_NAME" \
  --sku Standard_GRS \
  --kind StorageV2 \
  --min-tls-version TLS1_2 \
  --allow-blob-public-access false \
  --https-only true \
  --location "$LOCATION" \
  -o none

echo "==> Creating state container"
az storage container create \
  --account-name "$STATE_SA_NAME" \
  --name "$STATE_CONTAINER" \
  --auth-mode login \
  -o none

echo "==> Creating bootstrap Key Vault (RBAC)"
az keyvault create \
  --name "$BOOTSTRAP_KV_NAME" \
  --resource-group "$STATE_RG_NAME" \
  --location "$LOCATION" \
  --enable-rbac-authorization true \
  --enable-purge-protection true \
  --retention-days 90 \
  -o none

BOOTSTRAP_KV_ID="$(az keyvault show --name "$BOOTSTRAP_KV_NAME" --query id -o tsv)"

echo "==> Granting Key Vault Secrets Officer to the current principal"
SIGNED_IN_OBJECT_ID="$(az ad signed-in-user show --query id -o tsv)"
az role assignment create \
  --assignee-object-id "$SIGNED_IN_OBJECT_ID" \
  --assignee-principal-type User \
  --role "Key Vault Secrets Officer" \
  --scope "$BOOTSTRAP_KV_ID" \
  -o none

cat > environments/poc/backend.hcl <<EOF
resource_group_name  = "$STATE_RG_NAME"
storage_account_name = "$STATE_SA_NAME"
container_name       = "$STATE_CONTAINER"
key                  = "poc.tfstate"
EOF

cat > .bootstrap.env <<EOF
SUBSCRIPTION_ID=$SUBSCRIPTION_ID
TENANT_ID=$TENANT_ID
LOCATION=$LOCATION
PREFIX=$PREFIX
STATE_RG_NAME=$STATE_RG_NAME
STATE_SA_NAME=$STATE_SA_NAME
STATE_CONTAINER=$STATE_CONTAINER
BOOTSTRAP_KV_NAME=$BOOTSTRAP_KV_NAME
BOOTSTRAP_KV_ID=$BOOTSTRAP_KV_ID
EOF

echo
echo "==> Done."
echo "Backend config written to environments/poc/backend.hcl"
echo "Bootstrap env       written to .bootstrap.env"
echo
echo "Next:"
echo "  1. Add the three secrets (panw-authcode, panw-admin-password, sh-admin-password):"
echo "     az keyvault secret set --vault-name $BOOTSTRAP_KV_NAME --name panw-authcode --value <code>"
echo "     az keyvault secret set --vault-name $BOOTSTRAP_KV_NAME --name panw-admin-password --value <pw>"
echo "     az keyvault secret set --vault-name $BOOTSTRAP_KV_NAME --name sh-admin-password --value <pw>"
echo "  2. cd environments/poc && terraform init -backend-config=backend.hcl"
