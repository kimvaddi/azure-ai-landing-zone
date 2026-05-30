# Module: `policy`

Loads every JSON file in `definitions/` as a custom policy definition, packages them into an
**initiative (policy set)**, and assigns the initiative at the subscription scope.

Default `enforcement_mode = "DoNotEnforce"` — initial deploy runs in audit mode so existing
resources don't fail. Flip to `"Default"` after a compliance review.

## Policies shipped

| File | Effect | Purpose |
|---|---|---|
| `deny-public-ip-on-nic.json` | Deny | NICs must not have public IPs (egress goes via NGFW) |
| `require-udr-on-subnet.json` | Audit | Every workload subnet must have a route table |
| `enforce-https-on-storage.json` | Deny | Storage accounts must require HTTPS |
| `require-private-endpoint-storage.json` | Audit | Storage public access must be off |
| `enforce-encryption-at-host-vm.json` | Deny | VMs must have encryptionAtHost enabled |

## Cost

Policy itself is free; `DeployIfNotExists` policies may create resources.
