#!/bin/bash
# SSH_VM is a wrapper that runs ssh with the VM address and a trusted identity.
set -euo pipefail
umask 077
: "${SSH_VM:?}" "${LAB:?}"
mkdir -p "$LAB"/{prom,loki,am,alloy,pods,grafana}
ip=$(kubectl -n kube-system get svc course-metrics -o jsonpath='{.spec.clusterIP}')
for spec in 18443:127.0.0.1:443 19100:$ip:9100 19250:127.0.0.1:10250; do
 if ! ss -H -ltn "sport = :${spec%%:*}" |grep -q .; then
  "$SSH_VM" -O forward -L "127.0.0.1:$spec"
 fi
done
# This cluster uses the same server CA for the API and kubelet.
kubectl config view --raw --minify -o jsonpath='{.clusters[0].cluster.certificate-authority-data}' |base64 -d >"$LAB/kubelet-ca.crt"
kubectl -n team create token course-metrics --duration=8h >"$LAB/token.tmp"
test -s "$LAB/token.tmp"
install -m 640 "$LAB/token.tmp" "$LAB/token"
rm -f "$LAB/token.tmp"
# Recreate Prometheus when replacing an already mounted token file.
