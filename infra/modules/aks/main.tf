# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
# AKS cluster with enterprise defaults:
#  - Microsoft Entra ID sign-in + Azure RBAC, local (certificate) accounts disabled
#  - Azure CNI Overlay powered by Cilium (network policy engine)
#  - Istio service mesh add-on, Key Vault Secrets Store CSI driver, Workload Identity
#  - Azure Policy add-on, Container Insights, Managed Prometheus, image cleaner
#  - automatic patch upgrades inside a maintenance window, cost analysis (Standard tier)

resource "azurerm_user_assigned_identity" "cluster" {
  name                = "id-${var.name}-cluster"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

# The cluster identity manages load balancers and routes in our subnet.
resource "azurerm_role_assignment" "cluster_network" {
  scope                = var.subnet_id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_user_assigned_identity.cluster.principal_id
}

resource "azurerm_role_assignment" "cluster_route_table" {
  count                = var.outbound_type == "userDefinedRouting" ? 1 : 0
  scope                = var.route_table_id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_user_assigned_identity.cluster.principal_id
}

resource "azurerm_kubernetes_cluster" "this" {
  name                = "aks-${var.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  dns_prefix          = "aks-${var.name}"
  node_resource_group = "rg-${var.name}-aks-nodes"
  kubernetes_version  = var.kubernetes_version
  sku_tier            = var.sku_tier
  tags                = var.tags

  # ---- API server access ----
  private_cluster_enabled = var.private_cluster
  dynamic "api_server_access_profile" {
    for_each = var.private_cluster ? [] : [1]
    content {
      authorized_ip_ranges = var.api_authorized_ip_ranges
    }
  }

  # ---- Identity and access ----
  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.cluster.id]
  }
  local_account_disabled = true
  azure_active_directory_role_based_access_control {
    tenant_id              = var.tenant_id
    azure_rbac_enabled     = true
    admin_group_object_ids = var.admin_group_object_ids
  }
  oidc_issuer_enabled       = true
  workload_identity_enabled = true
  run_command_enabled       = true # lets the pipeline run kubectl through Azure (az aks command invoke)

  # ---- Nodes: a small system pool; apps run on user pools (module below) ----
  default_node_pool {
    name                         = "system"
    vm_size                      = var.system_pool.vm_size
    vnet_subnet_id               = var.subnet_id
    zones                        = var.zones
    auto_scaling_enabled         = true
    min_count                    = var.system_pool.min_count
    max_count                    = var.system_pool.max_count
    max_pods                     = 110
    os_sku                       = "AzureLinux"
    os_disk_type                 = "Ephemeral" # no paid OS disk, faster node start (FinOps)
    os_disk_size_gb              = var.system_pool.os_disk_size_gb
    only_critical_addons_enabled = var.system_pool.only_critical_addons
    temporary_name_for_rotation  = "systemtmp"
    node_labels                  = { "railshack/pool" = "system" }
    upgrade_settings {
      max_surge = "33%"
    }
  }

  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    network_data_plane  = "cilium"
    network_policy      = "cilium"
    outbound_type       = var.outbound_type
    load_balancer_sku   = "standard"
    pod_cidr            = "192.168.0.0/16"
    service_cidr        = "172.16.0.0/16"
    dns_service_ip      = "172.16.0.10"
  }

  # ---- Add-ons ----
  service_mesh_profile {
    mode                             = "Istio"
    revisions                        = [var.istio_revision]
    internal_ingress_gateway_enabled = var.istio_internal_gateway
    external_ingress_gateway_enabled = var.istio_external_gateway
  }

  key_vault_secrets_provider {
    secret_rotation_enabled  = true
    secret_rotation_interval = "2m"
  }

  azure_policy_enabled = true

  oms_agent {
    log_analytics_workspace_id      = var.log_analytics_workspace_id
    msi_auth_for_monitoring_enabled = true
  }

  monitor_metrics {} # Azure Monitor managed Prometheus (data collection rule in the monitoring module)

  dynamic "microsoft_defender" {
    for_each = var.defender_enabled ? [1] : []
    content {
      log_analytics_workspace_id = var.log_analytics_workspace_id
    }
  }

  workload_autoscaler_profile {
    vertical_pod_autoscaler_enabled = true # VPA recommendations feed right-sizing (FinOps)
  }

  image_cleaner_enabled        = true
  image_cleaner_interval_hours = 48
  cost_analysis_enabled        = var.sku_tier != "Free" # needs Standard or Premium tier

  # ---- Upgrades ----
  automatic_upgrade_channel = "patch"
  node_os_upgrade_channel   = "NodeImage"
  maintenance_window_auto_upgrade {
    frequency   = "Weekly"
    interval    = 1
    duration    = 4
    day_of_week = "Sunday"
    start_time  = "02:00"
    utc_offset  = "+05:30"
  }
  maintenance_window_node_os {
    frequency   = "Weekly"
    interval    = 1
    duration    = 4
    day_of_week = "Sunday"
    start_time  = "02:00"
    utc_offset  = "+05:30"
  }

  lifecycle {
    ignore_changes = [
      default_node_pool[0].node_count, # owned by the autoscaler
      kubernetes_version,              # patch versions move with automatic upgrades
    ]
  }

  depends_on = [azurerm_role_assignment.cluster_network, azurerm_role_assignment.cluster_route_table]
}

# ---- User node pools (apps). Spot pools are up to ~80% cheaper and fine for dev. ----
resource "azurerm_kubernetes_cluster_node_pool" "user" {
  for_each              = var.user_pools
  name                  = each.key
  kubernetes_cluster_id = azurerm_kubernetes_cluster.this.id
  vm_size               = each.value.vm_size
  vnet_subnet_id        = var.subnet_id
  zones                 = var.zones
  mode                  = "User"
  auto_scaling_enabled  = true
  min_count             = each.value.min_count
  max_count             = each.value.max_count
  max_pods              = 110
  os_sku                = "AzureLinux"
  os_disk_type          = "Ephemeral"
  os_disk_size_gb       = each.value.os_disk_size_gb
  priority              = each.value.spot ? "Spot" : "Regular"
  eviction_policy       = each.value.spot ? "Delete" : null
  spot_max_price        = each.value.spot ? -1 : null # -1 = pay up to the on-demand price, never evicted for price
  node_labels           = merge({ "railshack/pool" = each.key }, each.value.spot ? { "kubernetes.azure.com/scalesetpriority" = "spot" } : {})
  node_taints           = each.value.spot ? ["kubernetes.azure.com/scalesetpriority=spot:NoSchedule"] : []
  tags                  = var.tags

  dynamic "upgrade_settings" {
    for_each = each.value.spot ? [] : [1]
    content {
      max_surge = "33%"
    }
  }

  lifecycle {
    ignore_changes = [node_count]
  }
}

# Nodes pull images from ACR with the kubelet identity (no image pull secrets).
resource "azurerm_role_assignment" "acr_pull" {
  scope                            = var.acr_id
  role_definition_name             = "AcrPull"
  principal_id                     = azurerm_kubernetes_cluster.this.kubelet_identity[0].object_id
  skip_service_principal_aad_check = true
}
