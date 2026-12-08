variable "subscription_id" {
  description = "Azure subscription ID used for this environment."
  type        = string

  validation {
    condition = (
      can(regex("^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$", var.subscription_id)) &&
      var.subscription_id != "00000000-0000-0000-0000-000000000000"
    )
    error_message = "subscription_id must be a real Azure subscription GUID."
  }
}

variable "location" {
  description = "Azure region for the learning environment."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group created for the AKS learning environment."
  type        = string
}

variable "cluster_name" {
  description = "Name of the AKS cluster."
  type        = string
}

variable "dns_prefix" {
  description = "DNS prefix for the AKS API server."
  type        = string
}

variable "sku_tier" {
  description = "AKS control-plane tier."
  type        = string
}

variable "system_node_pool" {
  description = "Required AKS system node pool. D2pls_v5 is an Arm64 SKU."
  type = object({
    name            = string
    vm_size         = string
    node_count      = number
    os_sku          = string
    os_disk_type    = string
    os_disk_size_gb = number
    max_pods        = number
  })

}

variable "network_profile" {
  description = "Non-overlapping CIDR ranges used by Azure CNI Overlay."
  type = object({
    pod_cidr       = string
    service_cidr   = string
    dns_service_ip = string
  })
}

variable "local_account_disabled" {
  description = "Whether local Kubernetes administrator credentials are disabled."
  type        = bool
}

variable "entra_admin_group_object_ids" {
  description = "Microsoft Entra group object IDs granted Kubernetes cluster-admin access."
  type        = list(string)

  validation {
    condition = length(var.entra_admin_group_object_ids) > 0 && alltrue([
      for object_id in var.entra_admin_group_object_ids :
      can(regex("^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$", object_id)) &&
      object_id != "00000000-0000-0000-0000-000000000000"
    ])
    error_message = "entra_admin_group_object_ids must contain at least one real Microsoft Entra group object ID."
  }
}

variable "enable_container_registry" {
  description = "Create a Basic ACR and grant AcrPull to the AKS kubelet identity."
  type        = bool
}

variable "container_registry_name" {
  description = "Globally unique ACR name used when enable_container_registry is true."
  type        = string
}

variable "enable_container_insights" {
  description = "Create Log Analytics and enable Container Insights. This can consume credits."
  type        = bool
}

variable "tags" {
  description = "Tags applied to environment resources."
  type        = map(string)
}
