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

| Tool | Version used | Linux / dev container | Windows |
|---|---|---|---|
| Docker | with 8 GB RAM for the engine | yes | Docker Desktop (`.wslconfig` for memory) |
| Terraform | >= 1.8.4 | yes | yes |
| minikube | v1.34.0 Kubernetes, docker driver | yes | yes |
| kubectl | any recent version | yes | yes |
| Trivy | 0.77.0 (only to regenerate the reports) | optional | optional |
| bash | Linux default | yes | Git Bash (for `load-image.sh` and `fix-cni.sh`) |
| Administrator rights | for `minikube tunnel` and `hosts` | `sudo` | run the terminal as administrator |

Use the same versions as the reports whenever possible.

## Status of the tests

The whole deploy was run on one machine: Windows 11, Docker Desktop with the WSL2 engine limited to 10 GB, 16 GB of RAM, minikube with the docker driver.

- `dev` and `prod` cycles (create, verify, destroy) were completed on that machine, and the `dev` cluster was recreated from scratch.
- A clean clone test was run in a new folder with no prior state: build, cluster and platform were applied, and `curl http://api.growthbook.local/healthcheck` returned `{"status":200,"healthy":true}` through the Gateway. During that run the Podman bridge `cni-podman0` had to be removed by hand, because `fix-cni.sh` did not remove it at the time. The script was corrected afterwards, but the corrected script has not yet been re-tested from a clean clone.

Not yet tested: the Linux / dev container path. The first build of both images takes 20 to 40 minutes, and on machines with less memory the Docker engine can stall during the platform apply; if that happens, restart the Docker engine, confirm the cluster address, and build the images before applying the platform.

## Build

Run from the repository root (the build context is the root, see Design decisions).

Linux / dev container:

```bash
docker build -f api/Dockerfile -t growthbook-api:dev .
docker build -f frontend/Dockerfile -t growthbook-frontend:dev .
```

Windows (PowerShell):

```powershell
docker build -f api/Dockerfile -t growthbook-api:dev .
docker build -f frontend/Dockerfile -t growthbook-frontend:dev .
```

The vulnerability reports are already in the repository (`trivy-api.txt`, `trivy-frontend.txt`, generated with Trivy 0.77.0 on 2026-12-27). To regenerate them after a rebuild:

```bash
trivy image --no-progress --output trivy-api.txt growthbook-api:dev
trivy image --no-progress --output trivy-frontend.txt growthbook-frontend:dev
```

## Run locally

Docker Compose runs the three tiers on your machine, without Kubernetes. The secrets come from a `.env` file that is not committed.

Linux / dev container:

```bash
cp .env.example .env
```

Windows (PowerShell):

```powershell
Copy-Item .env.example .env
```

Edit `.env` and replace every `change-me` with your own values (`MONGO_PASSWORD`, `JWT_SECRET`, `ENCRYPTION_KEY`). Then, on both systems:

```bash
docker compose up -d
docker compose ps
curl http://localhost:3100/healthcheck
```

On Windows, use `curl.exe` instead of `curl` (PowerShell aliases `curl` to `Invoke-WebRequest`).

Expected: the three services `healthy`, and `{"status":200,"healthy":true}`. Open `http://localhost:3000` in the browser.

Stop the stack without deleting the data volumes:

```bash
docker compose down
```

To remove the data as well, add `-v`. This deletes the MongoDB volume.

## Deploy

Deploy goes in this order, always from the `infra/` folders. Each step uses a Terraform workspace (`dev` or `prod`) and a matching `.tfvars` file.

**Important:** every `terraform apply` and `terraform destroy` must be run inside the folder shown, with the workspace selected first (`terraform workspace show` confirms it). Running in the wrong folder or workspace creates a cluster with the wrong name (for example `growthbook-default`).

On Windows, every `apply` and `destroy` must also pass `-var="shell=..."` pointing to Git Bash. Without it, `bash` resolves to WSL, which cannot see `minikube.exe`, and `load-image.sh` or `fix-cni.sh` fail with `Bash/Service`. On Linux, `shell=bash` is the default and can be omitted.

### 1. Cluster

Linux / dev container:

```bash
cd infra/cluster
terraform init
terraform workspace select -or-create dev
terraform workspace show
terraform apply -var-file="dev.tfvars"
terraform apply -var-file="dev.tfvars"
```

Windows (PowerShell):

```powershell
cd infra\cluster
terraform init
terraform workspace select -or-create dev
terraform workspace show
terraform apply -var-file="dev.tfvars" -var="shell=C:\Program Files\Git\bin\bash.exe"
terraform apply -var-file="dev.tfvars" -var="shell=C:\Program Files\Git\bin\bash.exe"
```

The cluster needs two applies: the first creates it with minikube's default addons, the second disables `default-storageclass` and `storage-provisioner`. Check with:

```bash
minikube addons list -p growthbook-dev | grep storage
kubectl get storageclass
```

Only `local-path (default)` should be listed as the default StorageClass.

### 2. Platform

Linux / dev container:

```bash
cd ../platform
terraform init
terraform workspace select -or-create dev
cp dev.secrets.tfvars.example dev.secrets.tfvars
```

Windows (PowerShell):

```powershell
cd ..\platform
terraform init
terraform workspace select -or-create dev
Copy-Item dev.secrets.tfvars.example dev.secrets.tfvars
```

Edit `dev.secrets.tfvars` with your own values **before the first apply**. The MongoDB root password is only used when the data volume is empty, so changing it afterwards requires recreating the volume.

On a fresh cluster, the Gateway API custom resources only exist after Envoy Gateway is installed. Install Envoy first, then the rest.

Linux / dev container:

```bash
terraform apply -var-file="dev.tfvars" -var-file="dev.secrets.tfvars" -target=helm_release.envoy_gateway
terraform apply -var-file="dev.tfvars" -var-file="dev.secrets.tfvars"
```

Windows (PowerShell), with the `-target` in quotes and the Git Bash path:

```powershell
terraform apply -var-file="dev.tfvars" -var-file="dev.secrets.tfvars" -var="shell=C:\Program Files\Git\bin\bash.exe" "-target=helm_release.envoy_gateway"
terraform apply -var-file="dev.tfvars" -var-file="dev.secrets.tfvars" -var="shell=C:\Program Files\Git\bin\bash.exe"
```

Check that the CRDs exist before the second command:

```bash
kubectl get crd | grep gateway.networking
```

For `prod`, use the same steps with `prod` as the workspace and `prod.tfvars` / `prod.secrets.tfvars`.

### 3. Expose the Gateway

Keep this running while you use the application.

Linux / dev container (with `sudo`):

```bash
sudo minikube tunnel -p growthbook-dev
```

Windows (PowerShell opened as administrator):

```powershell
minikube tunnel -p growthbook-dev
```

The Gateway shows `PROGRAMMED True` with address `127.0.0.1` only while the tunnel runs. Then add the hostnames to the hosts file:

- Linux / dev container: `/etc/hosts`, edited with `sudo`.
- Windows: `C:\Windows\System32\drivers\etc\hosts`, edited as administrator.

Add this line to the end:

```
127.0.0.1 app.growthbook.local api.growthbook.local
```

Check it:

```bash
curl http://app.growthbook.local/
curl http://api.growthbook.local/healthcheck
```

Windows: use `curl.exe`.

### If the cluster is stopped

A restart of Docker Desktop or WSL stops the minikube cluster and changes its API server port. If `minikube profile list` shows the profile as `Stopped`:

```bash
minikube start -p growthbook-dev
```

If the platform then fails to connect, the state still has the old address. Recreate the cluster as described in Clean up and Deploy.

## Verify

Pods, services and the Gateway in `dev`:

```bash
kubectl get pods,svc -n growthbook-dev
kubectl get gateway,httproute -n growthbook-dev
kubectl get networkpolicy -n growthbook-dev
```

The Gateway must show `PROGRAMMED True` with address `127.0.0.1`.

Routes through the Gateway:

```bash
curl http://app.growthbook.local/
curl http://api.growthbook.local/healthcheck
```

Expected: HTML with `<title>GrowthBook</title>`, and `{"status":200,"healthy":true}`. On Windows, use `curl.exe`.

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

![Feature flag survives a MongoDB restart](docs/restart.png)

`prod` was checked the same way: two replicas of the API and of the frontend, all `1/1`, the Gateway `PROGRAMMED True`, and both routes answering through the Gateway.

## Clean up

Destroy in the reverse order of creation: the platform first, then the cluster. Run from the folders shown, with the workspace selected.

Linux / dev container:

```bash
cd infra/platform
terraform workspace select prod
terraform destroy -var-file="prod.tfvars" -var-file="prod.secrets.tfvars"
cd ../cluster
terraform workspace select prod
terraform destroy -var-file="prod.tfvars"
```

Windows (PowerShell): the same commands, with `-var="shell=C:\Program Files\Git\bin\bash.exe"` added to each `destroy`.

Then the same for `dev`, with `dev.tfvars` and `dev.secrets.tfvars`.

If `destroy` hangs on the `gatewayclass` or on the Gateway, the cause is a finalizer left by Envoy after its controller was already removed. Find the name and clear the finalizer:

```bash
kubectl get gatewayclass
kubectl patch gatewayclass <name> --type=merge -p '{"metadata":{"finalizers":null}}'
```

On Windows PowerShell, escape the inner quotes:

```powershell
kubectl patch gatewayclass <name> --type=merge -p "{\`"metadata\`":{\`"finalizers\`":null}}"
```

If the namespace stays in `Terminating`, or the cluster is disposable, `minikube delete -p growthbook-prod` removes everything in one step, and the cluster `destroy` then clears the state.

To stop the cluster without deleting it, to free memory:

```bash
minikube stop -p growthbook-dev
```

## Design decisions

**Build context is the repository root.** The Terraform Docker provider sends the Dockerfile inside the build context, and `api/Dockerfile` lives outside `src/`. Using the root as context means every `COPY` that reads the upstream code has the `src/` prefix.

**Base image.** The upstream uses Docker Hardened Images, which require a `dhi.io` login. The project uses `node:24-bookworm-slim` (Node 24, Debian 12, Python 3.11 for gbstats) with a fixed tag, so anyone can build it.

**Non-root user.** The final images run as UID 1000 (the `node` user), declared numerically in `USER`.

**Two-pass cluster apply.** The minikube provider only reconciles the addon list on an apply after the cluster exists. The first apply creates the cluster with the default addons, the second removes `default-storageclass` and `storage-provisioner`. `install_addons = false` had no effect and was removed.

**One StorageClass.** Only `local-path` (from `storage-provisioner-rancher`) is the default StorageClass. The MongoDB StatefulSet and the uploads volume request it explicitly.

**CNI conflict.** The minikube image ships `87-podman-bridge.conflist`, which creates the `cni-podman0` bridge and a route for `10.244.0.0/16` that takes traffic from Pods away from Calico. Pods could not resolve DNS or reach MongoDB. `scripts/fix-cni.sh`, run by a `null_resource` right after the cluster is created, removes that file and bridge, then restarts Calico and CoreDNS. Verified by recreating the cluster from scratch.

**Secrets versus configuration.** Secrets (Mongo credentials, `MONGODB_URI`, `JWT_SECRET`, `ENCRYPTION_KEY`) are sensitive variables without defaults, read from an uncommitted `dev.secrets.tfvars` or `prod.secrets.tfvars`, with an `.example` committed. `MONGODB_URI` is a secret because it contains the password, even though its host part is not sensitive. Configuration (`APP_ORIGIN`, `API_HOST`, `NODE_ENV`, `UPLOAD_METHOD`) lives in a ConfigMap, injected as environment variables, so the same image runs in every environment.

**Images are loaded into minikube.** `minikube image load` runs through a `null_resource` triggered by the image ID, so a rebuilt image is loaded again. Pods use `image_pull_policy = "Never"`.

**Shell for the load and CNI scripts.** On Windows, `bash` may resolve to WSL, which cannot see `minikube.exe`. The `shell` variable lets the scripts run under Git Bash. On Linux the default `bash` is used.

**MongoDB persistence.** MongoDB is a StatefulSet with a `volume_claim_template` on `local-path`, so the Pod keeps its name and its data across restarts. The API and the frontend are Deployments: they keep no state in their Pods, and read everything from MongoDB or from their ConfigMap.

**MongoDB credentials apply only to empty volumes.** The root user and password from the environment are used only when the data volume is empty. After the first start, changing the value in the Secret does not change the database password. The password was changed inside MongoDB with `changeUserPassword` to match the Secret. Anyone cloning the project should set their values before the first apply.

**Gateway API resources need Envoy first.** The `GatewayClass`, `Gateway` and `HTTPRoute` objects are custom resources, created with `kubernetes_manifest`, which needs their CRDs to exist at plan time. Envoy Gateway is installed with a `helm_release` first, which is why the Deploy section uses `-target` on a fresh cluster. Each `kubernetes_manifest` also has `depends_on = [helm_release.envoy_gateway]` at resource level (not inside `manifest`, which is the Kubernetes object itself), so that on destroy the Gateway objects are removed before Envoy.

**Gateway hostnames.** The routes use two hostnames without path prefixes, because the frontend's `/auth` cookie is scoped to that path. The browser reaches the Gateway through `minikube tunnel`.

**Destroy order and finalizers.** On `prod`, the destroy hung on the Gateway and the `gatewayclass`: their finalizers are released by the Envoy controller, which had already been removed. Clearing the finalizers by hand unblocked it. The `depends_on` above prevents this on new runs; the Clean up section keeps the manual fix in case it happens again.

**Network policies.** A default deny-all ingress policy is applied to the namespace. Only four flows are allowed: the Envoy Gateway namespace to the frontend and the API, the frontend to the API, and the API to MongoDB. An egress policy allows DNS to `kube-system`. Verified with the frontend and API answering through the Gateway, and the API reaching MongoDB.

**API uploads volume.** The API writes uploads to a PersistentVolumeClaim. With one node and `ReadWriteOnce`, all replicas must run on the same node; the single-node cluster guarantees this. Write permission for UID 1000 on the volume is not yet verified.

**Restart behaviour.** The API showed two restarts during the first start on `prod`, before MongoDB was ready. The liveness probe has a long initial delay so that a slow start does not trigger a restart loop.

**Frontend runs in the browser's view of the API.** The frontend reads `API_HOST` at runtime and passes it to the browser, so it must be the public address seen through the Gateway (`http://api.growthbook.local`), not a cluster address. Verified in the browser: registration, project and feature flag creation go through this address.
