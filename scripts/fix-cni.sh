#!/usr/bin/env bash
set -euo pipefail

profile="$1"

minikube ssh -p "$profile" -- "sudo rm -f /etc/cni/net.d/*podman*; sudo ip link delete cni-podman0 2>/dev/null || true"
minikube kubectl -p "$profile" -- -n kube-system rollout restart daemonset/calico-node
minikube kubectl -p "$profile" -- -n kube-system rollout status daemonset/calico-node --timeout=180s
minikube kubectl -p "$profile" -- -n kube-system rollout restart deployment/coredns
minikube kubectl -p "$profile" -- -n kube-system rollout status deployment/coredns --timeout=180s