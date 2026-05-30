#!/usr/bin/env bash
# Registers the resource providers + features needed by this POC.
set -euo pipefail

: "${SUBSCRIPTION_ID:?SUBSCRIPTION_ID is required}"

az account set --subscription "$SUBSCRIPTION_ID"

PROVIDERS=(
  Microsoft.DesktopVirtualization
  Microsoft.Compute
  Microsoft.Network
  Microsoft.Storage
  Microsoft.KeyVault
  Microsoft.OperationalInsights
  Microsoft.OperationsManagement
  Microsoft.Insights
  Microsoft.PolicyInsights
  Microsoft.Authorization
  Microsoft.ManagedIdentity
  Microsoft.AAD
  Microsoft.Security
)

for p in "${PROVIDERS[@]}"; do
  echo "==> Registering $p"
  az provider register --namespace "$p" --consent-to-permissions -o none || true
done

echo "==> Waiting for registrations to complete (this can take a few minutes)..."
for p in "${PROVIDERS[@]}"; do
  while [ "$(az provider show -n "$p" --query registrationState -o tsv)" != "Registered" ]; do
    sleep 10
    echo "    $p: $(az provider show -n "$p" --query registrationState -o tsv)"
  done
  echo "    $p: Registered"
done

echo "==> All providers registered."
