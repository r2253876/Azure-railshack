#!/usr/bin/env bash
# RailShack on Azure · one-time bootstrap. Run in Azure Cloud Shell (Bash) or Git Bash with az CLI.
#
# Creates the things Terraform itself needs before it can run:
#   1. resource providers registered on the subscription
#   2. a Storage Account for Terraform state (Entra ID auth only, versioning, soft delete)
#   3. two managed identities for GitHub Actions (OIDC, no stored passwords):
#        id-github-railshack-dev   -> can deploy dev (Contributor + RBAC Admin + Policy Contributor)
#        id-github-railshack-prod  -> can only READ prod (Reader) = dry run
#   4. an Entra ID group "railshack-aks-admins" with you in it (cluster administrators)
# and prints the values to paste into GitHub (runbook Part B).
#
# Usage:  GITHUB_REPO=myorg/railshack-azure ./infra/bootstrap/bootstrap.sh
set -euo pipefail

: "${GITHUB_REPO:?Set GITHUB_REPO=<owner>/<repo> first}"
LOCATION="${LOCATION:-centralindia}"
STATE_RG="rg-railshack-tfstate-cin"
ID_RG="rg-railshack-identity-cin"
SUB_ID="$(az account show --query id -o tsv)"
TENANT_ID="$(az account show --query tenantId -o tsv)"
ME="$(az ad signed-in-user show --query id -o tsv)"
SUFFIX="$(echo -n "$SUB_ID" | sha256sum | cut -c1-6)"
STATE_SA="stterraform${SUFFIX}"

echo "==> Subscription: $SUB_ID  Tenant: $TENANT_ID  Repo: $GITHUB_REPO"

echo "==> 1/5 Registering resource providers (takes a few minutes the first time)"
for p in Microsoft.ContainerService Microsoft.ContainerRegistry Microsoft.KeyVault Microsoft.Network \
         Microsoft.DBforPostgreSQL Microsoft.Cache Microsoft.OperationalInsights Microsoft.Insights \
         Microsoft.Monitor Microsoft.AlertsManagement Microsoft.Dashboard Microsoft.ManagedIdentity \
         Microsoft.Storage Microsoft.PolicyInsights Microsoft.Security Microsoft.KubernetesConfiguration \
         Microsoft.CostManagement Microsoft.CostManagementExports Microsoft.Consumption Microsoft.DataProtection; do
  az provider register --namespace "$p" --output none
done

echo "==> 2/5 Terraform state storage: $STATE_SA"
az group create -n "$STATE_RG" -l "$LOCATION" --tags application=railshack environment=shared managed-by=bootstrap --output none
az storage account create -n "$STATE_SA" -g "$STATE_RG" -l "$LOCATION" --sku Standard_ZRS --kind StorageV2 \
  --min-tls-version TLS1_2 --allow-blob-public-access false --allow-shared-key-access false \
  --tags application=railshack environment=shared --output none
az storage account blob-service-properties update -n "$STATE_SA" -g "$STATE_RG" \
  --enable-versioning true --enable-delete-retention true --delete-retention-days 30 \
  --enable-container-delete-retention true --container-delete-retention-days 30 --output none
SA_ID="$(az storage account show -n "$STATE_SA" -g "$STATE_RG" --query id -o tsv)"
az role assignment create --assignee "$ME" --role "Storage Blob Data Contributor" --scope "$SA_ID" --output none || true
sleep 30
az storage container create --name tfstate --account-name "$STATE_SA" --auth-mode login --output none
az lock create --name do-not-delete-state --lock-type CanNotDelete --resource-group "$STATE_RG" --output none || true

echo "==> 3/5 GitHub Actions identities (OIDC federation)"
az group create -n "$ID_RG" -l "$LOCATION" --tags application=railshack environment=shared --output none
make_identity () {   # name  subjects...
  local name="$1"; shift
  az identity create -n "$name" -g "$ID_RG" -l "$LOCATION" --output none
  local i=0
  for subject in "$@"; do
    i=$((i+1))
    az identity federated-credential create --identity-name "$name" -g "$ID_RG" --name "github-$i" \
      --issuer "https://token.actions.githubusercontent.com" --subject "$subject" \
      --audiences "api://AzureADTokenExchange" --output none
  done
}
make_identity id-github-railshack-dev \
  "repo:${GITHUB_REPO}:environment:dev" "repo:${GITHUB_REPO}:ref:refs/heads/main" "repo:${GITHUB_REPO}:pull_request"
make_identity id-github-railshack-prod \
  "repo:${GITHUB_REPO}:environment:prod" "repo:${GITHUB_REPO}:ref:refs/heads/main" "repo:${GITHUB_REPO}:pull_request"
DEV_CLIENT="$(az identity show -n id-github-railshack-dev -g "$ID_RG" --query clientId -o tsv)"
DEV_PRINCIPAL="$(az identity show -n id-github-railshack-dev -g "$ID_RG" --query principalId -o tsv)"
PROD_CLIENT="$(az identity show -n id-github-railshack-prod -g "$ID_RG" --query clientId -o tsv)"
PROD_PRINCIPAL="$(az identity show -n id-github-railshack-prod -g "$ID_RG" --query principalId -o tsv)"
sleep 30

echo "==> 4/5 Role assignments (least privilege)"
SCOPE="/subscriptions/$SUB_ID"
for role in "Contributor" "Role Based Access Control Administrator" "Resource Policy Contributor"; do
  az role assignment create --assignee-object-id "$DEV_PRINCIPAL" --assignee-principal-type ServicePrincipal \
    --role "$role" --scope "$SCOPE" --output none
done
az role assignment create --assignee-object-id "$PROD_PRINCIPAL" --assignee-principal-type ServicePrincipal \
  --role "Reader" --scope "$SCOPE" --output none
for p in "$DEV_PRINCIPAL" "$PROD_PRINCIPAL"; do
  az role assignment create --assignee-object-id "$p" --assignee-principal-type ServicePrincipal \
    --role "Storage Blob Data Contributor" --scope "$SA_ID" --output none
done

echo "==> 5/5 Entra ID group for cluster administrators"
GROUP_ID="$(az ad group list --display-name railshack-aks-admins --query '[0].id' -o tsv)"
if [ -z "$GROUP_ID" ]; then
  GROUP_ID="$(az ad group create --display-name railshack-aks-admins --mail-nickname railshack-aks-admins --query id -o tsv)"
fi
az ad group member add --group "$GROUP_ID" --member-id "$ME" 2>/dev/null || true

cat <<OUT

==================== COPY THESE INTO GITHUB ====================
Repository  ->  Settings  ->  Secrets and variables  ->  Actions

Secrets (tab "Secrets"):
  AZURE_TENANT_ID          = $TENANT_ID
  AZURE_SUBSCRIPTION_ID    = $SUB_ID
  AZURE_CLIENT_ID_DEV      = $DEV_CLIENT
  AZURE_CLIENT_ID_PROD     = $PROD_CLIENT

Variables (tab "Variables"):
  TF_STATE_RG              = $STATE_RG
  TF_STATE_ACCOUNT         = $STATE_SA

Also put this in infra/envs/*/terraform.tfvars:
  aks_admin_group_object_id = "$GROUP_ID"
  subscription_id           = "$SUB_ID"
And in infra/envs/dr/terraform.tfvars:
  state_storage_account     = "$STATE_SA"
================================================================
OUT
