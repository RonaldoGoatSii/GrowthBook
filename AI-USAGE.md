# AI usage

Tool: Claude (Anthropic), in the claude.ai chat interface.

Used for explanations of Terraform, Kubernetes and Docker concepts, and for drafts of the Dockerfiles, Terraform files, scripts and commands. Every draft was run and checked by me, and I am responsible for everything in this repository.

## Log

| Stage | What it produced | What I changed or verified |
|---|---|---|
| Dockerfiles | First drafts of `api/Dockerfile` and `frontend/Dockerfile`. | Build context moved to the repository root and the `src/` prefix added to every COPY, after the Terraform Docker provider could not find the Dockerfile outside the context. Base image changed from the DHI images to `node:24-bookworm-slim`. Renamed the frontend Terraform file to `frontend.tf`. |
| Trivy reports | Commands to run Trivy. | Trivy was not on PATH; used the installed binary by full path. Switched to `--output` to avoid UTF-16 and encoding problems. |
| Cluster | `minikube_cluster` configuration and the addon handling. | `install_addons = false` had no effect; the two-apply procedure was found by testing and confirmed with `minikube addons list`. |
| Platform images | `images.tf` and `load-image.sh`. | The first local-exec failed because `bash` resolved to WSL; changed to an `interpreter` with a `shell` variable. Found a missing quote in `images.tf` from the first draft. |
| MongoDB | Secret, headless Service and StatefulSet. | Verified that the data survives a Pod delete. Changed the Mongo password manually after finding the root password is only applied to empty volumes. |
| API | ConfigMap, Secret, uploads PVC, Deployment and Service. | Found the CNI conflict with Podman through the Pod and node routes and the DNS tests; wrote `scripts/fix-cni.sh`. Liveness probe made more tolerant after restart loops. |
| Frontend | ConfigMap, Deployment and Service. | Checked the served HTML with curl; no changes to the draft were needed. |
| Gateway | GatewayClass, Gateway and HTTPRoutes with `kubernetes_manifest`. | The `depends_on` was first placed inside `manifest`, which is invalid; moved to resource level. Checked the Gateway status with `kubectl describe`, then started `minikube tunnel` to get an address. |
| Network policies | Deny-all ingress and four allow rules, plus DNS egress. | Checked that the Gateway, the frontend and the API still answered after applying them. |
| prod | Full cycle with two replicas. | Needed the `-target` on the Envoy release first; a destroy hung on the Gateway finalizers, cleared by hand. |

