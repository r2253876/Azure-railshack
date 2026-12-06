# DEV settings. Fill in the <...> values (runbook Part B, step B6). Nothing here is a secret.
subscription_id           = "<your-subscription-id>"
owner_email               = "<you@company.com>"
admin_ip_ranges           = ["<your-public-ip>/32"]
aks_admin_group_object_id = "<object id of the railshack-aks-admins group>"
istio_revision            = "asm-1-27"   # replace with the newest from: az aks mesh get-revisions -l centralindia -o table
monthly_budget            = 400
