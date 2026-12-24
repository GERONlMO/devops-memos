#!/bin/bash
set -euo pipefail
umask 077
export KUBECONFIG=${DEPLOY_KUBECONFIG:?}
: "${APP_CA:?}" "${TEAM_LOCK:?}" "${GOOD:?}" "${V1:?}" "${V2:?}"
exec 9>"$TEAM_LOCK"
flock -w 120 9
bash ci/check-rights.sh
python3 - "$V1" "$V2" <<'PY'
import json,sys
approved=json.load(open('releases/approved.json'))
for version,ref in zip(['v1','v2'],sys.argv[1:]):
 assert ref=='127.0.0.1:5000/geronlmo/devops-memos@'+approved[version]['digest']
PY
history(){ helm history app -n team; }
digest(){
 kubectl get pods -n team -l app=app -o json | python3 -c '
import sys,json
pods=[p for p in json.load(sys.stdin)["items"] if not p["metadata"].get("deletionTimestamp")]
assert len(pods)==2
for pod in pods:
 c=pod["status"]["containerStatuses"][0]
 ref=pod["spec"]["containers"][0]["image"]
 print(pod["metadata"]["name"],c["ready"],ref,c["imageID"])
 assert c["ready"] and ref==sys.argv[1] and c["imageID"].endswith("@"+ref.split("@")[1])' "$1"
}
health(){
 curl -fsS --noproxy '*' --cacert "$APP_CA" --connect-to app.lab:443:127.0.0.1:18443 --max-time 45 -w ' HTTP %{http_code}\n' https://app.lab/healthz
}
date -u +%FT%T.%3NZ
history
case "${ACTION:?}" in
 verify-v2) expected=$V2;;
 upgrade)
  digest "$V1"
  helm upgrade app ./chart -n team --set-string "image=$V2" --wait --timeout 40m
  expected=$V2;;
 broken)
  digest "$V2"
  rc=0
  helm upgrade app ./chart -n team --set-string "image=$V2" --set readyPort=1 --wait --timeout 1m || rc=$?
  history
  test "$rc" != 0 || exit 90
  exit "$rc";;
 rollback)
  helm history app -n team -o json | python3 -c '
import json,sys
h=json.load(sys.stdin)
assert h[-1]["status"]=="failed" and any(str(x["revision"])==sys.argv[1] and x["status"] in ["deployed","superseded"] for x in h)' "$GOOD"
  helm get values app -n team --revision "$GOOD" -o json | python3 -c 'import json,sys;assert json.load(sys.stdin)["image"]==sys.argv[1]' "$V1"
  helm rollback app "$GOOD" -n team --wait --timeout 40m
  expected=$V1;;
 *) exit 2;;
esac
history
kubectl -n team rollout status deploy/app --timeout=10m
digest "$expected"
health
date -u +%FT%T.%3NZ
