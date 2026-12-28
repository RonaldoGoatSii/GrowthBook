#!/usr/bin/env bash
set -euo pipefail

profile="$1"
image="$2"

minikube image load --profile "$profile" "$image"