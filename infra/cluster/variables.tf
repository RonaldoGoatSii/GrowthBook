variable "kubernetes_version" {
  description = "Kubernetes version for the minikube cluster"
  type        = string
}

variable "cluster_name_prefix" {
  description = "Prefix of the cluster name; the workspace name is appended"
  type        = string
}

variable "nodes" {
  description = "Number of nodes in the cluster"
  type        = number
}

variable "cpus" {
  description = "CPUs per node"
  type        = number
}

variable "memory" {
  description = "Memory per node, for example 4096mb"
  type        = string
}

variable "shell" {
  description = "Shell used to run scripts/fix-cni.sh"
  type        = string
  default     = "bash"
}