# ☸️ Talos Linux 3-Node Kubernetes Cluster — Fully Automated Deployment

![Talos Linux](https://img.shields.io/badge/Talos_Linux-v1.14-FF7300?style=for-the-badge&logo=linux&logoColor=white)
![Kubernetes](https://img.shields.io/badge/Kubernetes-326CE5?style=for-the-badge&logo=kubernetes&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-2496ED?style=for-the-badge&logo=docker&logoColor=white)
![Bash](https://img.shields.io/badge/Bash-4EAA25?style=for-the-badge&logo=gnubash&logoColor=white)
![GitHub Actions](https://img.shields.io/badge/GitHub_Actions-2088FF?style=for-the-badge&logo=githubactions&logoColor=white)
![Status](https://img.shields.io/badge/Status-Ready_to_Deploy-blue?style=for-the-badge)

> One command deploys a 3-node Kubernetes cluster (1 control plane + 2 workers) on **Talos Linux**, an immutable, API-managed OS with **no SSH and no shell**. The cluster is health-checked, a hardened demo workload is deployed and verified, and GitHub Actions repeats the full deploy → verify → destroy cycle on every push.

---

## 📺 WATCH ME BUILD THE PROJECT HERE

> 🔗 **[Project walkthrough video](ADD-YOUR-LOOM-LINK-HERE)**

In this video, I deploy a 3-node Kubernetes cluster on Talos Linux. The entire deployment runs with one command.

Talos is an operating system built only for Kubernetes. It has no SSH and no shell, and every node is managed through an API secured with mutual TLS. That means no one can log in and hand-edit a server, so nodes can't drift apart and the attack surface is much smaller.

I deploy the cluster, deploy the hardened demo app, verify everything automatically, and then tear it all down.

---

## 📋 Project Overview

| Item | Detail |
|---|---|
| **Goal** | Deploy, verify, and destroy a 3-node Talos Kubernetes cluster with zero manual steps |
| **Nodes** | 1 control plane + 2 workers (Talos nodes running as Docker containers) |
| **Operating system** | Talos Linux v1.14 — immutable, minimal, managed only through its mTLS API |
| **Automation** | Bash scripts + Makefile locally, GitHub Actions in CI |
| **Configuration** | Declarative machine-config patches (YAML), version-controlled |
| **Workload** | Hardened NGINX deployment pinned to worker nodes, exposed via a Service |
| **Entry point** | `make up` → `make verify` → `make down` |

---

## 🧩 The Business Problem This Project Solves

Traditional Linux nodes are managed by SSH-ing in and changing things by hand. Over time every node drifts into a slightly different state, credentials spread across laptops, and the SSH daemon itself becomes an attack surface. Talos removes the shell entirely: every change is a declarative config applied through an authenticated API.

### Existing challenges — and how this project solved them

| Challenge | How this project solved it |
|---|---|
| Configuration drift between nodes | Immutable OS + declarative machine-config patches stored in Git |
| SSH as an attack vector | Talos has no SSH, no shell, no package manager — management is API-only over mTLS |
| Manual, inconsistent cluster builds | One idempotent `make up` builds the same cluster every time |
| "It works on my machine" | GitHub Actions rebuilds and tests the cluster from scratch on every push |
| No proof the cluster actually works | `verify.sh` runs 5 automated checks and fails the pipeline on any error |
| Credentials leaking into Git | Generated `talosconfig` and `kubeconfig` go to a git-ignored `_out/` folder |

### How this project maps to real roles

| Role | Relevant skills shown |
|---|---|
| DevOps Engineer | Pipeline automation, idempotent scripts, CI/CD, Infrastructure as Code |
| Platform / Kubernetes Engineer | Cluster bootstrap, node labeling, scheduling, workload rollout |
| Linux Systems Administrator | Immutable OS operations, API-driven node management, health checks |
| Cloud Security Engineer | No-SSH design, mTLS, Pod Security Admission, least-privilege containers |

---

## 🎯 What This Project Demonstrates

- Building a multi-node Kubernetes cluster on **Talos Linux** with `talosctl`
- Managing an operating system **without SSH**: logs, health, etcd, and config all go through the Talos API
- Writing **declarative machine-config patches** for control plane and worker nodes
- **Idempotent automation**: re-running `make up` skips steps that are already done
- **Automated verification** that fails fast with a clear error message
- **Kubernetes scheduling**: `nodeSelector` + `topologySpreadConstraints` to place one replica per worker
- **Container hardening**: non-root user, dropped capabilities, seccomp, Pod Security Admission
- **CI/CD**: full deploy → verify → destroy cycle in GitHub Actions, with diagnostics on failure

---

## 🏗️ Architecture

### Cluster Topology

```mermaid
flowchart TB
    subgraph HOST["Docker host (laptop or GitHub Actions runner)"]
        direction TB
        TC["talosctl<br/>(Talos API · mTLS)"]
        KC["kubectl<br/>(Kubernetes API)"]
        subgraph NET["Docker network 10.5.0.0/24"]
            CP["Control plane<br/>etcd · kube-apiserver<br/>tier=controlplane"]
            W1["Worker 1<br/>tier=worker<br/>web pod"]
            W2["Worker 2<br/>tier=worker<br/>web pod"]
        end
    end
    TC -- port 50000 --> CP
    KC -- port 6443 --> CP
    CP --- W1
    CP --- W2
```

### Automation Flow

```mermaid
flowchart LR
    A[make up] --> B[preflight.sh<br/>docker · talosctl · kubectl]
    B --> C{Cluster<br/>exists?}
    C -- No --> D[talosctl cluster create docker<br/>+ config patches]
    C -- Yes --> E
    D --> E[talosctl health]
    E --> F[talosctl kubeconfig]
    F --> G[Label workers]
    G --> H[kubectl apply<br/>demo workload]
    H --> I[make verify<br/>5 checks]
    I --> J[make down]
```

---

## 📁 Repository Structure

```text
Talos-Linux-3-node-K8-s-Cluster-fully-Automated/
├── .github/
│   └── workflows/
│       └── talos-cluster.yml        # CI: deploy → verify → destroy on every push
├── manifests/
│   └── demo-app.yaml                # Namespace, ConfigMap, Deployment, Service
├── patches/
│   ├── controlplane-labels.yaml     # Talos machine-config patch (control plane)
│   └── worker-labels.yaml           # Talos machine-config patch (workers)
├── scripts/
│   ├── env.sh                       # Shared settings and helper functions
│   ├── preflight.sh                 # Prerequisite checks
│   ├── deploy.sh                    # Create cluster + deploy workload (idempotent)
│   ├── verify.sh                    # Automated health and workload checks
│   └── destroy.sh                   # Teardown and credential cleanup
├── .gitignore                       # Keeps generated credentials out of Git
├── Makefile                         # make up | verify | down | all
└── README.md
```

---

## ✅ Prerequisites

### Accounts

- [ ] GitHub account (for the repository and GitHub Actions)

### Local workstation

- [ ] Built and tested for an **Ubuntu VM** (Linux, macOS, or Windows with WSL2 also work)
- [ ] At least **2 CPU cores** and **6 GB free RAM** for the VM (each node is limited to 2 GiB by default)
- [ ] `make` and `curl` installed

### Ubuntu VM setup

All three nodes run as Docker containers on this one VM, so Docker is the only runtime needed.

```bash
sudo apt-get update && sudo apt-get install -y make curl
curl -fsSL https://get.docker.com | sudo sh   # Docker Engine (official convenience script)
sudo usermod -aG docker "$USER"               # run docker without sudo
newgrp docker                                  # or log out and back in
sudo modprobe br_netfilter                     # needed by Flannel inside the Talos containers
echo br_netfilter | sudo tee /etc/modules-load.d/br_netfilter.conf   # load it on every boot
docker info >/dev/null && echo "Docker is ready"
```

> ℹ️ Run `make up` as your normal user, not with `sudo`. talosctl keeps cluster state in `~/.talos/clusters`, so mixing `sudo` and non-`sudo` runs splits the state between two home folders.

### Software

- [ ] **Docker** — Docker Engine or Docker Desktop, daemon running
- [ ] **talosctl** — Talos CLI

  ```bash
  # macOS
  brew install siderolabs/tap/talosctl
  # Linux
  curl -sL https://talos.dev/install | sh
  ```

- [ ] **kubectl** — Kubernetes CLI ([install guide](https://kubernetes.io/docs/tasks/tools/))

> ℹ️ Built against **talosctl v1.14.8**, which deploys Kubernetes **v1.37.1** by default. Starting with Talos v1.12, the command is `talosctl cluster create docker` (older guides show `talosctl cluster create`).

---

## 🔍 Phase 1 — Preflight Checks

Before creating anything, the automation confirms every tool is installed and the Docker daemon is running. A missing prerequisite stops the run with a clear message instead of failing halfway through.

### `scripts/env.sh`

All scripts load these shared settings. Every value can be overridden with an environment variable, for example `WORKERS=3 make up`.

```bash
#!/usr/bin/env bash
# Shared settings for every script. Override any value with an environment
# variable, e.g. CLUSTER_NAME=my-cluster make up

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

CLUSTER_NAME="${CLUSTER_NAME:-talos-demo}"
WORKERS="${WORKERS:-2}"                      # 1 control plane + 2 workers = 3 nodes
# shellcheck disable=SC2034  # used by verify.sh
EXPECTED_NODES=$((WORKERS + 1))
HEALTH_TIMEOUT="${HEALTH_TIMEOUT:-10m}"
# shellcheck disable=SC2034  # used by deploy.sh and destroy.sh
STATE_DIR="${HOME}/.talos/clusters/${CLUSTER_NAME}"   # talosctl's default --state location

OUT_DIR="${ROOT_DIR}/_out"                   # generated credentials (git-ignored)
export TALOSCONFIG="${OUT_DIR}/talosconfig"
export KUBECONFIG="${OUT_DIR}/kubeconfig"

log()  { printf '\033[1;34m[%s]\033[0m %s\n' "$(date +%H:%M:%S)" "$*"; }
ok()   { printf '\033[1;32m[ OK ]\033[0m %s\n' "$*"; }
fail() { printf '\033[1;31m[FAIL]\033[0m %s\n' "$*" >&2; exit 1; }

# Returns comma-separated node IPs by type ("control" or "worker"),
# read from the local cluster state that talosctl keeps.
node_ips() {
  talosctl cluster show --name "${CLUSTER_NAME}" \
    | awk -v t="$1" '$2 ~ t && $3 ~ /^[0-9]+\./ {print $3}' \
    | paste -sd, -
}

# `talosctl cluster show` exits 0 even for a missing cluster,
# so existence = "at least one control plane node is listed".
cluster_exists() {
  [[ -n "$(node_ips control 2>/dev/null)" ]]
}
```

### `scripts/preflight.sh`

```bash
#!/usr/bin/env bash
# Confirms every prerequisite is in place before anything is created.
set -euo pipefail
# shellcheck source=scripts/env.sh
source "$(dirname "$0")/env.sh"

log "Running preflight checks"

for bin in docker talosctl kubectl; do
  command -v "$bin" >/dev/null 2>&1 || fail "$bin is not installed (see Prerequisites in README)"
  ok "$bin found: $(command -v "$bin")"
done

docker info >/dev/null 2>&1 || fail "Docker daemon is not running"
ok "Docker daemon is running"

# Flannel inside the Talos containers needs the HOST kernel's br_netfilter
# module, or replies from a pod on the same node bypass Service NAT and
# in-cluster Service calls time out. Containers cannot load host modules.
[[ "$(uname -s)" != "Linux" ]] || [[ -e /proc/sys/net/bridge/bridge-nf-call-iptables ]] \
  || fail "Host kernel module br_netfilter is not loaded - run: sudo modprobe br_netfilter"
ok "br_netfilter is available"

log "talosctl $(talosctl version --client --short 2>/dev/null | tail -1)"
log "kubectl $(kubectl version --client 2>/dev/null | head -1)"
ok "Preflight passed"
```

---

## 🧬 Phase 2 — Declarative Machine Config Patches

On Talos you never edit files on a node. Instead, you **patch the machine configuration** and Talos applies it. These patches add Kubernetes node labels, so workloads can target workers by label.

### `patches/controlplane-labels.yaml`

```yaml
# Talos machine-config patch applied to the CONTROL PLANE node only.
apiVersion: v1alpha1
kind: KubeNodeConfig
labels:
  project: talos-demo
  tier: controlplane
```

### `patches/worker-labels.yaml`

```yaml
# Talos machine-config patch applied to WORKER nodes only.
# Talos v1.14 uses multi-document config: node labels live in KubeNodeConfig.
apiVersion: v1alpha1
kind: KubeNodeConfig
labels:
  project: talos-demo
  tier: worker
```

### Validate patches offline (no cluster needed)

```bash
talosctl gen config talos-demo https://10.5.0.2:6443 \
  --config-patch-worker @patches/worker-labels.yaml -o /tmp/talos-check
talosctl validate --config /tmp/talos-check/worker.yaml --mode container
# /tmp/talos-check/worker.yaml is valid for container mode
```

> ⚠️ Talos v1.14 splits machine config into multiple documents. Node labels now live in the `KubeNodeConfig` document under `labels:`. The older `machine.nodeLabels` patch fails validation.

---

## ⚙️ Phase 3 — Cluster Creation (talosctl)

`deploy.sh` creates the cluster with the Docker provisioner. The Docker provisioner always creates **one control plane**, so `--workers 2` gives a 3-node cluster.

```bash
talosctl cluster create docker \
  --name "${CLUSTER_NAME}" \
  --workers "${WORKERS}" \
  --config-patch-controlplanes "@patches/controlplane-labels.yaml" \
  --config-patch-workers "@patches/worker-labels.yaml" \
  --talosconfig-destination "${TALOSCONFIG}"
```

If the cluster already exists, this step is skipped. That makes the whole script **idempotent**. If an earlier create failed halfway, the script stops and asks you to run `make down` first, because `talosctl` refuses to reuse a leftover state directory.

### `scripts/deploy.sh`

```bash
#!/usr/bin/env bash
# Deploys a 3-node Talos Linux Kubernetes cluster (1 control plane + 2 workers)
# on Docker, then deploys a demo workload. Safe to re-run (idempotent).
set -euo pipefail
# shellcheck source=scripts/env.sh
source "$(dirname "$0")/env.sh"

"${ROOT_DIR}/scripts/preflight.sh"
mkdir -p "${OUT_DIR}"

# 1. Create the cluster (skipped if it already exists)
if cluster_exists; then
  log "Cluster '${CLUSTER_NAME}' already exists - skipping create"
elif [[ -d "${STATE_DIR}" ]]; then
  fail "Found leftover state from a failed create in ${STATE_DIR} - run 'make down' first"
else
  log "Creating Talos cluster '${CLUSTER_NAME}' (1 control plane + ${WORKERS} workers)"
  talosctl cluster create docker \
    --name "${CLUSTER_NAME}" \
    --workers "${WORKERS}" \
    --config-patch-controlplanes "@${ROOT_DIR}/patches/controlplane-labels.yaml" \
    --config-patch-workers "@${ROOT_DIR}/patches/worker-labels.yaml" \
    --talosconfig-destination "${TALOSCONFIG}"
  ok "Cluster created"
fi

CP_IPS="$(node_ips control)"
WORKER_IPS="$(node_ips worker)"
CP_IP="${CP_IPS%%,*}"
log "Control plane: ${CP_IPS} | Workers: ${WORKER_IPS}"

# 2. Wait until Talos reports the whole cluster healthy
log "Waiting for cluster health (timeout ${HEALTH_TIMEOUT})"
talosctl health \
  --nodes "${CP_IP}" \
  --control-plane-nodes "${CP_IPS}" \
  --worker-nodes "${WORKER_IPS}" \
  --wait-timeout "${HEALTH_TIMEOUT}"
ok "Talos health checks passed"

# 3. Pull a dedicated kubeconfig into _out/ (does not touch ~/.kube/config)
talosctl kubeconfig "${KUBECONFIG}" --nodes "${CP_IP}" --merge=false --force
ok "kubeconfig written to ${KUBECONFIG}"

# 4. Show "worker" in the ROLES column (kubelets cannot self-assign node-role labels)
kubectl label nodes -l tier=worker node-role.kubernetes.io/worker= --overwrite

# 5. Deploy the demo workload and wait for the rollout
log "Deploying demo workload"
kubectl apply -f "${ROOT_DIR}/manifests/"
kubectl -n demo rollout status deployment/web --timeout=180s
ok "Demo workload is running"

kubectl get nodes -o wide
log "Next: make verify"
```

---

## 🩺 Phase 4 — Health Checks & Credentials

| Step | Command | Purpose |
|---|---|---|
| Health gate | `talosctl health --wait-timeout 10m` | Waits until etcd, the API server, kubelets, and all nodes are healthy |
| Kubeconfig | `talosctl kubeconfig _out/kubeconfig --merge=false` | Pulls admin credentials through the Talos API into the project folder |
| Role labels | `kubectl label nodes -l tier=worker node-role.kubernetes.io/worker=` | Shows `worker` in the `ROLES` column |

> ℹ️ The `node-role.kubernetes.io/*` label is applied with `kubectl`, not in the Talos patch. Kubernetes' **NodeRestriction** admission plugin blocks a kubelet from assigning itself role labels.

---

## 🚀 Phase 5 — Demo Workload Deployment

A small NGINX site is deployed to prove that scheduling, networking, and DNS work across nodes.

| Setting | Value | Why |
|---|---|---|
| Replicas | 2 | One per worker |
| `nodeSelector` | `tier: worker` | Keeps application pods off the control plane |
| `topologySpreadConstraints` | `maxSkew: 1` per hostname | Spreads replicas across both workers |
| Image | `nginxinc/nginx-unprivileged` | Runs as non-root on port 8080 |
| Pod Security Admission | `enforce: baseline`, `warn: restricted` | Blocks privileged pods in the namespace |

### `manifests/demo-app.yaml`

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: demo
  labels:
    pod-security.kubernetes.io/enforce: baseline
    pod-security.kubernetes.io/warn: restricted
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: web-content
  namespace: demo
data:
  index.html: |
    <h1>Hello from Talos Linux</h1>
    <p>Served by a 3-node Kubernetes cluster deployed with talosctl.</p>
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
  namespace: demo
  labels:
    app: web
spec:
  replicas: 2
  selector:
    matchLabels:
      app: web
  template:
    metadata:
      labels:
        app: web
    spec:
      nodeSelector:
        tier: worker                      # run on worker nodes only
      topologySpreadConstraints:          # one replica per worker
        - maxSkew: 1
          topologyKey: kubernetes.io/hostname
          whenUnsatisfiable: DoNotSchedule
          labelSelector:
            matchLabels:
              app: web
      securityContext:
        runAsNonRoot: true
        seccompProfile:
          type: RuntimeDefault
      containers:
        - name: nginx
          image: nginxinc/nginx-unprivileged:1.27-alpine
          ports:
            - containerPort: 8080
          securityContext:
            allowPrivilegeEscalation: false
            capabilities:
              drop: ["ALL"]
          readinessProbe:
            httpGet:
              path: /
              port: 8080
            periodSeconds: 5
          resources:
            requests:
              cpu: 50m
              memory: 32Mi
            limits:
              cpu: 200m
              memory: 64Mi
          volumeMounts:
            - name: content
              mountPath: /usr/share/nginx/html
      volumes:
        - name: content
          configMap:
            name: web-content
---
apiVersion: v1
kind: Service
metadata:
  name: web
  namespace: demo
spec:
  selector:
    app: web
  ports:
    - port: 80
      targetPort: 8080
```

---

## ✅ Phase 6 — Automated Verification

`make verify` exits non-zero on the first failed check, so it works both by hand and in CI.

| # | Check | Tool |
|---|---|---|
| 1 | All 3 nodes are `Ready` | `kubectl get nodes` |
| 2 | Talos API answers on the control plane (no SSH) | `talosctl version` |
| 3 | etcd has a healthy member | `talosctl etcd members` |
| 4 | Every demo pod runs on a worker node | `kubectl` + node labels |
| 5 | The `web` Service returns the expected page over HTTP | Temporary `curl` pod |

### `scripts/verify.sh`

```bash
#!/usr/bin/env bash
# Proves the cluster and the demo workload are working. Exits non-zero on any failure.
set -euo pipefail
# shellcheck source=scripts/env.sh
source "$(dirname "$0")/env.sh"

cluster_exists || fail "Cluster '${CLUSTER_NAME}' not found - run 'make up' first"
CP_IP="$(node_ips control)"; CP_IP="${CP_IP%%,*}"

# Check 1: all nodes registered and Ready
READY=$(kubectl get nodes --no-headers | awk '$2 == "Ready"' | wc -l | tr -d ' ')
[[ "${READY}" -eq "${EXPECTED_NODES}" ]] \
  || fail "Expected ${EXPECTED_NODES} Ready nodes, found ${READY}"
ok "${READY}/${EXPECTED_NODES} nodes Ready"

# Check 2: Talos API answers on the control plane (no SSH involved)
talosctl version --nodes "${CP_IP}" >/dev/null || fail "Talos API not reachable"
ok "Talos API reachable on ${CP_IP} (mTLS, no SSH)"

# Check 3: etcd has a healthy member
talosctl etcd members --nodes "${CP_IP}" >/dev/null || fail "etcd members check failed"
ok "etcd is healthy"

# Check 4: demo pods are running on worker nodes only
NOT_ON_WORKERS=$(kubectl -n demo get pods -l app=web -o jsonpath='{range .items[*]}{.spec.nodeName}{"\n"}{end}' \
  | while read -r n; do kubectl get node "$n" -o jsonpath='{.metadata.labels.tier}{"\n"}'; done \
  | grep -vc '^worker$' || true)
[[ "${NOT_ON_WORKERS}" -eq 0 ]] || fail "${NOT_ON_WORKERS} demo pod(s) not on worker nodes"
ok "Demo pods scheduled on worker nodes"

# Check 5: the Service answers HTTP from inside the cluster.
# A one-off curl pod calls the Service, then each web pod directly, so a
# failure shows whether Service routing or pod-to-pod networking is broken.
CURL_IMAGE="curlimages/curl:8.11.1"
POD_SECURITY='{"spec":{"securityContext":{"runAsNonRoot":true,"runAsUser":100,"seccompProfile":{"type":"RuntimeDefault"}},"containers":[{"name":"curl-check","securityContext":{"allowPrivilegeEscalation":false,"capabilities":{"drop":["ALL"]}}}]}}'
read -r -a WEB_POD_IPS <<< "$(kubectl -n demo get pods -l app=web -o jsonpath='{.items[*].status.podIP}')"

kubectl -n demo delete pod curl-check --ignore-not-found --wait >/dev/null
# shellcheck disable=SC2016  # $@ and $ip expand inside the pod, not here
kubectl -n demo run curl-check --restart=Never --image="${CURL_IMAGE}" \
  --override-type=strategic --overrides="${POD_SECURITY}" --command -- sh -c '
    for ip in "$@"; do
      echo "pod ${ip}:8080 -> $(curl -sS -o /dev/null -w "%{http_code}" --max-time 5 "http://${ip}:8080/" 2>&1)"
    done
    for i in 1 2 3 4 5 6; do
      echo "service try ${i} $(date +%T) -> $(curl -sS -o /dev/null -w "%{http_code}" --max-time 3 http://web/ 2>&1)"
    done
    curl -fsS --max-time 10 http://web/' sh "${WEB_POD_IPS[@]}" >/dev/null

PHASE=""
for _ in $(seq 1 60); do
  PHASE=$(kubectl -n demo get pod curl-check -o jsonpath='{.status.phase}')
  [[ "${PHASE}" == "Succeeded" || "${PHASE}" == "Failed" ]] && break
  sleep 2
done
CURL_NODE=$(kubectl -n demo get pod curl-check -o jsonpath='{.spec.nodeName}')
PAGE=$(kubectl -n demo logs curl-check 2>&1 || true)
kubectl -n demo delete pod curl-check --ignore-not-found --wait=false >/dev/null

if [[ "${PHASE}" != "Succeeded" ]] || ! grep -q "Talos" <<< "${PAGE}"; then
  printf '%s\n' "curl pod ran on ${CURL_NODE:-unknown} (phase ${PHASE:-unknown}); output:" "${PAGE}" >&2
  kubectl -n demo get endpointslices -l kubernetes.io/service-name=web -o wide >&2 || true
  fail "Could not reach Service 'web' (see output above)"
fi
grep -E '^(pod|service try)' <<< "${PAGE}" | sed 's/^/       /'
ok "Service 'web' responded over HTTP (tested from ${CURL_NODE})"

ok "All checks passed"
```

---

## 🔁 Phase 7 — CI/CD Automation (GitHub Actions)

Every push to `main` and every pull request builds a fresh cluster on a GitHub-hosted runner, verifies it, and always destroys it, even when a step fails.

### `.github/workflows/talos-cluster.yml`

```yaml
name: Talos 3-Node Cluster

on:
  push:
    branches: [main]
  pull_request:
  workflow_dispatch:

jobs:
  deploy-verify-destroy:
    runs-on: ubuntu-latest
    timeout-minutes: 30
    steps:
      - name: Check out repository
        uses: actions/checkout@v4

      - name: Install talosctl
        run: curl -sL https://talos.dev/install | sh

      - name: Install kubectl
        uses: azure/setup-kubectl@v4

      - name: Load br_netfilter on the host
        run: |
          echo "before: $(lsmod | grep -c '^br_netfilter' || true) module(s), $(cat /proc/sys/net/bridge/bridge-nf-call-iptables 2>/dev/null || echo 'no sysctl')"
          sudo modprobe br_netfilter
          echo "after:  $(lsmod | grep -c '^br_netfilter' || true) module(s), bridge-nf-call-iptables=$(cat /proc/sys/net/bridge/bridge-nf-call-iptables)"

      - name: Deploy cluster
        run: make up

      - name: Verify cluster
        run: make verify

      - name: Collect diagnostics on failure
        if: failure()
        env:
          KUBECONFIG: ${{ github.workspace }}/_out/kubeconfig
          TALOSCONFIG: ${{ github.workspace }}/_out/talosconfig
        run: |
          kubectl get nodes -o wide || true
          kubectl get pods -A -o wide || true
          kubectl -n demo get svc,endpointslices -o wide || true
          kubectl -n kube-system logs -l k8s-app=kube-proxy --tail=50 --prefix || true
          kubectl -n kube-system logs -l k8s-app=flannel --tail=50 --prefix || true
          talosctl dmesg --nodes 10.5.0.2,10.5.0.3,10.5.0.4 2>/dev/null | grep -iE 'checksum|vxlan|flannel|nf_tables|conntrack|drop' | tail -40 || true
          docker ps -a || true

      - name: Destroy cluster
        if: always()
        run: make down
```

### `Makefile`

```makefile
.PHONY: help up verify down all

help:   ## Show available targets
	@grep -E '^[a-z]+:.*##' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  make %-8s %s\n", $$1, $$2}'

up:     ## Deploy the 3-node Talos cluster and the demo workload
	@./scripts/deploy.sh

verify: ## Run all health and workload checks
	@./scripts/verify.sh

down:   ## Destroy the cluster and delete generated credentials
	@./scripts/destroy.sh

all: up verify ## Deploy, then verify
```

---

## 🧹 Phase 8 — Teardown

`make down` removes the Docker containers and network, then deletes the generated credentials. It also cleans up a cluster whose creation failed halfway, which `talosctl cluster destroy` cannot remove on its own. Running it twice is safe.

### `scripts/destroy.sh`

```bash
#!/usr/bin/env bash
# Tears down the cluster and removes generated credentials.
set -euo pipefail
# shellcheck source=scripts/env.sh
source "$(dirname "$0")/env.sh"

if cluster_exists; then
  log "Destroying cluster '${CLUSTER_NAME}'"
  talosctl cluster destroy --name "${CLUSTER_NAME}"
  ok "Cluster destroyed"
elif [[ -d "${STATE_DIR}" ]] || [[ -n "$(docker ps -aq --filter "label=talos.cluster.name=${CLUSTER_NAME}")" ]]; then
  # A failed create can leave containers, a network, and a state directory
  # without a usable state.yaml; `talosctl cluster destroy` cannot remove those.
  log "Cleaning up partially created cluster '${CLUSTER_NAME}'"
  docker ps -aq --filter "label=talos.cluster.name=${CLUSTER_NAME}" | xargs -r docker rm -f >/dev/null
  docker network ls -q --filter "label=talos.cluster.name=${CLUSTER_NAME}" | xargs -r docker network rm >/dev/null
  rm -rf "${STATE_DIR}"
  ok "Partial cluster removed"
else
  log "Cluster '${CLUSTER_NAME}' not found - nothing to destroy"
fi

rm -rf "${OUT_DIR}"
ok "Removed ${OUT_DIR}"
```

### `.gitignore`

```text
# Generated cluster credentials - never commit
_out/
talosconfig
kubeconfig
```

---

## ▶️ Quick Start

```bash
git clone https://github.com/glenpagesr-dev/Talos-Linux-3-node-K8-s-Cluster-fully-Automated.git
cd Talos-Linux-3-node-K8-s-Cluster-fully-Automated
chmod +x scripts/*.sh

make up       # deploy cluster + workload  (a few minutes)
make verify   # run all checks
make down     # destroy everything
```

Use the cluster after `make up`:

```bash
export TALOSCONFIG=$PWD/_out/talosconfig
export KUBECONFIG=$PWD/_out/kubeconfig

kubectl get nodes -o wide
talosctl dashboard --nodes 10.5.0.2      # live node dashboard, no SSH
talosctl logs kubelet --nodes 10.5.0.3   # service logs through the API
```

---

## 📈 Pipeline Run History

> ℹ️ Fill this in from your own GitHub Actions runs.

| Run | Trigger | Result | Duration | Notes |
|---|---|---|---|---|
| #1 | push | | | |
| #2 | | | | |

---

## 🔒 Security Practices Applied

| Practice | Implementation |
|---|---|
| No SSH, no shell | Talos Linux nodes are managed only through the Talos API |
| Mutual TLS | `talosctl` authenticates to every node with client certificates |
| Immutable OS | Read-only root filesystem; changes only through machine config |
| Secrets out of Git | `_out/`, `talosconfig`, and `kubeconfig` are git-ignored |
| Isolated credentials | Scripts use a project-local `KUBECONFIG` instead of `~/.kube/config` |
| Pod Security Admission | `baseline` enforced, `restricted` warnings on the `demo` namespace |
| Least-privilege containers | Non-root, `allowPrivilegeEscalation: false`, all capabilities dropped, `RuntimeDefault` seccomp |
| Resource limits | CPU and memory requests and limits on every container |
| Ephemeral CI clusters | GitHub Actions destroys the cluster with `if: always()` |

---

## 🏅 Bonus Tasks

- [x] Idempotent deployment (safe to re-run)
- [x] Automated verification with non-zero exit codes
- [x] CI pipeline with guaranteed teardown
- [ ] Run 3 control planes for high availability using the QEMU provisioner (`talosctl cluster create qemu --controlplanes 3`)
- [ ] Install Cilium as the CNI through a Talos config patch
- [ ] Add a Talos and Kubernetes upgrade test (`talosctl upgrade`, `talosctl upgrade-k8s`)
- [ ] Back up and restore etcd with `talosctl etcd snapshot`

---

## 🔭 Production Improvements (Next Steps)

| Improvement | Why |
|---|---|
| Bare metal, Proxmox, or VMware nodes instead of Docker | The Docker provisioner is meant for development and CI only |
| 3 control planes behind a virtual IP | Removes the single point of failure in etcd and the API server |
| Terraform with the `siderolabs/talos` provider | Full Infrastructure as Code for machine configs and bootstrap |
| Secrets in HashiCorp Vault | Store `talosconfig` and `kubeconfig` centrally with access policies |
| GitOps with Argo CD or Flux | Deploy workloads from Git instead of `kubectl apply` |
| Self-hosted runners (GitLab CI) | Required for air-gapped or classified networks |

---

## 💡 DevOps Concepts to Know

| Concept | One-line explanation |
|---|---|
| Immutable infrastructure | Replace or reconfigure through a defined process; never hand-edit a running server |
| Declarative configuration | Describe the end state in YAML and let the system make it so |
| Idempotency | Running the same automation twice gives the same result with no side effects |
| Configuration drift | Servers slowly becoming different from each other through manual changes |
| mTLS | Both client and server prove their identity with certificates |
| Control plane vs. worker | The control plane runs etcd and the API server; workers run application pods |
| etcd | The key-value database that stores all Kubernetes cluster state |
| Shift-left testing | Catch failures in CI before they reach a real environment |

---

## 🧰 Troubleshooting — Real Issues Solved During This Build

| Issue | Cause | Fix |
|---|---|---|
| `.machine.nodeLabels is already set in v1alpha1 config` | Talos v1.14 moved node labels into the `KubeNodeConfig` document | Patch `kind: KubeNodeConfig` with `labels:` |
| `talosctl cluster create` lists subcommands instead of creating a cluster | Talos v1.12+ split the command by provisioner | Use `talosctl cluster create docker` |
| `--controlplanes` flag not accepted | The Docker provisioner always creates one control plane | Use `--workers 2` for 3 nodes; use the QEMU provisioner for multiple control planes |
| Patch flag name differs between commands | `gen config` uses `--config-patch-control-plane`; `cluster create docker` uses `--config-patch-controlplanes` | Use the flag name for the command you are running |
| Script thought a missing cluster existed | `talosctl cluster show` exits `0` even when the cluster does not exist | Check that a control plane IP is listed instead of checking the exit code |
| `state directory ... already exists` after a failed `make up` | A failed create leaves a state directory and Docker network without a `state.yaml`, so `talosctl cluster destroy` cannot remove them | `make down` removes the leftover containers, network, and state directory by their `talos.cluster.name` label |
| `curl http://web/` sometimes times out, but each pod answers on its own IP | The host kernel's `br_netfilter` module is not loaded, so a reply from a pod on the same node skips Service NAT (see the [Talos Docker docs](https://docs.siderolabs.com/talos/v1.14/platform-specific-installations/local-platforms/docker)) | `sudo modprobe br_netfilter` on the host; `preflight.sh` checks for it |
| `node-role.kubernetes.io/worker` label rejected in the patch | Kubernetes NodeRestriction blocks kubelets from self-assigning role labels | Use a custom `tier` label in Talos; apply the role label with `kubectl` |
| `Cannot connect to the Docker daemon` on macOS | Docker Desktop socket path | `sudo ln -s "$HOME/.docker/run/docker.sock" /var/run/docker.sock` |

---

## 📸 Portfolio Evidence

### 1. `make up` — Automated Cluster Deployment

> 📷 *Add screenshot*

### 2. `kubectl get nodes -o wide` — 3 Ready Nodes

> 📷 *Add screenshot*

### 3. `talosctl dashboard` — API-Managed Nodes, No SSH

> 📷 *Add screenshot*

### 4. `make verify` — All Checks Passed

> 📷 *Add screenshot*

### 5. GitHub Actions — Deploy → Verify → Destroy

> 📷 *Add screenshot*

### 6. `make down` — Clean Teardown

> 📷 *Add screenshot*

---

## 🛠️ Tools & Technologies

| Category | Tools |
|---|---|
| Operating system | Talos Linux v1.14 |
| Orchestration | Kubernetes v1.37 |
| Cluster CLI | talosctl, kubectl |
| Runtime | Docker |
| Automation | Bash, GNU Make |
| CI/CD | GitHub Actions |
| Workload | NGINX (unprivileged) |
| Quality | ShellCheck, `talosctl validate` |

---

## 🔗 Related Projects

- 🏦 [Banking Microservices CI/CD Automation — DevOps Capstone Project](https://github.com/glenpagesr-dev/BankingMicroservice)

---

## 👤 Author

**Glen Page**
CompTIA Security+ | Hands-on experience with Azure, AWS, Terraform, Kubernetes, and Linux

- GitHub: [github.com/glenpagesr-dev](https://github.com/glenpagesr-dev)
- LinkedIn: [linkedin.com/in/glen-page-862730246](https://www.linkedin.com/in/glen-page-862730246)

> *This project was built for portfolio and learning purposes. The cluster runs locally in Docker and is not a production deployment.*
