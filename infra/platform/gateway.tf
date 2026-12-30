resource "kubernetes_manifest" "gateway_class" {
  manifest = {
    apiVersion = "gateway.networking.k8s.io/v1"
    kind       = "GatewayClass"
    metadata = {
      name = "envoy-${kubernetes_namespace_v1.app.metadata[0].name}"
    }
    spec = {
      controllerName = "gateway.envoyproxy.io/gatewayclass-controller"
    }
   
  }
   depends_on = [helm_release.envoy_gateway]
}

resource "kubernetes_manifest" "gateway" {
  manifest = {
    apiVersion = "gateway.networking.k8s.io/v1"
    kind       = "Gateway"
    metadata = {
      name      = "growthbook"
      namespace = kubernetes_namespace_v1.app.metadata[0].name
    }
    spec = {
      gatewayClassName = kubernetes_manifest.gateway_class.manifest.metadata.name
      listeners = [{
        name     = "http"
        protocol = "HTTP"
        port     = 80
        allowedRoutes = {
          namespaces = { from = "Same" }
        }
      }]
    }
    
  }
  depends_on = [helm_release.envoy_gateway]
}

resource "kubernetes_manifest" "route_frontend" {
  manifest = {
    apiVersion = "gateway.networking.k8s.io/v1"
    kind       = "HTTPRoute"
    metadata = {
      name      = "frontend"
      namespace = kubernetes_namespace_v1.app.metadata[0].name
    }
    spec = {
      parentRefs = [{ name = "growthbook" }]
      hostnames  = [var.app_hostname]
      rules = [{
        backendRefs = [{ name = "frontend", port = 3000 }]
      }]
    }
    
  }
  depends_on = [helm_release.envoy_gateway]
}

resource "kubernetes_manifest" "route_api" {
  manifest = {
    apiVersion = "gateway.networking.k8s.io/v1"
    kind       = "HTTPRoute"
    metadata = {
      name      = "api"
      namespace = kubernetes_namespace_v1.app.metadata[0].name
    }
    spec = {
      parentRefs = [{ name = "growthbook" }]
      hostnames  = [var.api_hostname]
      rules = [{
        backendRefs = [{ name = "api", port = 3100 }]
      }]
    }
    
  }
  depends_on = [helm_release.envoy_gateway]
}