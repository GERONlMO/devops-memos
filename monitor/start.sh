#!/bin/sh
set -eu
cd /work
case "$1" in
 grafana)
  tar xzf /dist --strip-components=1 --exclude='*.map' grafana-12.2.0/bin/grafana grafana-12.2.0/conf grafana-12.2.0/public
  export GF_SECURITY_ADMIN_PASSWORD="$(cat /run/password)"
  exec bin/grafana server --homepath=/work ;;
 alloy|loki)
  gzip -dc /dist > "$1"
  chmod 755 "$1";;
 *)
  case "$1" in
   prometheus) ver=3.16.0;;
   blackbox_exporter) ver=0.29.1;;
   alertmanager) ver=0.35.0;;
  esac
  tar xOzf /dist "$1-$ver.linux-amd64/$1" >"$1"
  chmod 755 "$1";;
esac
exec "./$@"
