resource "kubernetes_config_map_v1" "api" {
  metadata {
    name      = "api-config"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  data = {
    NODE_ENV                = "production"
    APP_ORIGIN              = var.app_origin
    API_HOST                = var.api_host
    UPLOAD_METHOD           = "local"
    IS_CLOUD                = "false"
    ALLOW_SELF_ORG_CREATION = "true"
    DISABLE_TELEMETRY       = "true"
  }
}

resource "kubernetes_secret_v1" "api" {
  metadata {
    name      = "api-secrets"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  data = {
    MONGODB_URI    = "mongodb://${var.mongo_user}:${urlencode(var.mongo_password)}@${kubernetes_service_v1.mongo.metadata[0].name}:27017/growthbook?authSource=admin"
    JWT_SECRET     = var.jwt_secret
    ENCRYPTION_KEY = var.encryption_key
  }
}

resource "kubernetes_persistent_volume_claim_v1" "uploads" {
  metadata {
    name      = "api-uploads"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  spec {
    access_modes       = ["ReadWriteOnce"]
    storage_class_name = var.upload_storage_class

    resources {
      requests = {
        storage = var.upload_storage_size
      }
    }
  }

  wait_until_bound = false
}

resource "kubernetes_deployment_v1" "api" {
  metadata {
    name      = "api"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
    labels = {
      app = "api"
    }
  }

  spec {
    replicas = var.api_replicas

    selector {
      match_labels = {
        app = "api"
      }
    }

    template {
      metadata {
        labels = {
          app = "api"
        }
      }

      spec {
        automount_service_account_token = false

        security_context {
          run_as_user     = 1000
          run_as_group    = 1000
          fs_group        = 1000
          run_as_non_root = true
        }

        container {
          name              = "api"
          image             = "${var.api_image_name}:${var.image_tag}"
          image_pull_policy = "Never"

          port {
            container_port = 3100
          }

          env_from {
            config_map_ref {
              name = kubernetes_config_map_v1.api.metadata[0].name
            }
          }

          env_from {
            secret_ref {
              name = kubernetes_secret_v1.api.metadata[0].name
            }
          }

          resources {
            requests = {
              cpu    = var.api_resources.cpu_request
              memory = var.api_resources.memory_request
            }
            limits = {
              cpu    = var.api_resources.cpu_limit
              memory = var.api_resources.memory_limit
            }
          }

          security_context {
            run_as_non_root            = true
            allow_privilege_escalation = false
          }

          readiness_probe {
            http_get {
              path = "/healthcheck"
              port = 3100
            }
            initial_delay_seconds = 15
            period_seconds        = 10
            timeout_seconds       = 3
            failure_threshold     = 3
          }

          liveness_probe {
            http_get {
              path = "/healthcheck"
              port = 3100
            }
            initial_delay_seconds = 120
            period_seconds        = 30
            timeout_seconds       = 10
            failure_threshold     = 10
          }

          volume_mount {
            name       = "uploads"
            mount_path = "/app/packages/back-end/uploads"
          }
        }

        volume {
          name = "uploads"

          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim_v1.uploads.metadata[0].name
          }
        }
      }
    }
  }

  depends_on = [
    null_resource.load_api,
    kubernetes_stateful_set_v1.mongo,
  ]
}

resource "kubernetes_service_v1" "api" {
  metadata {
    name      = "api"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  spec {
    selector = {
      app = "api"
    }

    port {
      name        = "http"
      port        = 3100
      target_port = 3100
    }
  }
}