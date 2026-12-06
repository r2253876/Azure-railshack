<!--
  RailShack on Azure — based on "RailShack · 50 Microservices Project" by DevOps Shack (Aditya Jaiswal)
  https://devopsshack.com · https://www.youtube.com/@devopsshack · Apache-2.0 (see LICENSE and NOTICE)
  Modified: moved from AWS EKS to Azure AKS with Terraform, Argo CD, Istio, Key Vault and FinOps.
-->

# RailShack on Azure

An IRCTC-style train booking platform made of **50 microservices** (Go, Node.js, Python, Java),
running on **Azure Kubernetes Service** with enterprise security, GitOps and FinOps built in.

> **Start here:** `docs/RailShack-Azure-Runbook.docx` — a step-by-step runbook written for someone
> new to DevOps. Follow it in order.

## What is in this repository

| Folder | What it is |
|---|---|
| `services/` | the 50 microservices, one folder each (code + Dockerfile) |
| `libs/` | shared code per language: health checks, metrics, logs, TLS database/cache clients, tracing headers |
| `helm/railshack/` | one Helm chart that deploys all 50 services (+ Istio, network policies, Key Vault secrets) |
| `infra/` | Terraform: shared modules + `envs/dev` (deployed), `envs/prod` and `envs/dr` (dry run) |
| `gitops/` | what Argo CD deploys into each cluster |
| `.github/workflows/` | CI, Infra, Platform bootstrap, Smoke test, Promote, FinOps schedule, DR drill, Security |
| `scripts/` | smoke test, CI helpers, Azure helper scripts |
| `loadtest/` | k6 "Black Friday" load test |
| `docs/` | runbook and architecture diagrams |

## Azure services used

AKS (Istio add-on, Cilium, Workload Identity, Key Vault CSI, Azure Policy) · Azure Container Registry ·
Azure Database for PostgreSQL Flexible Server · Azure Managed Redis · Key Vault · Log Analytics ·
Application Insights · Azure Monitor managed Prometheus · NAT Gateway · Azure Firewall (prod) ·
Application Gateway WAF_v2 (prod) · Cost Management budgets, anomaly alerts and exports · Microsoft Defender for Cloud.

## Environments

| Environment | Region | Status |
|---|---|---|
| dev | Central India | deployed by the Infra workflow ("basic dev", stopped at night by the FinOps schedule) |
| prod | Central India | **dry run**: `terraform plan` + Infracost cost estimate only |
| dr | South India | **dry run**: standby design for prod; DR drills run against dev |

## License and attribution

Based on **RailShack by DevOps Shack** (https://devopsshack.com, https://www.youtube.com/@devopsshack),
licensed under the Apache License 2.0. The NOTICE file is kept as required. Files changed for Azure carry
a "Modified for Azure" note at the top.
