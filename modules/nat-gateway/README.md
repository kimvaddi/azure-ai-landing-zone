# Module: `nat-gateway`

Provides a Standard SKU NAT Gateway with a static public IP attached to the requested subnets
(default: MGMT-SNET). Used so the Palo Alto MGMT interface and any jumpbox have a stable,
deterministic egress IP for Microsoft updates and Palo Alto activation/licensing.

## Cost

~$32/month per NAT Gateway + $0.045/GiB data processed + ~$3/month per Standard public IP.
