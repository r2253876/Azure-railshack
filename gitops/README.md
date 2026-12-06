# gitops/ — what Argo CD deploys

Argo CD runs inside each AKS cluster and keeps it identical to this folder (pull model:
nothing outside the cluster needs Kubernetes credentials).

```
gitops/
├── bootstrap/            applied ONCE by the "Platform bootstrap" workflow
│   ├── project.yaml      AppProject: which repo and namespaces RailShack may use
│   ├── root-dev.yaml     "app of apps" for dev  -> gitops/apps/dev
│   └── root-prod.yaml    "app of apps" for prod -> gitops/apps/prod
├── apps/<env>/           one Argo CD Application per component
│   ├── platform.yaml     namespace, metrics scraping, Istio tracing (kustomize)
│   └── railshack.yaml    the Helm chart helm/railshack + the env values below
├── envs/<env>/
│   ├── values.yaml       hand-written settings for the environment
│   ├── infra-values.yaml generated from Terraform outputs (pipeline opens a PR)
│   └── image-tag.yaml    the release to run (CI updates dev; prod changes only by PR)
└── platform/             kustomize base + overlays per environment
```

Change anything here with a pull request; Argo CD applies it within ~3 minutes after merge.
