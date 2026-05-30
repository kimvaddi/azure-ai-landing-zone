#!/usr/bin/env bash
# Sanity-check that prerequisites are in place before `terraform apply`.
set -euo pipefail

ok() { echo "  ✅ $*"; }
warn() { echo "  ⚠️  $*"; }
fail() { echo "  ❌ $*"; exit 1; }

echo "==> Checking CLI tools"
command -v terraform >/dev/null || fail "terraform not found"
ok "terraform $(terraform version -json 2>/dev/null | head -1)"
command -v az >/dev/null || fail "az CLI not found"
ok "az CLI $(az version --query \"\\\"azure-cli\\\"\" -o tsv)"

echo "==> Checking azure login"
SUB="$(az account show --query id -o tsv 2>/dev/null)" || fail "Not logged in. Run 'az login'."
ok "Subscription: $SUB"

echo "==> Checking required terraform variables"
TFVARS="${TFVARS:-environments/poc/terraform.tfvars}"
if [ ! -f "$TFVARS" ]; then
  warn "$TFVARS not found — copy terraform.tfvars.example to terraform.tfvars and fill in."
else
  ok "$TFVARS exists"
  for key in subscription_id tenant_id prefix avd_users_group_object_id avd_admins_group_object_id avd_enterprise_app_object_id bootstrap_kv_id alerts_email; do
    if ! grep -E "^${key}\s*=" "$TFVARS" >/dev/null; then
      warn "  missing: $key"
    fi
  done
fi

echo "==> Checking backend config"
[ -f environments/poc/backend.hcl ] && ok "backend.hcl present" || warn "backend.hcl missing — run scripts/bootstrap-backend.sh"

echo "==> Done."
