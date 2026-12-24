#!/usr/bin/env bash
set -euo pipefail
[[ "$(git rev-parse --is-shallow-repository)" == false ]] || {
  echo "Full history required" >&2
  exit 2
}
git rev-parse --verify HEAD
gitleaks version
gitleaks git --redact --exit-code 42 --log-opts=HEAD .
