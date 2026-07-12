#!/bin/bash
set -euo pipefail

echo ">>> Starting Ansible container"
docker compose up -d

echo ">>> Running Ansible playbook"
docker exec -it ansible ansible-playbook playbooks/main.yml -i inventory.yml

echo ">>> Stopping Ansible container"
docker compose down