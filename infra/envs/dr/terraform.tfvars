# DR settings (dry run, like prod).
subscription_id           = "<prod-subscription-id>"
state_storage_account     = "<printed by bootstrap.sh>"
owner_email               = "<you@company.com>"
alert_emails              = ["<oncall@company.com>"]
aks_admin_group_object_id = "<object id of the railshack-aks-admins group>"
istio_revision            = "asm-1-27"
enable_pg_replica         = false
failover_active           = false
