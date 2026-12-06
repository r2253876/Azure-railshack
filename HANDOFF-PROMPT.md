# Handoff prompt (paste into a new Claude session to continue)

I have "RailShack on Azure" in `C:\Users\v-rchaudhari\Downloads\aks\railshack-azure` (connect that folder).
It is the 50-microservice RailShack project moved from AWS EKS to Azure AKS. Everything below is DONE:
- Terraform shared modules + envs (dev applied by pipeline; prod and dr are plan-only dry runs), bootstrap script.
- Helm chart with Azure mode (Key Vault CSI, Workload Identity, Istio mTLS/AuthZ, NetworkPolicies, OTel).
- GitOps (Argo CD) folder, GitHub Actions: ci, infra, platform-bootstrap, smoke-dev, promote, finops-schedule, dr-drill, security.
- Kit code changes (TLS PostgreSQL/Redis, trace headers, CORS), tested locally (50/50 services, smoke test passes).
- Runbook: docs/RailShack-Azure-Runbook.docx (sources in docs/runbook-src, build with `node build.js`).
Read docs/RailShack-Azure-Runbook.docx first, then help me with: <describe what you want next>.
