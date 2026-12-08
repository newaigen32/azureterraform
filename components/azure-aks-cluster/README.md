# Azure AKS cluster module

This directory contains the reusable Terraform child module. It does not
configure a provider or create a resource group; those responsibilities remain in
`environments/aks-optrack-DEV`.

The module creates:

- one AKS cluster with a required system node pool;
- Azure CNI Overlay networking powered by Cilium;
- a system-assigned cluster identity and kubelet identity;
- OIDC issuer and workload identity support;
- an optional `AcrPull` assignment; and
- optional Container Insights integration.

## Example

```hcl
module "aks" {
  source = "../../components/azure-aks-cluster"

  cluster_name        = "aks-optrack-DEV"
  resource_group_name = azurerm_resource_group.aks.name
  location            = azurerm_resource_group.aks.location
  dns_prefix          = "aks-optrack"
  sku_tier            = "Free"

  system_node_pool = {
    name            = "system"
    vm_size         = "Standard_D2pls_v5"
    node_count      = 2
    os_sku          = "Ubuntu"
    os_disk_type    = "Managed"
    os_disk_size_gb = 64
    max_pods        = 30
  }

  network_profile = {
    pod_cidr       = "10.244.0.0/16"
    service_cidr   = "10.2.0.0/16"
    dns_service_ip = "10.2.0.10"
  }

  local_account_disabled        = true
  entra_admin_group_object_ids  = ["11111111-2222-3333-4444-555555555555"]
  enable_container_registry     = false
  container_registry_id         = null
  enable_container_insights     = false
  log_analytics_workspace_id    = null
  tags                          = { environment = "DEV" }
}
```

The module deliberately defines no input defaults. Root modules must pass every
value explicitly. For this repository, edit
`environments/aks-optrack-DEV/terraform.tfvars`. It is ignored by Git;
`terraform.tfvars.example` beside it is the shareable template.

Do not run Terraform from this module directory. Run it from
`environments/aks-optrack-DEV`, where Terraform automatically loads the tfvars
file.

```powershell
terraform -chdir=environments/aks-optrack-DEV init
terraform -chdir=environments/aks-optrack-DEV plan
terraform -chdir=environments/aks-optrack-DEV apply
```

`Standard_D2pls_v5` is Arm64. Every workload image scheduled on this pool must
publish a `linux/arm64` image manifest.
