<#
.SYNOPSIS
  Registers Azure resource providers needed by this POC.
#>
[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)][string]$SubscriptionId
)

$ErrorActionPreference = "Stop"

az account set --subscription $SubscriptionId | Out-Null

$providers = @(
  "Microsoft.DesktopVirtualization",
  "Microsoft.Compute",
  "Microsoft.Network",
  "Microsoft.Storage",
  "Microsoft.KeyVault",
  "Microsoft.OperationalInsights",
  "Microsoft.OperationsManagement",
  "Microsoft.Insights",
  "Microsoft.PolicyInsights",
  "Microsoft.Authorization",
  "Microsoft.ManagedIdentity",
  "Microsoft.AAD",
  "Microsoft.Security"
)

foreach ($p in $providers) {
  Write-Host "==> Registering $p"
  az provider register --namespace $p --consent-to-permissions -o none
}

Write-Host "==> Waiting for registrations..."
foreach ($p in $providers) {
  do {
    Start-Sleep 10
    $state = az provider show -n $p --query registrationState -o tsv
    Write-Host "    $p: $state"
  } while ($state -ne "Registered")
}

Write-Host "==> All providers registered."
