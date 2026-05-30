# Module: `ai-foundry`

Deploys an **Azure OpenAI** cognitive account (kind = `OpenAI`) with private endpoint,
optional CMK encryption, and a map of model deployments.

This is the **"AI" in AI Landing Zone** — the workload-tier account that AVD session-host users
consume from inside the landing zone.

> **azurerm 3.x note**: This module targets `azurerm >= 3.100, < 4.0`. The unified `AIServices`
> kind (Azure AI Services multi-service account) requires azurerm 4.x and is out of scope for
> this release. Supported `kind` values: `OpenAI`, `CognitiveServices`, `ContentSafety`.

## What it deploys

- 1× `azurerm_cognitive_account` (kind = `OpenAI` by default)
  - `public_network_access_enabled = false` by default
  - `network_acls.default_action = "Deny"` (private endpoint only)
  - `SystemAssigned` managed identity (for keyless access to AI Search / Storage)
  - Optional CMK encryption (dynamic block — requires KV key + UAI with `Crypto Service Encryption User`)
  - Custom subdomain (REQUIRED for private endpoints)
- 1× `azurerm_private_endpoint` (`account` subresource) — wire to `privatelink.openai.azure.com`,
  `privatelink.cognitiveservices.azure.com` zones
- N× `azurerm_cognitive_deployment` — one per entry in `model_deployments` map (uses azurerm
  3.x `scale {}` block, not 4.x `sku {}`)
- 1× `azurerm_monitor_diagnostic_setting` (Audit + RequestResponse + Trace + AllMetrics)

## Required inputs

- `account_name`, `location`, `resource_group_name`, `custom_subdomain_name`
- `private_endpoint_subnet_id` (set null only for dev/public access)

## Example: deploy a GPT-4o model

```hcl
module "ai_foundry" {
  source = "../../modules/ai-foundry"
  # ...
  model_deployments = {
    "gpt-4o" = {
      format     = "OpenAI"
      name       = "gpt-4o"
      version    = "2024-08-06"
      scale_type = "GlobalStandard"  # azurerm 3.x: maps to scale.type
      capacity   = 10                # thousands of TPM
    }
    "text-embed-3-large" = {
      format     = "OpenAI"
      name       = "text-embedding-3-large"
      version    = "1"
      scale_type = "Standard"
      capacity   = 30
    }
  }
}
```

## Cost (rough)

- Account: free
- Models: pay-per-token. GPT-4o ≈ $2.50/1M input tokens, $10/1M output. Embeddings ≈ $0.13/1M.
- Private endpoint: ~$8/month per PE + $0.01/GB processed
- Defender for AI Services (in `modules/defender`): ~$0.0002/1K transactions

## Required region

OpenAI models are only available in specific regions. As of late 2025: `eastus`, `eastus2`,
`swedencentral`, `westus`, `westeurope`. Check the
[model availability matrix](https://learn.microsoft.com/azure/ai-services/openai/concepts/models)
before deploying.

## Prerequisites

- Subscription must be enabled for Azure OpenAI (apply at <https://aka.ms/oai/access>).
- The principal running Terraform needs `Cognitive Services Contributor` on the RG.
- For private endpoint: the `privatelink.openai.azure.com` + `privatelink.cognitiveservices.azure.com`
  private DNS zones must exist (managed by `modules/private-dns` when prod env passes the AI zones list).
