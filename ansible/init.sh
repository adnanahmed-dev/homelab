#!/bin/bash
set -euo pipefail

echo ">>> Updating apt cache"
apt-get update

echo ">>> Installing dependencies"
apt-get install -y docker.io docker-compose

echo ">>> Enabling Docker service"
systemctl enable --now docker

echo ">>> Versions:"
docker --version
docker compose version