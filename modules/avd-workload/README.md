# Module: `avd-workload`

The AVD control-plane resources: **Workspace + Host Pool (Pooled / BreadthFirst) + Desktop
Application Group + Workspace↔DAG association + Scaling Plan**.

- Issues a registration token that rotates every 25 days (`time_rotating`)
- Wires the AVD users group to "Desktop Virtualization User" on the DAG
- Wires the AVD enterprise app to "Virtual Machine Contributor" on the session host RG (required
  for Start VM on Connect + scaling plan)
- Default 7×5 business-hours scaling plan (Mon–Fri ramp at 07:00, peak 09:00, ramp-down 18:00,
  off-peak 20:00)
- 3 diagnostic settings (workspace, host pool, DAG)

## Cost

AVD control plane is **free** — only the session hosts cost money.
