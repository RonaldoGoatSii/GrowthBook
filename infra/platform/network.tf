resource "kubernetes_network_policy_v1" "deny_all_ingress" {
  metadata {
    name      = "deny-all-ingress"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  spec {
    pod_selector {}
    policy_types = ["Ingress"]
  }
}

resource "kubernetes_network_policy_v1" "allow_gateway_to_frontend" {
  metadata {
    name      = "allow-gateway-to-frontend"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  spec {
    pod_selector {
      match_labels = {
        app = "frontend"
      }
    }
    policy_types = ["Ingress"]

    ingress {
      from {
        namespace_selector {
          match_labels = {
            "kubernetes.io/metadata.name" = "envoy-gateway-system"
          }
        }
      }
      ports {
        port     = 3000
        protocol = "TCP"
      }
    }
  }
}

resource "kubernetes_network_policy_v1" "allow_gateway_to_api" {
  metadata {
    name      = "allow-gateway-to-api"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  spec {
    pod_selector {
      match_labels = {
        app = "api"
      }
    }
    policy_types = ["Ingress"]

    ingress {
      from {
        namespace_selector {
          match_labels = {
            "kubernetes.io/metadata.name" = "envoy-gateway-system"
          }
        }
      }
      ports {
        port     = 3100
        protocol = "TCP"
      }
    }
  }
}

resource "kubernetes_network_policy_v1" "allow_frontend_to_api" {
  metadata {
    name      = "allow-frontend-to-api"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  spec {
    pod_selector {
      match_labels = {
        app = "api"
      }
    }
    policy_types = ["Ingress"]

    ingress {
      from {
        pod_selector {
          match_labels = {
            app = "frontend"
          }
        }
      }
      ports {
        port     = 3100
        protocol = "TCP"
      }
    }
  }
}

resource "kubernetes_network_policy_v1" "allow_api_to_mongo" {
  metadata {
    name      = "allow-api-to-mongo"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  spec {
    pod_selector {
      match_labels = {
        app = "mongo"
      }
    }
    policy_types = ["Ingress"]

    ingress {
      from {
        pod_selector {
          match_labels = {
            app = "api"
          }
        }
      }
      ports {
        port     = 27017
        protocol = "TCP"
      }
    }
  }
}

resource "kubernetes_network_policy_v1" "allow_dns_egress" {
  metadata {
    name      = "allow-dns-egress"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  spec {
    pod_selector {}
    policy_types = ["Egress"]

    egress {
      to {
        namespace_selector {
          match_labels = {
            "kubernetes.io/metadata.name" = "kube-system"
          }
        }
      }
      ports {
        port     = 53
        protocol = "UDP"
      }
      ports {
        port     = 53
        protocol = "TCP"
      }
    }
  }
}