# Environment: `dev`

Reserved for the **dev/test promotion** of the POC composition. Currently empty.

When you're ready to promote out of POC:

1. Copy `environments/poc/{providers.tf,backend.tf,variables.tf,main.tf,outputs.tf}` here.
2. Update sizing/tags (e.g., `rdsh_count`, `policy_enforcement_mode = "Default"`).
3. Use a different backend key (`key = "dev.tfstate"`).
4. Use a separate Entra group set if you have isolated dev users.
