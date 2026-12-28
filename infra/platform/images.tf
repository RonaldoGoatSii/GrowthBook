locals {
  cluster_name = data.terraform_remote_state.cluster.outputs.cluster_name
}

resource "docker_image" "api" {
  name         = "${var.api_image_name}:${var.image_tag}"
  keep_locally = true

  build {
    context    = "${path.module}/../.."
    dockerfile = "api/Dockerfile"
  }
}

resource "docker_image" "frontend" {
  name         = "${var.frontend_image_name}:${var.image_tag}"
  keep_locally = true

  build {
    context    = "${path.module}/../.."
    dockerfile = "frontend/Dockerfile"
  }
}

resource "null_resource" "load_api" {
  triggers = {
    image_id = docker_image.api.image_id
    cluster  = local.cluster_name
  }

  provisioner "local-exec" {
    interpreter = [var.shell, "-c"]
    command     = "${path.module}/../../scripts/load-image.sh ${local.cluster_name} ${docker_image.api.name}"
  }
}

resource "null_resource" "load_frontend" {
  triggers = {
    image_id = docker_image.frontend.image_id
    cluster  = local.cluster_name
  }

  provisioner "local-exec" {
    interpreter = [var.shell, "-c"]
    command     = "${path.module}/../../scripts/load-image.sh ${local.cluster_name} ${docker_image.frontend.name}"
  }
}