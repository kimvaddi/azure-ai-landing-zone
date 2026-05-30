#!/usr/bin/env bash
# Look up the object ID of the well-known 'Azure Virtual Desktop' enterprise app
# in your tenant. You need this to pass as `avd_enterprise_app_object_id` —
# the AVD service uses it to start/stop session-host VMs for scaling plans.
set -euo pipefail

# Known appId of the AVD service principal — this is stable across all tenants.
AVD_APP_ID="9cdead84-a844-4324-93f2-b2e6bb768d07"

az ad sp show --id "$AVD_APP_ID" --query id -o tsv 2>/dev/null || {
  echo "AVD service principal not yet present in your tenant."
  echo "Creating it…"
  az ad sp create --id "$AVD_APP_ID" --query id -o tsv
}
