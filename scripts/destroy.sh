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
