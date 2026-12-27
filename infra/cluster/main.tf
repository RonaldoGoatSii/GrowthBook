provider "minikube" {
  kubernetes_version = var.kubernetes_version
}

resource "minikube_cluster" "this" {
  driver       = "docker"
  cluster_name = "${var.cluster_name_prefix}-${terraform.workspace}"
  nodes        = var.nodes
  cni          = "calico"
  cpus         = var.cpus
  memory       = var.memory

  addons = [
    "storage-provisioner-rancher",
  ]
}