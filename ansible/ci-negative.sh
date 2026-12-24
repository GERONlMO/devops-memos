#!/bin/bash
# Run in a disposable checkout of an approved commit, with trusted inventory.
set -euo pipefail
cd ansible
ansible-playbook -i inventory.ini site.yml --syntax-check
file=templates/app.conf.j2
cp "$file" "$file.original"
trap 'mv "$file.original" "$file"' EXIT
sed -i 's/proxy_read_timeout /proxy_read_timout /' "$file"
grep -q 'proxy_read_timout ' "$file"
ansible-playbook -i inventory.ini site.yml --become --tags proxy
