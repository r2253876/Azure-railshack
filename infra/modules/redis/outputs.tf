# RailShack on Azure · based on RailShack by DevOps Shack (Apache-2.0). Modified for Azure.
output "id" { value = azapi_resource.cluster.id }
output "host" { value = azapi_resource.cluster.output.properties.hostName }
output "address" { value = "${azapi_resource.cluster.output.properties.hostName}:10000" }
