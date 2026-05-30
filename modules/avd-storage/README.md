# Module: `avd-storage`

Premium FileStorage account hosting the **FSLogix** profile share for the AVD host pool.

- `FileStorage` kind, Premium tier, ZRS replication
- `AADKERB` directory authentication (Entra ID Kerberos for hybrid AD-joined or Entra-joined hosts)
- Public access **disabled**, shared key auth **disabled**, PE-only
- CMK via storage key in `key-vault` module (optional)
- Role assignments wire the AVD user + admin groups to SMB Share Contributor / Elevated Contributor

> **Operator follow-up**: After apply, you must still configure NTFS ACLs on the share itself
> (`SeBackup`/`SeRestore` from a domain-joined host) and set the FSLogix UNC path via Intune or
> AVD agent profile.

## Cost

Premium file share is billed on provisioned capacity at ~$0.16/GiB/month for ZRS. A 1 TiB share
is ~$164/month.
