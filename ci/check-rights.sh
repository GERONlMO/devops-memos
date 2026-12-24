#!/bin/bash
set -euo pipefail
export KUBECONFIG=${DEPLOY_KUBECONFIG:?}
test "$(kubectl auth whoami -o jsonpath='{.status.userInfo.username}')" = system:serviceaccount:team:deployer
kubectl auth whoami
check(){
  local want=$1 rc=0 answer
  shift
  answer=$(kubectl auth can-i "$@") || rc=$?
  printf 'kubectl auth can-i %s -> %s\n' "$*" "$answer"
  test "$answer" = "$want"
  if [[ $want == no ]]; then test "$rc" = 1; else test "$rc" = 0; fi
}
check yes patch deployments -n team
check no get secrets -n default
check no update clusterroles
