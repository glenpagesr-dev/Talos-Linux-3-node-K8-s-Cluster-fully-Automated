#!/usr/bin/env bash
# Shared settings for every script. Override any value with an environment
# variable, e.g. CLUSTER_NAME=my-cluster make up

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

CLUSTER_NAME="${CLUSTER_NAME:-talos-demo}"
WORKERS="${WORKERS:-2}"                      # 1 control plane + 2 workers = 3 nodes
# shellcheck disable=SC2034  # used by verify.sh
EXPECTED_NODES=$((WORKERS + 1))
HEALTH_TIMEOUT="${HEALTH_TIMEOUT:-10m}"
NET_TOOLS_IMAGE="${NET_TOOLS_IMAGE:-nicolaka/netshoot:v0.17}"   # ships ethtool, for the flannel VXLAN workaround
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
