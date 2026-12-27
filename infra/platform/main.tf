resource "kubernetes_namespace_v1" "app" {
  metadata {
    name = "${var.namespace_prefix}-${terraform.workspace}"
  }
}

resource "helm_release" "envoy_gateway" {
  name             = "envoy-gateway"
  chart            = "oci://docker.io/envoyproxy/gateway-helm"
  version          = var.envoy_gateway_version
  namespace        = "envoy-gateway-system"
  create_namespace = true
}