terraform {
  # Backend config is passed via `terraform init -backend-config=backend.hcl`.
  # See scripts/bootstrap-backend.{sh,ps1} for how backend.hcl is generated.
  backend "azurerm" {}
}
