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
