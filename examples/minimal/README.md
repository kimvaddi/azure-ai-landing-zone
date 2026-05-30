# Minimal Example

The smallest possible composition that uses this repo. It deploys **only**:

- One Log Analytics workspace
- One spoke VNET with 3 subnets (no UDR / no NVA / no NSG flow logs)

Use this when you want to validate the modules compile, or as a starting
point for a "just give me a network" deployment.

## Deploy

```bash
terraform init
terraform apply -var='subscription_id=...' -var='tenant_id=...' -var='alerts_email=...'
```

> **Production deployments:** use [`environments/poc/`](../../environments/poc/)
> instead — it wires the full landing zone.
