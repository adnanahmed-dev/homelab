#!/bin/bash
set -euo pipefail

# 1. Define your target storage (usually 'local' for templates)
STORAGE="${STORAGE:-local}"
TEMPLATES=("$@")

# 2. Update the Proxmox appliance database
echo ">>> Updating Proxmox LXC template database..."
pveam update

# 3. Loop through the templates array and download each template if it doesn't exist
for TEMPLATE in "${TEMPLATES[@]}"; do
  echo ">>> Downloading $TEMPLATE"
  pveam download $STORAGE $TEMPLATE
done

# 4. List downloaded templates to verify
echo ">>> Available templates on '$STORAGE':"
pveam list $STORAGE
