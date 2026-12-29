resource "kubernetes_secret_v1" "mongo" {
  metadata {
    name      = "mongo-credentials"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  data = {
    MONGO_INITDB_ROOT_USERNAME = var.mongo_user
    MONGO_INITDB_ROOT_PASSWORD = var.mongo_password
  }
}

resource "kubernetes_service_v1" "mongo" {
  metadata {
    name      = "mongo"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  spec {
    cluster_ip = "None"
    selector = {
      app = "mongo"
    }

    port {
      name        = "mongo"
      port        = 27017
      target_port = 27017
    }
  }
}

resource "kubernetes_stateful_set_v1" "mongo" {
  metadata {
    name      = "mongo"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  spec {
    service_name = kubernetes_service_v1.mongo.metadata[0].name
    replicas     = 1

    selector {
      match_labels = {
        app = "mongo"
      }
    }

    template {
      metadata {
        labels = {
          app = "mongo"
        }
      }

      spec {
        container {
          name  = "mongo"
          image = var.mongo_image

          port {
            container_port = 27017
          }

          env_from {
            secret_ref {
              name = kubernetes_secret_v1.mongo.metadata[0].name
            }
          }

          resources {
            requests = {
              cpu    = var.mongo_resources.cpu_request
              memory = var.mongo_resources.memory_request
            }
            limits = {
              cpu    = var.mongo_resources.cpu_limit
              memory = var.mongo_resources.memory_limit
            }
          }

          readiness_probe {
            exec {
              command = ["mongosh", "--quiet", "--eval", "db.adminCommand('ping').ok"]
            }
            initial_delay_seconds = 10
            period_seconds        = 10
            timeout_seconds       = 5
          }

          liveness_probe {
            exec {
              command = ["mongosh", "--quiet", "--eval", "db.adminCommand('ping').ok"]
            }
            initial_delay_seconds = 40
            period_seconds        = 20
            timeout_seconds       = 5
            failure_threshold     = 6
          }

          volume_mount {
            name       = "data"
            mount_path = "/data/db"
          }
        }
      }
    }

    volume_claim_template {
      metadata {
        name = "data"
      }

      spec {
        access_modes       = ["ReadWriteOnce"]
        storage_class_name = var.mongo_storage_class

        resources {
          requests = {
            storage = var.mongo_storage_size
          }
        }
      }
    }
  }
}