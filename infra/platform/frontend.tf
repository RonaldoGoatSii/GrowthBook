resource "kubernetes_config_map_v1" "frontend" {
  metadata {
    name      = "frontend-config"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  data = {
    API_HOST                = var.api_host
    DISABLE_TELEMETRY       = "true"
    NEXT_TELEMETRY_DISABLED = "1"
  }
}

resource "kubernetes_deployment_v1" "frontend" {
  metadata {
    name      = "frontend"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
    labels = {
      app = "frontend"
    }
  }

  spec {
    replicas = var.frontend_replicas

    selector {
      match_labels = {
        app = "frontend"
      }
    }

    template {
      metadata {
        labels = {
          app = "frontend"
        }
      }

      spec {
        automount_service_account_token = false

        security_context {
          run_as_user     = 1000
          run_as_group    = 1000
          run_as_non_root = true
        }

        container {
          name              = "frontend"
          image             = "${var.frontend_image_name}:${var.image_tag}"
          image_pull_policy = "Never"

          port {
            container_port = 3000
          }

          env_from {
            config_map_ref {
              name = kubernetes_config_map_v1.frontend.metadata[0].name
            }
          }

          resources {
            requests = {
              cpu    = var.frontend_resources.cpu_request
              memory = var.frontend_resources.memory_request
            }
            limits = {
              cpu    = var.frontend_resources.cpu_limit
              memory = var.frontend_resources.memory_limit
            }
          }

          security_context {
            run_as_non_root            = true
            allow_privilege_escalation = false
          }

          readiness_probe {
            http_get {
              path = "/"
              port = 3000
            }
            initial_delay_seconds = 15
            period_seconds        = 10
            timeout_seconds       = 5
            failure_threshold     = 3
          }

          liveness_probe {
            http_get {
              path = "/"
              port = 3000
            }
            initial_delay_seconds = 90
            period_seconds        = 30
            timeout_seconds       = 10
            failure_threshold     = 10
          }
        }
      }
    }
  }

  depends_on = [
    null_resource.load_frontend,
    kubernetes_deployment_v1.api,
  ]
}

resource "kubernetes_service_v1" "frontend" {
  metadata {
    name      = "frontend"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  spec {
    selector = {
      app = "frontend"
    }

    port {
      name        = "http"
      port        = 3000
      target_port = 3000
    }
  }
}