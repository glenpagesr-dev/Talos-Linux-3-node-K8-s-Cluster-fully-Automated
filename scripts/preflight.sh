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

log "talosctl $(talosctl version --client --short 2>/dev/null | tail -1)"
log "kubectl $(kubectl version --client 2>/dev/null | head -1)"
ok "Preflight passed"
