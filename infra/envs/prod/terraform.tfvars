# PROD settings (dry run). Fill in the <...> values. Nothing here is a secret.
subscription_id           = "<prod-subscription-id>"   # can be the same as dev while learning
dev_subscription_id       = "<dev-subscription-id>"
owner_email               = "<you@company.com>"
alert_emails              = ["<oncall@company.com>"]
aks_admin_group_object_id = "<object id of the railshack-aks-admins group>"
istio_revision            = "asm-1-27"
app_host_name             = "railshack.example.com"
firewall_sku              = "Standard"   # "Premium" adds TLS inspection + IDPS (recommended for payments)
monthly_budget            = 6000
# regulatory_initiative_display_name = "CIS Microsoft Azure Foundations Benchmark v2.0.0"
