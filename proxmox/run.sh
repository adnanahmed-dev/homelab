proxmox_host=192.168.18.100
vmid=1001
ci_user="root"
ci_ssh_key=$(cat ~/.ssh/id_ed25519.pub)
image_url="https://cloud.debian.org/images/cloud/trixie/latest/debian-13-generic-amd64.qcow2"
# image_url="https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
force_rebuild="false"
template_storage="local"
lxc_templates=("debian-13-standard_13.1-2_amd64.tar.zst" "ubuntu-26.04-standard_26.04-1_amd64.tar.zst")

# Build a properly-quoted list of template args for the remote shell
quoted_templates=""
for t in "${lxc_templates[@]}"; do
  quoted_templates+=" $(printf '%q' "$t")"
done

# 1. Copy the scripts to Proxmox
scp -i ~/.ssh/id_ed25519 -o StrictHostKeyChecking=no ./prepare-cloudinit-template.sh root@${proxmox_host}:/tmp/prepare-cloudinit-template.sh
scp -i ~/.ssh/id_ed25519 -o StrictHostKeyChecking=no ./prepare-lxc-template.sh root@${proxmox_host}:/tmp/prepare-lxc-template.sh

# 2. Execute with all variables passed explicitly
ssh -i ~/.ssh/id_ed25519 -o StrictHostKeyChecking=no root@${proxmox_host} \
  "chmod +x /tmp/prepare-cloudinit-template.sh && VMID=${vmid} CI_USER='${ci_user}' CI_SSH_KEY='${ci_ssh_key}' FORCE_REBUILD='${force_rebuild}' IMAGE_URL='${image_url}' /tmp/prepare-cloudinit-template.sh"

ssh -i ~/.ssh/id_ed25519 -o StrictHostKeyChecking=no root@${proxmox_host} \
  "chmod +x /tmp/prepare-lxc-template.sh && STORAGE=${template_storage} /tmp/prepare-lxc-template.sh ${quoted_templates}"