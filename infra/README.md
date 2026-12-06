# infra/ — Terraform for RailShack on Azure

```
infra/
├── bootstrap/bootstrap.sh   one-time: state storage, GitHub OIDC identities, admin group
├── modules/                 shared building blocks, used by every environment
│   ├── network              VNet, subnets, NSGs, NAT gateway or firewall route
│   ├── private-dns          private DNS zones linked to VNets
│   ├── aks                  AKS + Istio + Workload Identity + Key Vault CSI + Policy + monitoring
│   ├── workload-identity    managed identity trusted by Kubernetes service accounts
│   ├── postgres             PostgreSQL Flexible Server (private, TLS, HA optional)
│   ├── redis                Azure Managed Redis (private endpoint, TLS)
│   ├── keyvault             Key Vault (RBAC, purge protection, private endpoint)
│   ├── acr                  Container Registry
│   ├── monitoring           Log Analytics, App Insights, managed Prometheus, alerts
│   ├── appgw-waf            Application Gateway WAF_v2 (prod)
│   ├── hub                  hub VNet + Azure Firewall (prod)
│   ├── finops               budget, anomaly alert, cost export
│   └── policy               Azure Policy guard-rails
└── envs/
    ├── dev                  APPLIED by the pipeline ("basic dev")
    ├── prod                 PLAN ONLY (dry run) + Infracost
    └── dr                   PLAN ONLY: South India standby for prod
```

Read the runbook (docs/RailShack-Azure-Runbook.docx) before running anything.
