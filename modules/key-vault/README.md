# Module: `key-vault`

A workload Key Vault for the landing zone:

- RBAC-only (no access policies)
- Purge protection on, soft delete 90 days
- Default-deny network ACL, private endpoint by default
- Disk CMK + Disk Encryption Set wired with KV Crypto Service Encryption User role
- Storage CMK key
- Diagnostic setting to LAW

> **Two vaults**: this module creates the **workload** KV. The **bootstrap** KV (which holds the
> Palo Alto auth code, PAN admin password, and session-host admin password) is created by the
> `scripts/bootstrap-backend.{sh,ps1}` script and referenced by other modules via
> `data "azurerm_key_vault"`.

## Cost

- Standard SKU: ~$0.03 per 10k operations
- Private endpoint: ~$7.30/month
- Each CMK with HSM: standard SKU keys are software-protected and ~$0.03/10k ops
