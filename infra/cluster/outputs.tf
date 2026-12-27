output "cluster_name" {
  description = "Name of the minikube profile"
  value       = minikube_cluster.this.cluster_name
}

output "host" {
  description = "API server address"
  value       = minikube_cluster.this.host
}

output "client_certificate" {
  description = "Client certificate"
  value       = minikube_cluster.this.client_certificate
  sensitive   = true
}

output "client_key" {
  description = "Client key"
  value       = minikube_cluster.this.client_key
  sensitive   = true
}

output "cluster_ca_certificate" {
  description = "Cluster CA certificate"
  value       = minikube_cluster.this.cluster_ca_certificate
  sensitive   = true
}