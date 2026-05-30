# Module: `ai-search`

Deploys an **Azure AI Search** service with private endpoint, SystemAssigned MI, semantic ranker
(free tier), and diagnostic settings.

Used in this landing zone for **RAG patterns** — typically:

1. Documents land in an FSLogix-adjacent storage account (or a dedicated one).
2. AI Search indexes them (SystemAssigned MI + `Storage Blob Data Reader`).
3. AI Foundry (Azure OpenAI) queries the index via the "on-your-data" pattern over private link.

## What it deploys

- 1× `azurerm_search_service`
  - `sku = standard` (smallest tier supporting PEs)
  - `public_network_access_enabled = false` by default
  - `SystemAssigned` managed identity
  - `semantic_search_sku = free` (50 queries/month free; bump to `standard` if exceeded)
- 1× `azurerm_private_endpoint` (`searchService` subresource) → `privatelink.search.windows.net`
- 1× `azurerm_monitor_diagnostic_setting` (OperationLogs + AllMetrics)

## Required inputs

- `name`, `location`, `resource_group_name`

## Cost

- `basic`: ~$75/month (does NOT support private endpoints — don't use for prod)
- `standard` (S1, default): ~$250/month per replica × partition
- `standard2`: ~$1,000/month per replica × partition
- Semantic ranker `standard`: ~$500/month (free tier covers 50 queries/month)

## Private endpoint sizing note

Search PEs are billed at ~$8/month + $0.01/GB processed — typically <$10/month total even for a
busy RAG workload.

## Prerequisites

- The `privatelink.search.windows.net` private DNS zone must exist (managed by `modules/private-dns`).
- The principal running Terraform needs `Search Service Contributor` on the RG.
