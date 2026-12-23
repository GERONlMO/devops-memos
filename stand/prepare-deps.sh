#!/bin/bash
set -euo pipefail
mkdir -p deps
docker run --rm postgres:18 bash -ec 'apt-get -o Acquire::ForceIPv4=true update >&2; apt-get -o Acquire::ForceIPv4=true --no-install-recommends --download-only -y install pgbackrest >&2; cd /var/cache/apt/archives; tar -cf - *.deb' | tar -xf - -C deps
