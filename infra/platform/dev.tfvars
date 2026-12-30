namespace_prefix      = "growthbook"
envoy_gateway_version = "v1.9.3"
api_image_name        = "growthbook-api"
frontend_image_name   = "growthbook-frontend"
image_tag             = "dev"

mongo_image         = "mongo:7.0.14"
mongo_storage_size  = "1Gi"
mongo_storage_class = "local-path"

mongo_resources = {
  cpu_request    = "100m"
  memory_request = "256Mi"
  cpu_limit      = "500m"
  memory_limit   = "512Mi"
}

app_origin           = "http://app.growthbook.local"
api_host             = "http://api.growthbook.local"
api_replicas         = 1
upload_storage_size  = "1Gi"
upload_storage_class = "local-path"

api_resources = {
  cpu_request    = "200m"
  memory_request = "512Mi"
  cpu_limit      = "1"
  memory_limit   = "2Gi"
}

frontend_replicas = 1

frontend_resources = {
  cpu_request    = "100m"
  memory_request = "256Mi"
  cpu_limit      = "1"
  memory_limit   = "1Gi"
}

app_hostname = "app.growthbook.local"
api_hostname = "api.growthbook.local"