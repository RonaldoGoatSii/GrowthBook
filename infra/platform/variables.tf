variable "namespace_prefix" {
  description = "Prefix of the application namespace; the workspace name is appended"
  type        = string
}

variable "envoy_gateway_version" {
  description = "Version of the Envoy Gateway Helm chart"
  type        = string
}

variable "docker_host" {
  description = "Docker daemon address; null uses the DOCKER_HOST environment variable or the default socket"
  type        = string
  default     = null
}

variable "api_image_name" {
  description = "Name of the API image"
  type        = string
}

variable "frontend_image_name" {
  description = "Name of the frontend image"
  type        = string
}

variable "image_tag" {
  description = "Tag of the application images"
  type        = string
}

variable "shell" {
  description = "Shell used to run scripts/load-image.sh"
  type        = string
  default     = "bash"
}

variable "mongo_user" {
  description = "MongoDB root username"
  type        = string
  sensitive   = true
}

variable "mongo_password" {
  description = "MongoDB root password"
  type        = string
  sensitive   = true
}

variable "jwt_secret" {
  description = "GrowthBook JWT signing key"
  type        = string
  sensitive   = true
}

variable "encryption_key" {
  description = "GrowthBook data source encryption key"
  type        = string
  sensitive   = true
}

variable "mongo_image" {
  description = "MongoDB image"
  type        = string
}

variable "mongo_storage_size" {
  description = "Size of the MongoDB volume"
  type        = string
}

variable "mongo_storage_class" {
  description = "StorageClass of the MongoDB volume"
  type        = string
}

variable "mongo_resources" {
  description = "Requests and limits of the MongoDB container"
  type = object({
    cpu_request    = string
    memory_request = string
    cpu_limit      = string
    memory_limit   = string
  })
}

variable "app_origin" {
  description = "Public URL of the frontend, used by the API for CORS"
  type        = string
}

variable "api_host" {
  description = "Public URL of the API, used by the browser through the frontend"
  type        = string
}

variable "api_replicas" {
  description = "Number of API replicas"
  type        = number
}

variable "api_resources" {
  description = "Requests and limits of the API container"
  type = object({
    cpu_request    = string
    memory_request = string
    cpu_limit      = string
    memory_limit   = string
  })
}

variable "upload_storage_size" {
  description = "Size of the API uploads volume"
  type        = string
}

variable "upload_storage_class" {
  description = "StorageClass of the API uploads volume"
  type        = string
}

variable "frontend_replicas" {
  description = "Number of frontend replicas"
  type        = number
}

variable "frontend_resources" {
  description = "Requests and limits of the frontend container"
  type = object({
    cpu_request    = string
    memory_request = string
    cpu_limit      = string
    memory_limit   = string
  })
}

variable "app_hostname" {
  description = "Public hostname of the frontend"
  type        = string
}

variable "api_hostname" {
  description = "Public hostname of the API"
  type        = string
}