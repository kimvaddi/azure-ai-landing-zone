# Consuming the AI services from this landing zone

The **`environments/prod/`** composition provisions:

- **Azure OpenAI** (kind = `OpenAI` Cognitive Account) — `module.ai_foundry`
- **Azure AI Search** (Standard tier) — `module.ai_search`

Both are **private-endpoint-only** (`public_network_access_enabled = false`),
both use **AAD-only auth** (`local_auth_enabled = false`), and both have
their MIs cross-wired (AOAI → AI Search) for keyless "on-your-data" / RAG
flows.

This document explains how to consume them from inside the LZ.

---

## What's deployed (defaults)

| Resource | Default | How to change |
|---|---|---|
| AOAI account name | `cto-prod-eus-aoai` | `local.aoai_name` in `environments/prod/main.tf` |
| AOAI custom subdomain | `cto-prod-eus-aoai-<random4>` | `local.aoai_subdomain` |
| AOAI endpoint | `https://<subdomain>.openai.azure.com` | derived |
| AOAI API auth | **AAD only** (no key) | `ai_foundry_local_auth_enabled = true` to allow keys |
| Default model deployments | `gpt-4o` (30k TPM) + `text-embedding-3-large` (30k TPM) | `var.model_deployments` |
| AI Search name | `cto-prod-eus-srch-<random4>` | `local.search_name` |
| AI Search SKU | `standard`, 3 replicas, 1 partition | `var.ai_search_sku` etc. |
| AI Search auth | **AAD only** | `ai_search_local_authentication_enabled = true` to allow keys |
| Semantic ranker | `free` tier on | `var.ai_search_semantic_search_sku = null` to disable |
| Private DNS | zones `privatelink.openai.azure.com`, `privatelink.cognitiveservices.azure.com`, `privatelink.search.windows.net` | created by `module.private_dns` |
| Cross-service RBAC | AOAI MI has `Search Index Data Reader` on Search | `azurerm_role_assignment.aoai_to_search` |

The values are exposed as Terraform outputs (`ai_foundry_endpoint`,
`ai_search_endpoint`, `model_deployment_ids`).

---

## DNS resolution from a session host

All three privatelink zones are linked to the spoke VNET, so any VM in the
spoke (including session hosts) resolves AOAI / AI Search to their PE
addresses automatically:

```powershell
PS> nslookup cto-prod-eus-aoai-abcd.openai.azure.com
# → CNAME → privatelink.openai.azure.com → 10.20.66.x  (PE in PE subnet)

PS> nslookup cto-prod-eus-srch-abcd.search.windows.net
# → CNAME → privatelink.search.windows.net → 10.20.66.x
```

If you get a public IP back, check:
1. Did `enable_private_dns_zones` get set to `false`?
2. Did the `private_dns_zone_group` on the PE actually attach? (Portal → PE → Configuration)
3. Is your client outside the spoke VNET? PEs only resolve to private IPs when queried via the linked VNET's DNS.

---

## Calling Azure OpenAI from a session host

### Pre-requisites

- The user (or their managed identity, or their app's MI) needs **`Cognitive
  Services OpenAI User`** on the AOAI account. Grant via:
  ```bash
  az role assignment create \
    --assignee <object-id> \
    --role "Cognitive Services OpenAI User" \
    --scope $(terraform output -raw ai_foundry_id)
  ```
- For users to deploy/manage models, grant **`Cognitive Services OpenAI
  Contributor`**.

### Python (azure-ai-inference, AAD auth)

```python
from azure.identity import DefaultAzureCredential, get_bearer_token_provider
from openai import AzureOpenAI

endpoint = "https://cto-prod-eus-aoai-abcd.openai.azure.com"

credential = DefaultAzureCredential()
token_provider = get_bearer_token_provider(
    credential, "https://cognitiveservices.azure.com/.default"
)

client = AzureOpenAI(
    azure_endpoint=endpoint,
    azure_ad_token_provider=token_provider,
    api_version="2024-08-01-preview",
)

response = client.chat.completions.create(
    model="gpt-4o",          # = deployment name from terraform output model_deployment_ids
    messages=[
        {"role": "system", "content": "You are a helpful assistant."},
        {"role": "user",   "content": "Summarise the Azure Well-Architected Framework."},
    ],
    max_tokens=500,
)
print(response.choices[0].message.content)
```

### PowerShell (REST + AAD token)

```powershell
$endpoint   = "https://cto-prod-eus-aoai-abcd.openai.azure.com"
$deployment = "gpt-4o"
$token      = (az account get-access-token --resource https://cognitiveservices.azure.com --query accessToken -o tsv)

$body = @{
  messages   = @(@{ role = "user"; content = "Hello!" })
  max_tokens = 200
} | ConvertTo-Json -Depth 4

Invoke-RestMethod `
  -Method Post `
  -Uri "$endpoint/openai/deployments/$deployment/chat/completions?api-version=2024-08-01-preview" `
  -Headers @{ Authorization = "Bearer $token"; "Content-Type" = "application/json" } `
  -Body $body
```

### .NET (Azure.AI.OpenAI v2 with DefaultAzureCredential)

```csharp
using Azure.AI.OpenAI;
using Azure.Identity;
using System.ClientModel.Primitives;

var endpoint = new Uri("https://cto-prod-eus-aoai-abcd.openai.azure.com");
var client   = new AzureOpenAIClient(endpoint, new DefaultAzureCredential());

var chat = client.GetChatClient("gpt-4o");
var resp = await chat.CompleteChatAsync("Hello!");
Console.WriteLine(resp.Value.Content[0].Text);
```

---

## Calling Azure AI Search

### Granting access

| Operation | Required role on the search service |
|---|---|
| Read indexed documents | `Search Index Data Reader` |
| Read+write (push docs, manage index data) | `Search Index Data Contributor` |
| Create/delete indexes, indexers, skillsets | `Search Service Contributor` |

```bash
az role assignment create \
  --assignee <object-id> \
  --role "Search Service Contributor" \
  --scope $(terraform output -raw ai_search_id)
```

### Python (AAD auth)

```python
from azure.identity import DefaultAzureCredential
from azure.search.documents import SearchClient
from azure.search.documents.indexes import SearchIndexClient
from azure.search.documents.indexes.models import SearchIndex, SimpleField, SearchableField

endpoint = "https://cto-prod-eus-srch-abcd.search.windows.net"
cred     = DefaultAzureCredential()

# Create an index
idx_client = SearchIndexClient(endpoint=endpoint, credential=cred)
idx = SearchIndex(
    name="kb",
    fields=[
        SimpleField(name="id", type="Edm.String", key=True),
        SearchableField(name="text", type="Edm.String"),
    ],
)
idx_client.create_index(idx)

# Push a doc and query
sc = SearchClient(endpoint=endpoint, index_name="kb", credential=cred)
sc.upload_documents([{"id": "1", "text": "Hello world"}])

for result in sc.search("hello"):
    print(result)
```

---

## RAG / "On-Your-Data" pattern

The composition pre-wires AOAI → AI Search RBAC so you can call AOAI's
`extensions` endpoint with `data_sources` of type `azure_search` without
managing keys:

```python
client.chat.completions.create(
    model="gpt-4o",
    messages=[{"role": "user", "content": "What's in the knowledge base?"}],
    extra_body={
        "data_sources": [{
            "type": "azure_search",
            "parameters": {
                "endpoint":   "https://cto-prod-eus-srch-abcd.search.windows.net",
                "index_name": "kb",
                "authentication": { "type": "system_assigned_managed_identity" },
                "query_type": "semantic",
                "semantic_configuration": "default",
            }
        }]
    },
)
```

AOAI's SystemAssigned MI is granted `Search Index Data Reader` by the
composition (`azurerm_role_assignment.aoai_to_search`), so you don't need
to manage any credentials.

---

## Diagnostics — where the logs go

Both modules write diagnostic settings to the central LAW. Useful KQL:

```kql
// Last 50 AOAI completions
AzureDiagnostics
| where ResourceProvider == "MICROSOFT.COGNITIVESERVICES"
| where Category == "RequestResponse"
| project TimeGenerated, OperationName, DurationMs, statusCode_d, properties_s
| top 50 by TimeGenerated desc

// Search query latency p95 over the last hour
AzureDiagnostics
| where ResourceProvider == "MICROSOFT.SEARCH"
| where Category == "OperationLogs"
| where OperationName == "Query.Search"
| summarize p95 = percentile(DurationMs, 95) by bin(TimeGenerated, 5m)
```

Defender for AI Services (enabled by default in prod) surfaces prompt-
injection alerts in Defender for Cloud → Alerts.

---

## Common gotchas

1. **`Forbidden / TokenAudienceInvalid`** — make sure you're requesting a token
   for `https://cognitiveservices.azure.com/.default` (AOAI) or
   `https://search.azure.com/.default` (Search), not the wrong audience.
2. **`Public access not allowed`** — the account is PE-only. You must be
   inside the spoke VNET (i.e., on a session host or another peered VNET).
3. **Quota errors on AOAI** — token-per-minute is per-deployment. Bump
   `capacity` in `var.model_deployments` and re-apply.
4. **Model not found** — the model `name` (e.g. `gpt-4o`) and the deployment
   `name` (map key in `var.model_deployments`) are different. SDKs use the
   deployment name. Default keys here happen to match the model names for
   clarity.
5. **`local_auth_enabled = false`** breaks any tooling that hardcodes API
   keys. Tools: Open WebUI, n8n, older LangChain versions. Either upgrade
   them or flip the variable.
