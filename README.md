# Azure Terraform learning repository

This repository separates reusable infrastructure modules from deployable
environments. Run Terraform from an environment directory, not from a component
directory.

## Repository layout

```text
components/
  az-resource/             Reusable resource-group module
  azure-aks-cluster/       Reusable AKS module
  identity/                Entra users, groups, application, and RBAC stack
environments/
  aks-optrack-DEV/         Central India AKS development deployment
scripts/
  aks-lab.ps1              Repeatable AKS lifecycle commands
python/
  azure_aks_cluster/       AKS validation and reconciliation
  identity/                Entra identity and RBAC validation
  tests/                   Tests grouped by the same service names
.github/
  workflows/               GitHub Actions validation and deployment pipeline
```

## AKS flow

```text
environments/aks-optrack-DEV/terraform.tfvars
      |
      v
environments/aks-optrack-DEV
  |-- configures AzureRM provider
  |-- creates resource group
  |-- optionally creates ACR and Log Analytics
  |
  v
components/azure-aks-cluster
  |-- creates AKS Free-tier control plane
  |-- creates two-node Arm64 system pool
  |-- configures Azure CNI Overlay + Cilium
  |-- enables managed identity, OIDC, and workload identity
  `-- optionally grants AcrPull and enables Container Insights
```

Azure creates the node virtual-machine scale set, disks, load balancer, public
IP, and network resources in a managed resource group whose name begins with
`MC_`.

## Deploy the AKS development environment manually

Prerequisites: Terraform 1.7+, Azure CLI, `kubectl`, `kubelogin`, and an Azure
subscription. The two-node pool requires four available DPLSv5-family vCPUs in
Central India. A rolling upgrade can temporarily require one additional
two-vCPU node.

```powershell
az login
az account set --subscription "<your-Azure-subscription-GUID>"

# Edit environments\aks-optrack-DEV\terraform.tfvars first.
terraform -chdir=environments/aks-optrack-DEV init
terraform -chdir=environments/aks-optrack-DEV fmt -check
terraform -chdir=environments/aks-optrack-DEV validate
terraform -chdir=environments/aks-optrack-DEV plan -out=aks-optrack-DEV.tfplan

# Review the plan before applying it.
terraform -chdir=environments/aks-optrack-DEV apply aks-optrack-DEV.tfplan
```

The subscription ID and all other required deployment values are read from
`environments/aks-optrack-DEV/terraform.tfvars`, which Terraform loads
automatically because it is stored beside the root module. Select the same
subscription with `az account set` before running Terraform.

Local Kubernetes accounts are disabled. Microsoft Entra authentication is
enabled, and the existing `cloud_admin` and `aks_admins` Entra groups are
configured as Kubernetes administrators. Ensure your user is a member of one
of those groups before applying.

Connect `kubectl` after the apply completes:

```powershell
$subscriptionId = terraform -chdir=environments/aks-optrack-DEV output -raw subscription_id

az aks get-credentials `
  --resource-group "aks-optrack-DEV-rg" `
  --name "aks-optrack-DEV" `
  --subscription $subscriptionId `
  --overwrite-existing
kubelogin convert-kubeconfig -l azurecli
kubectl get nodes -L kubernetes.io/arch
```

Always review the complete plan before applying it. Import an existing unmanaged
Azure resource before applying instead of creating a second resource with the
same name.

## Optional GitHub Actions pipeline

[The AKS workflow](.github/workflows/aks-terraform.yml) automatically runs the
Python tests and Terraform validation for pull requests and pushes to `main`.
Azure plan and apply operations are started manually from the GitHub Actions UI
and use OIDC authentication plus an Azure Storage remote backend.

The pipeline calls the Python reconciler directly and does not depend on the
Windows PowerShell helper. Configure the `aks-optrack-DEV` GitHub environment by
following [the pipeline setup guide](.github/PIPELINE_SETUP.md).

The PowerShell and Python helpers remain optional conveniences; manual Terraform
commands do not depend on them.

Stop the cluster when it is not in use:

```powershell
.\scripts\aks-lab.ps1 stop
.\scripts\aks-lab.ps1 start
```

Remove the environment when it is no longer needed:

```powershell
terraform -chdir=environments/aks-optrack-DEV plan -destroy
terraform -chdir=environments/aks-optrack-DEV destroy
```

## Cost controls

- The example tfvars selects the AKS `Free` tier.
- The example tfvars disables ACR and Container Insights.
- The example tfvars uses two `Standard_D2pls_v5` Arm64 nodes (four vCPUs total).
- Stop the cluster whenever it is idle; managed disks and networking can still
  incur smaller charges while stopped.
- Every image scheduled on the pool must support `linux/arm64`.

## State

Local state is ignored by Git. For team use, copy
`environments/aks-optrack-DEV/backend.tf.example` to `backend.tf` and configure an
Azure Storage backend before the first shared deployment.
