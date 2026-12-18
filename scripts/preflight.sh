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
