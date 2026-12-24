#!/bin/bash
set -euo pipefail
umask 077
export KUBECONFIG=${DEPLOY_KUBECONFIG:?}
: "${APP_CA:?}" "${REF:?}" "${TEAM_LOCK:?}"
exec 9>"$TEAM_LOCK"
flock -w 120 9
bash ci/check-rights.sh
python3 - "$REF" <<'PY'
import json,sys
approved=json.load(open('releases/approved.json'))
if sys.argv[1] not in {'127.0.0.1:5000/geronlmo/devops-memos@'+item['digest'] for item in approved.values()}:
 raise SystemExit('Unapproved release digest')
PY
echo "REF=$REF"
helm lint ./chart --set-string "image=$REF"
helm template app ./chart -n team --set-string "image=$REF" >rendered.yaml
kubectl apply --dry-run=server -n team -f rendered.yaml
helm upgrade --install app ./chart -n team --set-string "image=$REF" --wait --timeout "${HELM_TIMEOUT:-5m}"
helm history app -n team
kubectl get pods -n team -l app=app -o custom-columns=NAME:.metadata.name,READY:.status.containerStatuses[0].ready,IMAGE:.spec.containers[0].image
curl -fsS --noproxy '*' --cacert "$APP_CA" --connect-to "app.lab:443:127.0.0.1:${TUNNEL_PORT:-18443}" --max-time 25 --retry 8 --retry-delay 4 --retry-all-errors -w ' HTTP %{http_code}\n' https://app.lab/healthz
