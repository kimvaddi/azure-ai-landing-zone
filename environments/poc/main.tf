locals {
  workspace_name  = "law-${var.prefix}-${var.environment}-${var.location_short}"
  hub_kv_name     = substr("kv-${var.prefix}-${var.environment}-${var.location_short}-${random_string.kv_suffix.result}", 0, 24)
  fslogix_sa_name = substr("st${var.prefix}${var.environment}${var.location_short}fsl${random_string.sa_suffix.result}", 0, 24)

  common_tags = merge(var.common_tags, {
    Environment = var.environment
    Region      = var.location
  })
}

resource "random_string" "kv_suffix" {
  length  = 4
  upper   = false
  special = false
}

resource "random_string" "sa_suffix" {
  length  = 4
  upper   = false
  special = false
}

# ---------- monitoring (first so everyone else can wire LAW) ----------
resource "azurerm_resource_group" "monitoring" {
  name     = "rg-${var.prefix}-${var.environment}-${var.location_short}-mon"
  location = var.location
  tags     = local.common_tags
}

module "monitoring" {
  source                     = "../../modules/monitoring"
  create_resource_group      = false
  resource_group_name        = azurerm_resource_group.monitoring.name
  location                   = var.location
  workspace_name             = local.workspace_name
  retention_in_days          = var.law_retention_days
  daily_quota_gb             = var.law_daily_quota_gb
  enable_security_insights   = var.enable_sentinel
  alerts_email               = var.alerts_email
  subscription_id            = var.subscription_id
  internet_ingestion_enabled = var.law_internet_ingestion_enabled
  internet_query_enabled     = var.law_internet_query_enabled
  # NOTE: alert_target_vm_ids is intentionally left empty here to avoid a
  # cycle (monitoring -> session_hosts -> monitoring). Add per-VM alerts
  # in a follow-up apply if/when needed, or build a separate alerts module.
  common_tags = local.common_tags
}

# ---------- network: hub ----------
module "network_hub" {
  source                     = "../../modules/network-hub"
  environment                = var.environment
  location                   = var.location
  location_short             = var.location_short
  hub_vnet_cidr              = var.hub_vnet_cidr
  subnet_cidrs               = var.hub_subnet_cidrs
  dns_servers                = [var.palo_alto_ips.trust, "168.63.129.16"]
  mgmt_allowed_inbound_cidrs = var.mgmt_allowed_inbound_cidrs
  log_analytics_workspace_id = module.monitoring.workspace_id
  common_tags                = local.common_tags
}

# ---------- Palo Alto NVA (before spoke — spoke UDR points to trust IP) ----------
module "palo_alto_nva" {
  source                        = "../../modules/palo-alto-nva"
  name                          = "${var.prefix}pan01"
  location                      = var.location
  resource_group_name           = module.network_hub.resource_group_name
  vm_size                       = var.palo_alto_vm_size
  accept_marketplace_agreement  = var.palo_alto_accept_marketplace_agreement
  mgmt_subnet_id                = module.network_hub.subnet_ids.mgmt
  untrust_subnet_id             = module.network_hub.subnet_ids.fw
  trust_subnet_id               = module.network_hub.subnet_ids.fw
  mgmt_ip                       = var.palo_alto_ips.mgmt
  untrust_ip                    = var.palo_alto_ips.untrust
  trust_ip                      = var.palo_alto_ips.trust
  bootstrap_kv_id               = var.bootstrap_kv_id
  auth_code_kv_secret_name      = var.palo_alto_authcode_kv_secret_name
  admin_password_kv_secret_name = var.palo_alto_admin_password_kv_secret_name
  log_analytics_workspace_id    = module.monitoring.workspace_id
  enable_diagnostics            = true
  common_tags                   = local.common_tags
}

# ---------- network: spoke ----------
module "network_spoke" {
  source                     = "../../modules/network-spoke"
  environment                = var.environment
  location                   = var.location
  location_short             = var.location_short
  region_service_tag_suffix  = var.region_service_tag_suffix
  spoke_vnet_cidr            = var.spoke_vnet_cidr
  subnet_cidrs               = var.spoke_subnet_cidrs
  dns_servers                = [var.palo_alto_ips.trust, "168.63.129.16"]
  next_hop_ip                = module.palo_alto_nva.trust_ip
  onprem_cidrs               = var.onprem_cidrs
  er_hub_cidrs               = var.er_hub_cidrs
  log_analytics_workspace_id = module.monitoring.workspace_id
  common_tags                = local.common_tags
}

# ---------- peering ----------
module "peering" {
  source = "../../modules/peering"

  hub_resource_group_name = module.network_hub.resource_group_name
  hub_vnet_name           = module.network_hub.vnet_name
  hub_vnet_id             = module.network_hub.vnet_id

  spoke_resource_group_name = module.network_spoke.resource_group_name
  spoke_vnet_name           = module.network_spoke.vnet_name
  spoke_vnet_id             = module.network_spoke.vnet_id

  er_hub_vnet_id             = var.er_hub_vnet_id
  er_hub_vnet_name           = var.er_hub_vnet_name
  er_hub_resource_group_name = var.er_hub_resource_group_name
}

# ---------- private DNS zones ----------
module "private_dns" {
  count               = var.enable_private_dns_zones ? 1 : 0
  source              = "../../modules/private-dns"
  resource_group_name = module.network_hub.resource_group_name
  vnet_links = {
    hub   = module.network_hub.vnet_id
    spoke = module.network_spoke.vnet_id
  }
  common_tags = local.common_tags
}

# ---------- NAT gateway on MGMT-SNET ----------
module "nat_gateway" {
  count                      = var.enable_nat_gateway ? 1 : 0
  source                     = "../../modules/nat-gateway"
  name                       = "natgw-${var.prefix}-${var.environment}-${var.location_short}"
  location                   = var.location
  resource_group_name        = module.network_hub.resource_group_name
  subnet_ids                 = [module.network_hub.subnet_ids.mgmt]
  log_analytics_workspace_id = module.monitoring.workspace_id
  common_tags                = local.common_tags
}

# ---------- workload Key Vault (CMKs + DES) ----------
resource "azurerm_resource_group" "kv" {
  name     = "rg-${var.prefix}-${var.environment}-${var.location_short}-kv"
  location = var.location
  tags     = local.common_tags
}

module "key_vault" {
  source                     = "../../modules/key-vault"
  name                       = local.hub_kv_name
  location                   = var.location
  resource_group_name        = azurerm_resource_group.kv.name
  sku_name                   = var.key_vault_sku_name
  private_endpoint_subnet_id = module.network_spoke.subnet_ids.pe
  private_dns_zone_ids       = var.enable_private_dns_zones ? [module.private_dns[0].zone_ids["privatelink.vaultcore.azure.net"]] : null
  log_analytics_workspace_id = module.monitoring.workspace_id
  common_tags                = local.common_tags
}

# ---------- FSLogix storage ----------
resource "azurerm_resource_group" "storage" {
  name     = "rg-${var.prefix}-${var.environment}-${var.location_short}-storage"
  location = var.location
  tags     = local.common_tags
}

# User-Assigned Identity that the storage account uses to fetch the CMK from KV.
# A dedicated UAI is recommended over the storage account's own SystemAssigned
# identity because it survives storage account recreation.
resource "azurerm_user_assigned_identity" "storage_cmk" {
  count               = var.enable_storage_cmk ? 1 : 0
  name                = "uai-${var.prefix}-${var.environment}-${var.location_short}-storage-cmk"
  location            = var.location
  resource_group_name = azurerm_resource_group.storage.name
  tags                = local.common_tags
}

resource "azurerm_role_assignment" "storage_cmk_kv" {
  count                = var.enable_storage_cmk ? 1 : 0
  scope                = module.key_vault.id
  role_definition_name = "Key Vault Crypto Service Encryption User"
  principal_id         = azurerm_user_assigned_identity.storage_cmk[0].principal_id
}

module "avd_storage" {
  source                     = "../../modules/avd-storage"
  storage_account_name       = local.fslogix_sa_name
  location                   = var.location
  resource_group_name        = azurerm_resource_group.storage.name
  share_quota_gib            = var.fslogix_share_quota_gib
  private_endpoint_subnet_id = module.network_spoke.subnet_ids.pe
  private_dns_zone_ids       = var.enable_private_dns_zones ? [module.private_dns[0].zone_ids["privatelink.file.core.windows.net"]] : null
  avd_users_group_object_id  = var.avd_users_group_object_id
  avd_admins_group_object_id = var.avd_admins_group_object_id
  log_analytics_workspace_id = module.monitoring.workspace_id

  storage_cmk_id     = var.enable_storage_cmk ? module.key_vault.storage_cmk_id : null
  storage_cmk_uai_id = var.enable_storage_cmk ? azurerm_user_assigned_identity.storage_cmk[0].id : null

  common_tags = local.common_tags

  depends_on = [azurerm_role_assignment.storage_cmk_kv]
}

# ---------- AVD control plane ----------
resource "azurerm_resource_group" "avd" {
  name     = "rg-${var.prefix}-${var.environment}-${var.location_short}-avd"
  location = var.location
  tags     = local.common_tags
}

resource "azurerm_resource_group" "session_hosts" {
  name     = "rg-${var.prefix}-${var.environment}-${var.location_short}-sh"
  location = var.location
  tags     = local.common_tags
}

module "avd_workload" {
  source                         = "../../modules/avd-workload"
  environment                    = var.environment
  location                       = var.location
  resource_group_name            = azurerm_resource_group.avd.name
  workspace_name                 = "ws-${var.prefix}-${var.environment}-${var.location_short}"
  host_pool_name                 = "hp-${var.prefix}-${var.environment}-${var.location_short}"
  dag_name                       = "dag-${var.prefix}-${var.environment}-${var.location_short}-desktop"
  avd_users_group_object_id      = var.avd_users_group_object_id
  avd_enterprise_app_object_id   = var.avd_enterprise_app_object_id
  session_host_resource_group_id = azurerm_resource_group.session_hosts.id
  enable_scaling_plan            = var.enable_scaling_plan
  scaling_plan_time_zone         = var.scaling_plan_time_zone
  log_analytics_workspace_id     = module.monitoring.workspace_id
  common_tags                    = local.common_tags
}

# ---------- session hosts ----------
module "session_hosts" {
  source                        = "../../modules/session-hosts"
  name_prefix                   = "vm-${var.prefix}avd-${var.environment}"
  computer_name_prefix          = "CTOAVD"
  host_count                    = var.rdsh_count
  location                      = var.location
  resource_group_name           = azurerm_resource_group.session_hosts.name
  subnet_id                     = module.network_spoke.subnet_ids.avd
  vm_size                       = var.rdsh_vm_size
  bootstrap_kv_id               = var.bootstrap_kv_id
  admin_password_kv_secret_name = var.session_host_admin_password_kv_secret_name
  disk_encryption_set_id        = module.key_vault.disk_encryption_set_id
  custom_image_id               = var.rdsh_custom_image_id
  host_pool_name                = module.avd_workload.host_pool_name
  host_pool_registration_token  = module.avd_workload.host_pool_registration_token
  data_collection_rule_id       = module.monitoring.data_collection_rule_id
  enable_vm_insights            = true
  log_analytics_workspace_id    = module.monitoring.workspace_id
  enable_diagnostics            = true
  common_tags                   = local.common_tags
}

# ---------- baseline policy initiative ----------
module "policy" {
  source                 = "../../modules/policy"
  subscription_id        = var.subscription_id
  location               = var.location
  enforcement_mode       = var.policy_enforcement_mode
  enable_mcsb_assignment = var.enable_mcsb_assignment
}

# ---------- NSG Flow Logs + Traffic Analytics on every NSG (MCSB LT-4) ----------
resource "random_string" "flow_sa_suffix" {
  length  = 4
  upper   = false
  special = false
}

module "flow_logs" {
  count                = var.enable_flow_logs ? 1 : 0
  source               = "../../modules/flow-logs"
  location             = var.location
  resource_group_name  = azurerm_resource_group.monitoring.name
  storage_account_name = substr("st${var.prefix}${var.environment}${var.location_short}fl${random_string.flow_sa_suffix.result}", 0, 24)

  nsg_ids = {
    avd-spoke = module.network_spoke.nsg_ids.avd
    opm-spoke = module.network_spoke.nsg_ids.opm
    pe-spoke  = module.network_spoke.nsg_ids.pe
    fw-hub    = module.network_hub.nsg_ids.fw
    mgmt-hub  = module.network_hub.nsg_ids.mgmt
    ssrv-hub  = module.network_hub.nsg_ids.ssrv
  }

  retention_days                      = var.flow_logs_retention_days
  enable_traffic_analytics            = var.enable_traffic_analytics
  log_analytics_workspace_id          = module.monitoring.workspace_id
  log_analytics_workspace_customer_id = module.monitoring.workspace_customer_id
  common_tags                         = local.common_tags
}
