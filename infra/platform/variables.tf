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