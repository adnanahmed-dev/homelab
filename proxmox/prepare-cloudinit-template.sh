#!/bin/bash
set -euo pipefail

VMID="${VMID:-9000}"
NODE_STORAGE="${NODE_STORAGE:-local-lvm}"
IMAGE_URL="${IMAGE_URL:-https://cloud.debian.org/images/cloud/trixie/latest/debian-13-generic-amd64.qcow2}"

# Extract the filename from the URL (e.g., debian-13-generic-amd64.qcow2)
IMAGE_FILENAME=$(basename "$IMAGE_URL")

# Strip extension to get a clean base string for paths and names
IMAGE_BASE_NAME="${IMAGE_FILENAME%.qcow2}"
IMAGE_BASE_NAME="${IMAGE_BASE_NAME%.img}" # Handles Ubuntu's .img extension too

IMAGE_PATH_BASE="/var/lib/vz/template/iso/${IMAGE_FILENAME}"
IMAGE_PATH_WORK="/var/lib/vz/template/iso/${IMAGE_BASE_NAME}.customized.qcow2"

# Generate a clean template name (e.g., template-debian-13-generic-amd64)
TEMPLATE_NAME="cloudinit-${IMAGE_BASE_NAME}"

FORCE_REBUILD="${FORCE_REBUILD:-false}"

# Check if template already exists
if qm list | awk -v vmid="${VMID}" '$1 == vmid { found=1 } END { exit !found }'; then
    if [ "$FORCE_REBUILD" = "true" ]; then
        echo "FORCE_REBUILD is set. Proceeding to rebuild the template."
        qm destroy $VMID --purge 2>/dev/null || qm destroy "$VMID"
    else
        echo "Template with VMID $VMID already exists. Exiting."
        exit 0
    fi
fi

# Download once, keep pristine
echo ">>> Checking cloud image"
if [ ! -f "$IMAGE_PATH_BASE" ]; then
  echo ">>> Downloading cloud image"
  wget --progress=bar:force:noscroll --show-progress -O "$IMAGE_PATH_BASE" "$IMAGE_URL"
fi

# Always start customization from a fresh copy of the pristine base
cp -f "$IMAGE_PATH_BASE" "$IMAGE_PATH_WORK"

echo ">>> Injecting qemu-guest-agent and prepping image offline"
apt-get install -y libguestfs-tools
virt-customize -a "$IMAGE_PATH_WORK" --install qemu-guest-agent
virt-sysprep -a "$IMAGE_PATH_WORK" --operations defaults,-ssh-userdir

qm create $VMID --name "$TEMPLATE_NAME" \
  --memory 1024 \
  --cores 1 \
  --sockets 1 \
  --cpu x86-64-v2-AES \
  --numa 0 \
  --ostype l26 \
  --machine q35 \
  --bios ovmf \
  --net0 virtio,bridge=vmbr0,firewall=1

qm importdisk $VMID "$IMAGE_PATH_WORK" $NODE_STORAGE
qm set $VMID --efidisk0 $NODE_STORAGE:1,efitype=4m,pre-enrolled-keys=1,ms-cert=2023
qm set $VMID --scsi0 $NODE_STORAGE:vm-$VMID-disk-0,discard=on,iothread=1,ssd=1
qm set $VMID --scsihw virtio-scsi-single
qm set $VMID --ide2 $NODE_STORAGE:cloudinit
qm set $VMID --boot order=scsi0
qm set $VMID --serial0 socket --vga serial0
qm set $VMID --agent 1
qm set $VMID --ipconfig0 ip=dhcp

# Configure Cloud-Init user and SSH keys only if they are provided
if [ -n "${CI_USER:-}" ] && [ -n "${CI_SSH_KEY:-}" ]; then
  qm set $VMID --ciuser "$CI_USER"
  qm set $VMID --sshkeys <(echo "$CI_SSH_KEY")
fi

qm resize $VMID scsi0 10G
qm template $VMID

cleanup() {
  echo ">>> Cleaning up"
  rm -f "$IMAGE_PATH_WORK"
}
trap cleanup EXIT