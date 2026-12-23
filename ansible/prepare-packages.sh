#!/usr/bin/env bash
# Run from ansible/ on the controller. Keep cached binaries outside Git.
set -euo pipefail
out=${1:?Pass an external directory for the Docker bundle}
mkdir -p "$out/debs"
cp docker.sha256 "$out/debs/SHA256SUMS"
(
 cd "$out/debs"
 while read -r hash file; do
   [[ "$hash" =~ ^[0-9a-f]{64}$ && "$file" =~ ^[a-z0-9._~+-]+_amd64.deb$ ]]
   if [[ ! -f "$file" ]]; then
     curl -fsSL --retry 2 "https://download.docker.com/linux/ubuntu/dists/noble/pool/stable/amd64/$file" -o "$file"
   fi
 done <SHA256SUMS
 sha256sum --strict -c SHA256SUMS
)
tar -C "$out/debs" -cf "$out/docker.tar" SHA256SUMS $(awk '{print $2}' docker.sha256)
