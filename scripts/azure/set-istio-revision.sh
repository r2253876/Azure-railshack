#!/usr/bin/env bash
# Set the Istio add-on revision everywhere it appears (Terraform + GitOps).
#   ./scripts/azure/set-istio-revision.sh asm-1-27
set -euo pipefail
rev="${1:?usage: set-istio-revision.sh asm-1-NN}"
sed -i -E "s/asm-1-[0-9]+/${rev}/g" infra/envs/*/terraform.tfvars gitops/platform/overlays/*/kustomization.yaml
echo "Istio revision set to ${rev}. Commit and push."
