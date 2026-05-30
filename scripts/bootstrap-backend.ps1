<#
.SYNOPSIS
  Bootstraps Terraform state backend + bootstrap Key Vault.

.DESCRIPTION
  Run ONCE per subscription before `terraform init`. Writes
  environments/poc/backend.hcl and .bootstrap.env.

.PARAMETER SubscriptionId
  Target Azure subscription (required).

.PARAMETER Location
  Azure region (default: eastus).

.PARAMETER Prefix
  Short prefix (default: cto).

.EXAMPLE
  ./scripts/bootstrap-backend.ps1 -SubscriptionId 00000000-0000-0000-0000-000000000000
#>
[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)][string]$SubscriptionId,
  [string]$Location = "eastus",
  [string]$Prefix = "cto",
  [string]$StateRgName,
  [string]$StateSaName,
  [string]$StateContainer = "tfstate",
  [string]$BootstrapKvName
)

$ErrorActionPreference = "Stop"
$rand = -join ((48..57) + (97..122) | Get-Random -Count 4 | ForEach-Object { [char]$_ })

if (-not $StateRgName)    { $StateRgName    = "rg-$Prefix-tfstate" }
if (-not $StateSaName)    { $StateSaName    = "st${Prefix}tfstate$rand" }
if (-not $BootstrapKvName){ $BootstrapKvName= "kv-$Prefix-bootstrap-$rand" }

Write-Host "==> Subscription:        $SubscriptionId"
Write-Host "==> Region:              $Location"
Write-Host "==> State RG:            $StateRgName"
Write-Host "==> State SA:            $StateSaName"
Write-Host "==> State container:     $StateContainer"
Write-Host "==> Bootstrap Key Vault: $BootstrapKvName"

az account set --subscription $SubscriptionId | Out-Null
$tenantId = az account show --query tenantId -o tsv

Write-Host "==> Creating state RG"
az group create --name $StateRgName --location $Location -o none

Write-Host "==> Creating state storage account"
az storage account create `
  --resource-group $StateRgName `
  --name $StateSaName `
  --sku Standard_GRS `
  --kind StorageV2 `
  --min-tls-version TLS1_2 `
  --allow-blob-public-access false `
  --https-only true `
  --location $Location `
  -o none

Write-Host "==> Creating state container"
az storage container create `
  --account-name $StateSaName `
  --name $StateContainer `
  --auth-mode login `
  -o none

Write-Host "==> Creating bootstrap Key Vault (RBAC)"
az keyvault create `
  --name $BootstrapKvName `
  --resource-group $StateRgName `
  --location $Location `
  --enable-rbac-authorization true `
  --enable-purge-protection true `
  --retention-days 90 `
  -o none

$bootstrapKvId = az keyvault show --name $BootstrapKvName --query id -o tsv

Write-Host "==> Granting Key Vault Secrets Officer to the current principal"
$signedInObjectId = az ad signed-in-user show --query id -o tsv
az role assignment create `
  --assignee-object-id $signedInObjectId `
  --assignee-principal-type User `
  --role "Key Vault Secrets Officer" `
  --scope $bootstrapKvId `
  -o none

@"
resource_group_name  = "$StateRgName"
storage_account_name = "$StateSaName"
container_name       = "$StateContainer"
key                  = "poc.tfstate"
"@ | Out-File -Encoding utf8 environments/poc/backend.hcl

@"
SUBSCRIPTION_ID=$SubscriptionId
TENANT_ID=$tenantId
LOCATION=$Location
PREFIX=$Prefix
STATE_RG_NAME=$StateRgName
STATE_SA_NAME=$StateSaName
STATE_CONTAINER=$StateContainer
BOOTSTRAP_KV_NAME=$BootstrapKvName
BOOTSTRAP_KV_ID=$bootstrapKvId
"@ | Out-File -Encoding utf8 .bootstrap.env

Write-Host ""
Write-Host "==> Done."
Write-Host "Backend config written to environments/poc/backend.hcl"
Write-Host "Bootstrap env       written to .bootstrap.env"
Write-Host ""
Write-Host "Next:"
Write-Host "  1. Add three secrets:"
Write-Host "     az keyvault secret set --vault-name $BootstrapKvName --name panw-authcode --value <code>"
Write-Host "     az keyvault secret set --vault-name $BootstrapKvName --name panw-admin-password --value <pw>"
Write-Host "     az keyvault secret set --vault-name $BootstrapKvName --name sh-admin-password --value <pw>"
Write-Host "  2. cd environments/poc && terraform init -backend-config=backend.hcl"
