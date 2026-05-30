# Environment: `poc`

This is the **default POC composition**. It wires the core 12 modules together to deliver
the Azure AI Landing Zone described in [`docs/architecture.md`](../../docs/architecture.md).
For production posture (defender / sentinel / backup / AOAI / AI Search), see `../prod/`.

## Deploy

```bash
# 1. Bootstrap the state backend + secrets KV (one-time)
../../scripts/bootstrap-backend.sh

# 2. Init
terraform init -backend-config=backend.hcl

# 3. Populate vars
cp terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars

# 4. Plan + apply
terraform plan -out=tfplan
terraform apply tfplan
```

See [`docs/deployment-guide.md`](../../docs/deployment-guide.md) for the end-to-end runbook.
