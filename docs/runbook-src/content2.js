const { H1, H2, H3, P, bullets, steps, code, callout, table } = require("./lib");

module.exports = () => [
  // ---------------- Part C ----------------
  H1("Part C – Build the dev infrastructure (Terraform)"),
  H2("C.1 What Terraform will create"),
  P("`infra/envs/dev/main.tf` calls the shared modules with dev sizes. The same modules build prod with prod sizes — that is what “shared modules per environment” means: one tested building block, different settings."),
  ...table(["Module", "Creates in dev", "Security built in"], [
    ["network", "VNet 10.10.0.0/16; subnets for AKS, private endpoints, PostgreSQL; NSGs; NAT gateway", "web ports open only to your IPs; private endpoint subnet accepts only VNet traffic"],
    ["private-dns", "3 private DNS zones (Key Vault, Redis, PostgreSQL) linked to the VNet", "data services resolve to private IPs only"],
    ["monitoring", "Log Analytics (30 days, 2 GB/day cap), App Insights, Azure Monitor workspace, Prometheus collection rule, action group, 4 alert rules", "audit logs of every data service collected"],
    ["acr", "Container registry (Basic)", "admin user off, anonymous pull off; CI may only push"],
    ["keyvault", "Key Vault with private endpoint", "RBAC, purge protection, 90-day soft delete, default-deny firewall, audit logs"],
    ["aks", "AKS cluster, system pool, Spot pool, Istio add-on, Key Vault CSI, Workload Identity, Azure Policy, Container Insights, managed Prometheus, VPA, image cleaner", "Entra ID login only (local accounts off), Azure RBAC, Cilium network policy, auto patching in a Sunday window"],
    ["workload-identity", "Managed identity trusted by 4 Kubernetes service accounts", "no secrets: short-lived tokens; read-only access to Key Vault secrets"],
    ["postgres", "PostgreSQL 16 Flexible Server B1ms, database `railshack`", "no public access, TLS 1.2+, random 32-char password stored only in Key Vault"],
    ["redis", "Azure Managed Redis B0 + private endpoint", "TLS only (port 10000), public access disabled, key stored in Key Vault"],
    ["finops", "Monthly budget with 4 alert thresholds; cost anomaly alert", "—"],
    ["policy", "Allowed regions (India), tag inheritance, Pod Security (audit)", "governance and cost tags on every resource"],
  ], [1600, 4200, 3200]),
  H2("C.2 Run it"),
  ...steps([
    "GitHub → **Actions** → **Infra** → the run from your first push → job **Plan dev** → open the step `terraform plan`. Read it: about 60–70 resources `will be created`, nothing destroyed.",
    "If you added `INFRACOST_API_KEY`, the run summary shows the **estimated monthly cost** of dev.",
    "Job **Apply dev** shows **Review deployments** → tick `dev` → **Approve and deploy**.",
    "Wait 20–35 minutes. AKS and Managed Redis take the longest.",
  ]),
  callout("check", "The run is green. Its summary says “dev is ready” and shows the values for `ACR_NAME` and `ACR_LOGIN_SERVER`. A new pull request **gitops(dev): update values from Terraform outputs** is open."),
  ...steps([
    "Settings → Secrets and variables → Actions → **Variables**: set `ACR_NAME` and `ACR_LOGIN_SERVER` to the values from the run summary.",
    "Open the pull request **gitops(dev): update values…**, check the file (registry, Key Vault name, identity id, Redis address — no secrets), approve and **merge** it.",
  ]),
  H2("C.3 Look at what you built"),
  ...steps([
    "Portal → Resource groups → `rg-railshack-dev-cin`. You should see the cluster, database, Redis, Key Vault, registry, Log Analytics, App Insights and network resources. Click **Tags**: every resource has `application`, `environment`, `owner`, `cost-center`.",
    { t: "Connect `kubectl` to the cluster with your Entra ID account:", code: "az aks get-credentials -g rg-railshack-dev-cin -n aks-railshack-dev-cin\nkubelogin convert-kubeconfig -l azurecli\nkubectl get nodes" },
    { t: "Check the add-ons are running:", code: "kubectl get pods -n aks-istio-system        # istiod\nkubectl get svc  -n aks-istio-ingress       # external gateway with a public IP\nkubectl get pods -n kube-system | findstr \"secrets-store ama-metrics azure-policy\"" },
  ]),
  callout("why", "`kubectl` works only from the IPs in `admin_ip_ranges` and only for members of `railshack-aks-admins`: the API server checks both. There is no admin certificate to steal, because local accounts are disabled."),

  // ---------------- Part D ----------------
  H1("Part D – Platform and first deployment"),
  H2("D.1 Build the 50 images"),
  ...steps([
    "Actions → **CI** → **Run workflow** → branch `main`, tick **Rebuild all 50 images** → Run.",
    "Wait ~15 minutes. Jobs: plan → test (all 50 services + smoke test) → helm → build (50 parallel jobs) → retag → release-dev.",
  ]),
  callout("check", "Portal → the registry → Repositories shows 50 `railshack/railshack-<service>` repositories with a `sha-xxxxxxx` tag. In the repository, `gitops/envs/dev/image-tag.yaml` now says `tag: sha-xxxxxxx` (committed by `railshack-ci`)."),
  callout("why", "Each image has an SBOM (the list of everything inside it) and a provenance record attached, is scanned by Trivy (results in the Security tab), and is **signed with cosign** using the workflow's own GitHub identity. Later, the Promote workflow refuses any image that was not signed by this repository's CI."),
  H2("D.2 Install Argo CD"),
  ...steps([
    "Actions → **Platform bootstrap** → Run workflow → environment `dev`, Argo CD version: the latest `v3.x` from github.com/argoproj/argo-cd/releases → Run. Approve the `dev` environment.",
    "The job installs Argo CD inside the cluster (through `az aks command invoke`, so the runner never needs cluster credentials), adds the read-only deploy key, the AppProject and the root app, then waits until everything is **Synced** and **Healthy** (5–10 minutes).",
  ]),
  H2("D.3 Open the Argo CD screen"),
  ...code(`kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" > pw.b64
certutil -decode pw.b64 pw.txt & type pw.txt & del pw.b64 pw.txt
kubectl port-forward svc/argocd-server -n argocd 8080:443`),
  P("Open https://localhost:8080 (accept the certificate warning), user `admin`, the password printed above. You should see `root-dev`, `platform-dev` and `railshack-dev`, all green."),
  callout("warn", "Change the admin password at once (User Info → Update password), or better, set up Entra ID single sign-on (Part G, hardening list) and disable the admin user."),
  H2("D.4 Check the services"),
  ...code(`kubectl get pods -n railshack                 # 50 pods + otel-collector, READY 2/2 (app + Istio sidecar)
kubectl get secret railshack-azure -n railshack  # created from Key Vault by the CSI driver
kubectl get peerauthentication,authorizationpolicy -n railshack
kubectl get networkpolicy -n railshack`),
  callout("check", "Every app pod shows **2/2** (the second container is the Istio sidecar). If a data service (auth, pnr, booking-history) is stuck in ContainerCreating, see Part K: it is almost always the Key Vault access or firewall."),
  H2("D.5 Open RailShack"),
  ...code(`kubectl get svc aks-istio-ingressgateway-external -n aks-istio-ingress -o jsonpath="{.status.loadBalancer.ingress[0].ip}"`),
  P("Open `http://<that IP>` in your browser (it works only from your allowed IP). Sign in with the demo account `devopsshack` / `devopsshack`, search NDLS → BSB, book a ticket, open My Trips."),
  H2("D.6 Run the automatic smoke test"),
  P("Actions → **Smoke test (dev)** → Run workflow. It allows the runner's IP for a few minutes, runs the same end-to-end test as CI (health of all 50, sign-up, search, book, PNR, My Trips, cancel) through the real gateway, then removes the rule. From now on it also runs 5 minutes after every successful CI on `main`."),

  // ---------------- Part E ----------------
  H1("Part E – Everyday delivery (CI/CD with GitOps)"),
  H2("E.1 Change code"),
  ...steps([
    { t: "Create a branch, change something, push:", code: "git checkout -b feature/sale-banner\n# edit services/config/main.go or gitops/envs/dev/values.yaml\ngit add . ; git commit -m \"feat: sale banner\" ; git push -u origin feature/sale-banner" },
    "GitHub shows **Compare & pull request** → create the PR. Checks run: tests, Helm and GitOps validation, CodeQL, Gitleaks, dependency review (and Terraform plan + cost if you touched `infra/`).",
    "When the checks are green and a reviewer approves, **Squash and merge**.",
    "CI on `main` builds only the changed images, signs and pushes them, and commits the new tag to `gitops/envs/dev/image-tag.yaml`. Argo CD deploys within ~3 minutes. The smoke test runs 5 minutes later.",
  ]),
  H2("E.2 Roll back"),
  P("Open the commit `deploy(dev): sha-…` you want to undo → **Revert** → merge the revert PR. Argo CD goes back to the previous tag. For an emergency, you can also press **History and rollback** in Argo CD, but then Argo CD and Git disagree until you revert in Git."),
  H2("E.3 Promote to production (when prod exists)"),
  ...steps([
    "Actions → **Promote to prod** → Run workflow → tag that passed dev (for example `sha-1a2b3c4`).",
    "An approver for the `prod` environment approves. The job verifies the cosign signature of all 50 images, copies them to the prod registry, and opens a PR changing `gitops/envs/prod/image-tag.yaml`.",
    "The change advisory / release manager reviews and merges. Argo CD in prod shows OutOfSync; an operator presses **Sync** (prod has no automatic sync on purpose).",
  ]),
  callout("note", "Today prod is a dry run: the copy step is skipped (no `PROD_ACR_NAME` variable) and merging the PR only changes Git. Practising this flow now means go-live day is routine."),

  // ---------------- Part F ----------------
  H1("Part F – Observability: logs, metrics, traces, alerts"),
  ...table(["Question", "Where to look", "How"], [
    ["Why did a request fail?", "Application Insights → **Transaction search** / **Failures**", "Istio sends a span for every hop; one booking shows ~30 services in one timeline."],
    ["Which service calls which?", "Application Insights → **Application map**", "built from the traces automatically"],
    ["What did a pod log?", "Log Analytics → Logs (KQL)", "query below"],
    ["Is a service slow or failing?", "Azure Monitor workspace → Prometheus explorer, or Managed Grafana", "PromQL below"],
    ["Is the cluster healthy?", "AKS → **Insights** (Container Insights)", "nodes, pods, restarts, CPU/memory"],
    ["Who changed what in Azure?", "Activity log; Key Vault / ACR / PostgreSQL audit logs in Log Analytics", "—"],
  ], [2300, 3300, 3400]),
  H3("Useful queries"),
  P("Errors in the last hour (Log Analytics → Logs):"),
  ...code(`ContainerLogV2
| where TimeGenerated > ago(1h) and PodNamespace == "railshack"
| where LogMessage has '"status":5'
| project TimeGenerated, ContainerName, LogMessage
| order by TimeGenerated desc`),
  P("Follow one request across all services by its request id:"),
  ...code(`ContainerLogV2
| where LogMessage has "<request-id>"
| project TimeGenerated, ContainerName, LogMessage`),
  P("Error rate per service (Prometheus explorer):"),
  ...code(`sum by (destination_workload) (rate(istio_requests_total{destination_workload_namespace="railshack",response_code=~"5.."}[5m]))
/ sum by (destination_workload) (rate(istio_requests_total{destination_workload_namespace="railshack"}[5m]))`),
  H3("Alerts already configured"),
  ...bullets([
    "**RailShackHighErrorRate** – more than 5% of requests to a service fail for 5 minutes.",
    "**RailShackSlowResponses** – p95 response time above 1 second for 10 minutes.",
    "**RailShackPodCrashLooping** – a pod restarted more than 3 times in 15 minutes.",
    "**RailShackPodsPending** – pods cannot be scheduled for 15 minutes (quota or capacity).",
    "Budget at 50/80/100% and forecast 110%; cost anomaly (daily).",
  ]),
  callout("tip", "Grafana dashboards: dev does not run Azure Managed Grafana (FinOps). When you need it: `az grafana create -g rg-railshack-dev-cin -n grafana-railshack-dev`, link it to the Azure Monitor workspace (Grafana → Configuration → Azure Monitor), then import the four JSON files in `helm/railshack/dashboards/`. Delete it when finished."),
];
