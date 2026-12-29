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

resource "null_resource" "fix_cni" {
  triggers = {
    cluster_id = minikube_cluster.this.id
  }

  provisioner "local-exec" {
    interpreter = [var.shell, "-c"]
    command     = "${path.module}/../../scripts/fix-cni.sh ${minikube_cluster.this.cluster_name}"
  }
}