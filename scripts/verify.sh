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

# Check 5: the Service answers HTTP from inside the cluster
PAGE=$(kubectl -n demo run curl-check --rm -i --restart=Never --quiet \
  --image=curlimages/curl:8.11.1 -- curl -fsS --max-time 10 http://web/) \
  || fail "Could not reach Service 'web'"
grep -q "Talos" <<< "${PAGE}" || fail "Service did not return the expected page"
ok "Service 'web' responded over HTTP"

ok "All checks passed"
