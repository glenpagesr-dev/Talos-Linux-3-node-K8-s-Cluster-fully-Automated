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

# 2b. Work around dropped Service traffic between nodes. With flannel's VXLAN
# backend inside Docker, NAT'd packets (Pod -> ClusterIP -> Pod on another
# node) leave with bad checksums and are silently dropped, while direct
# Pod -> Pod traffic works. Turning off TX checksum offload on flannel.1 fixes
# it. A short-lived helper container joins each node's network namespace from
# the Docker host, so nothing is changed inside Talos itself.
log "Disabling TX checksum offload on flannel.1 (VXLAN workaround)"
for node in $(docker ps --filter "label=talos.cluster.name=${CLUSTER_NAME}" --format '{{.Names}}'); do
  docker run --rm --network "container:${node}" --cap-add NET_ADMIN "${NET_TOOLS_IMAGE}" \
    ethtool -K flannel.1 tx off >/dev/null \
    || fail "Could not disable checksum offload on ${node}"
  ok "${node}: flannel.1 TX checksum offload off"
done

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
