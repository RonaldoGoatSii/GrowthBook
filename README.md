# GrowthBook on Kubernetes

## Application

GrowthBook is a self-hosted feature flag and A/B testing platform.

Upstream: https://github.com/growthbook/growthbook at commit `7dd6b4a823dd211aa4a95227e58c7d2234b5f908` (tag v5.2.2), copied into `src/` with its LICENSE.

Components:

```
browser ──> Envoy Gateway ──> frontend (Next.js, :3000)
   └─────────────────────────> api (Node + Python gbstats, :3100) ──> db (MongoDB 7.0.14, :27017)
```

| Component | Port | Depends on |
|---|---|---|
| db (MongoDB 7.0.14) | 27017 | none (StatefulSet with a 1Gi volume) |
| api | 3100 | db |
| frontend | 3000 | api (the browser calls the api directly, using `API_HOST`) |
| Envoy Gateway | 80 | routes `app.growthbook.local` to the frontend and `api.growthbook.local` to the api |

## Prerequisites

| Tool | Version used |
|---|---|
| Docker Desktop | with 8 GB RAM assigned to the engine |
| Terraform | >= 1.8.4 |
| minikube | v1.34.0 Kubernetes, docker driver |
| kubectl | any recent version |
| Trivy | 0.77.0 (only to regenerate the reports) |
| Git Bash (Windows) | for `scripts/load-image.sh` and `scripts/fix-cni.sh`; on Linux, bash is enough |
| Administrator rights (Windows) | for `minikube tunnel` and for editing the `hosts` file |

## Build

Run from the repository root (the build context is the root, see Design decisions):

```bash
docker build -f api/Dockerfile -t growthbook-api:dev .
docker build -f frontend/Dockerfile -t growthbook-frontend:dev .
```

Vulnerability reports, generated with Trivy 0.77.0 on 2026-12-27:

```bash
trivy image --no-progress --output trivy-api.txt growthbook-api:dev
trivy image --no-progress --output trivy-frontend.txt growthbook-frontend:dev
```

## Run locally

Pending: the Compose setup is written and was tested (three services, data survives a database restart), but this section is not yet filled in with the final commands.

## Deploy

Cluster (from the repository root):

```bash
cd infra/cluster
terraform init
terraform workspace select -or-create dev
terraform apply -var-file="dev.tfvars"
terraform apply -var-file="dev.tfvars"
```

The cluster needs two applies: the first creates it with minikube's default addons, the second disables `default-storageclass` and `storage-provisioner`. Check with:

```bash
minikube addons list -p growthbook-dev | grep storage
kubectl get storageclass
```

Platform:

```bash
cd ../platform
terraform init
terraform workspace select -or-create dev
cp dev.secrets.tfvars.example dev.secrets.tfvars
```

Edit `dev.secrets.tfvars` with your own values before the first apply, because the MongoDB root password is only applied to an empty volume. Then:

```bash
terraform apply -var-file="dev.tfvars" -var-file="dev.secrets.tfvars" -var="shell=bash"
```

On Windows, pass the Git Bash path instead of `shell=bash`:

```powershell
terraform apply -var-file="dev.tfvars" -var-file="dev.secrets.tfvars" -var="shell=C:\Program Files\Git\bin\bash.exe"
```

If `minikube profile list` shows the profile as `Stopped`, start it with `minikube start -p growthbook-dev`, then run `terraform apply -var-file="dev.tfvars"` in `infra/cluster` again. A restart of Docker Desktop changes the API server port, and the platform reads the old address from the cluster state.

Expose the Gateway on Windows. Open a PowerShell as administrator and keep it running while you use the application:

```powershell
minikube tunnel -p growthbook-dev
```

Then add the two hostnames to the `hosts` file (`C:\Windows\System32\drivers\etc\hosts`, edited as administrator):

```
127.0.0.1 app.growthbook.local api.growthbook.local
```

On Linux, the same line goes in `/etc/hosts`, and `minikube tunnel` needs `sudo`.

## Verify

Pods, services and the Gateway in `dev`:

```bash
kubectl get pods,svc -n growthbook-dev
kubectl get gateway,httproute -n growthbook-dev
```

The Gateway must show `PROGRAMMED True` with address `127.0.0.1`.

Routes through the Gateway:

```bash
curl http://app.growthbook.local/
curl http://api.growthbook.local/healthcheck
```

Expected: HTML with `<title>GrowthBook</title>`, and `{"status":200,"healthy":true}`.

"It works when" check in the browser (`http://app.growthbook.local`):

1. Register (creates the organization and the user).
2. Create a project and a feature flag.
3. Delete the MongoDB Pod and wait for it to come back:

   ```bash
   kubectl delete pod mongo-0 -n growthbook-dev
   kubectl wait --for=condition=Ready pod/mongo-0 -n growthbook-dev --timeout=120s
   ```

4. Reload the page, log in, and check that the project and the feature flag are still there.

Evidence: after the restart, the feature flag `Banana` in the project `My First Project` is still there, with its revision published in `dev` and `production`:

![Feature flag survives a MongoDB restart](/infra/platform/img/restart.png)

MongoDB persistence, with the database Pod deleted and the data still there:

```bash
kubectl exec -n growthbook-dev mongo-0 -- mongosh --quiet -u root -p <password> --authenticationDatabase admin --eval "db.getSiblingDB('teste').c.find().toArray()"
```

Use the password from your `dev.secrets.tfvars`; do not paste it into the README.

## Clean up

Pending: the teardown order (platform first, then cluster) will be written when the NetworkPolicies and the `prod` cycle are complete.

## Design decisions

**Build context is the repository root.** The Terraform Docker provider sends the Dockerfile inside the build context, and `api/Dockerfile` lives outside `src/`. Using the root as context means every `COPY` that reads the upstream code has the `src/` prefix.

**Base image.** The upstream uses Docker Hardened Images, which require a `dhi.io` login. The project uses `node:24-bookworm-slim` (Node 24, Debian 12, Python 3.11 for gbstats) with a fixed tag, so anyone can build it.

**Non-root user.** The final images run as UID 1000 (the `node` user), declared numerically in `USER`.

**Two-pass cluster apply.** The minikube provider only reconciles the addon list on an apply after the cluster exists. The first apply creates the cluster with the default addons, the second removes `default-storageclass` and `storage-provisioner`. `install_addons = false` had no effect and was removed.

**One StorageClass.** Only `local-path` (from `storage-provisioner-rancher`) is the default StorageClass. The MongoDB StatefulSet and the uploads volume request it explicitly.

**CNI conflict.** The minikube image ships `87-podman-bridge.conflist`, which creates the `cni-podman0` bridge and a route for `10.244.0.0/16` that takes traffic from Pods away from Calico. Pods could not resolve DNS or reach MongoDB. `scripts/fix-cni.sh`, run by a `null_resource` right after the cluster is created, removes that file and bridge, then restarts Calico and CoreDNS. Verified by recreating the cluster from scratch.

**Secrets versus configuration.** Secrets (Mongo credentials, `MONGODB_URI`, `JWT_SECRET`, `ENCRYPTION_KEY`) are sensitive variables without defaults, read from an uncommitted `dev.secrets.tfvars`, with an `.example` committed. `MONGODB_URI` is a secret because it contains the password, even though its host part is not sensitive. Configuration (`APP_ORIGIN`, `API_HOST`, `NODE_ENV`, `UPLOAD_METHOD`) lives in a ConfigMap, injected as environment variables, so the same image runs in every environment.

**Images are loaded into minikube.** `minikube image load` runs through a `null_resource` triggered by the image ID, so a rebuilt image is loaded again. Pods use `image_pull_policy = "Never"`.

**Shell for the load and CNI scripts.** On Windows, `bash` may resolve to WSL, which cannot see `minikube.exe`. The `shell` variable lets the scripts run under Git Bash. On Linux the default `bash` is used.

**MongoDB persistence.** MongoDB is a StatefulSet with a `volume_claim_template` on `local-path`, so the Pod keeps its name and its data across restarts. The API and the frontend are Deployments: they keep no state in their Pods, and read everything from MongoDB or from their ConfigMap.

**MongoDB credentials apply only to empty volumes.** The root user and password from the environment are used only when the data volume is empty. After the first start, changing the value in the Secret does not change the database password. The password was changed inside MongoDB with `changeUserPassword` to match the Secret. Anyone cloning the project should set their values in `dev.secrets.tfvars` before the first apply.

**Gateway API and ingress.** Envoy Gateway is installed with a `helm_release` at a fixed chart version. The `GatewayClass`, `Gateway` and `HTTPRoute` objects are created with `kubernetes_manifest`, because they are custom resources that only exist after Envoy Gateway is installed. The routes use two hostnames without path prefixes, because the frontend's `/auth` cookie is scoped to that path. The browser reaches the Gateway through `minikube tunnel`.

**API uploads volume.** The API writes uploads to a PersistentVolumeClaim. With one node and `ReadWriteOnce`, all replicas must run on the same node; the single-node cluster guarantees this. Write permission for UID 1000 on the volume is not yet verified.

**Frontend runs in the browser's view of the API.** The frontend reads `API_HOST` at runtime and passes it to the browser, so it must be the public address seen through the Gateway (`http://api.growthbook.local`), not a cluster address. Verified in the browser: registration, project and feature flag creation go through this address.

## AI usage

Tool: Claude (Anthropic), in the claude.ai chat interface. Used for explanations of Terraform and Kubernetes concepts, and drafts of the Dockerfiles, Terraform files, scripts and commands. Every draft was run and checked by me.

| Stage | What it produced | What I changed or verified |
|---|---|---|
| Dockerfiles | First drafts of `api/Dockerfile` and `frontend/Dockerfile`. | Build context moved to the repository root and `src/` prefix added to every COPY, after the provider could not find the Dockerfile outside the context. Base image changed from the DHI images to `node:24-bookworm-slim`. |
| Trivy reports | Commands to run Trivy. | Trivy was not on PATH; used the installed binary by full path. Switched to `--output` to avoid UTF-16 and encoding problems in the report files. |
| Cluster | `minikube_cluster` configuration and the addon handling. | `install_addons = false` had no effect; the two-apply procedure was found by testing and confirmed with `minikube addons list`. |
| Platform images | `images.tf` and `load-image.sh`. | First version of the local-exec failed because `bash` resolved to WSL; changed to an `interpreter` with a `shell` variable. Found a missing quote in `images.tf` from the first draft. |
| MongoDB | Secret, headless Service and StatefulSet. | Verified the data survives a Pod delete. Changed the Mongo password manually after finding the root password is only applied to empty volumes. |
| API | ConfigMap, Secret, uploads PVC, Deployment and Service. | Found the CNI conflict with Podman through the Pod and node routes and the DNS tests; wrote `scripts/fix-cni.sh`. Liveness probe made more tolerant after restart loops. |
| Frontend | ConfigMap, Deployment and Service. | Checked the served HTML with curl; no changes to the draft were needed. |
| Gateway | GatewayClass, Gateway and HTTPRoutes. | Checked the Gateway status with `kubectl describe`, then started `minikube tunnel` to get an address; hostnames chosen to avoid the `/auth` path problem. |