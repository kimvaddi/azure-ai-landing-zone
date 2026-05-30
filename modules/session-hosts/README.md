# Module: `session-hosts`

Builds `var.host_count` Windows 11 multi-session VMs and:

- Enables Trusted Launch (secure boot + vTPM), Encryption at Host, and optional CMK-encrypted OS disk
- Joins them to **Entra ID** via the `AADLoginForWindows` extension (with optional Intune
  auto-enrollment via MDM ID)
- Registers them with the AVD host pool using the `Microsoft.Powershell/DSC` extension and the
  rotating registration token from the `avd-workload` module
- Installs the Azure Monitor Windows Agent and associates the VM Insights DCR
- Adds them all to an Application Security Group for use in NSGs

## Cost (Standard_D4s_v5, eastus, default 2 hosts)

- 2 × $0.192/hr = ~$280/mo compute (24×7) — much lower with scaling plan
- 2 × 128 GiB Premium_LRS OS disk: ~$38/mo
- Boot diag (Standard SA): negligible
