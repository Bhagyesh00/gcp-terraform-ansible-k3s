#!/usr/bin/env bash
# Build ansible/inventory.ini from the Terraform outputs.
set -euo pipefail

cd "$(dirname "$0")/.."

ip=$(terraform -chdir=terraform output -raw vm_ip)
user=$(terraform -chdir=terraform output -raw ssh_user)

printf '[k3s]\nk3s-1 ansible_host=%s ansible_user=%s\n' "$ip" "$user" > ansible/inventory.ini
echo "Inventory written for $ip"
