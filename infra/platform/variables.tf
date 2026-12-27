variable "namespace_prefix" {
  description = "Prefix of the application namespace; the workspace name is appended"
  type        = string
}

variable "envoy_gateway_version" {
  description = "Version of the Envoy Gateway Helm chart"
  type        = string
}