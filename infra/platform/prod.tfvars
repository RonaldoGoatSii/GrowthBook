mongo_image         = "mongo:7.0.14"
mongo_storage_size  = "1Gi"
mongo_storage_class = "local-path"

mongo_resources = {
  cpu_request    = "100m"
  memory_request = "256Mi"
  cpu_limit      = "500m"
  memory_limit   = "512Mi"
}