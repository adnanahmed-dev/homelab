## 🧱 Proxmox - Template Preparation

This is the first layer to run, and the only one that talks to the Proxmox host directly rather than through Terraform. It bakes the two kinds of templates everything downstream clones from.

| Script | Produces | How |
| :--- | :--- | :--- |
| `prepare-cloudinit-template.sh` | One Cloud-Init **VM** template (used for K3s nodes) | Downloads a Debian/Ubuntu cloud image, injects `qemu-guest-agent` offline with `virt-customize`, converts it to a Proxmox VM template |
| `prepare-lxc-template.sh` | One or more **LXC** templates (used for the Ollama and Ansible containers) | `pveam download` against the Proxmox appliance catalog |

`run.sh` copies both scripts to the Proxmox host over SSH and runs them there - nothing needs to be installed on the host beforehand beyond a working Proxmox VE install.

---

### Usage

Edit the variables at the top of `run.sh` first:

```bash
proxmox_host=192.168.18.100          # your Proxmox host
vmid=1001                            # VMID for the resulting VM template
ci_user="root"                       # cloud-init default user
image_url="https://cloud.debian.org/images/cloud/trixie/latest/debian-13-generic-amd64.qcow2"
force_rebuild="false"                # set true to destroy + rebuild an existing template
template_storage="local"             # where LXC templates are stored
lxc_templates=("debian-13-standard_13.1-2_amd64.tar.zst" "ubuntu-26.04-standard_26.04-1_amd64.tar.zst")
```

Then:

```bash
chmod +x run.sh
./run.sh
```

This uses `~/.ssh/id_ed25519` to reach the Proxmox host - make sure that key's public half is authorized on the host as `root`, and that it's the same key you plan to use later for the cloud-init `CI_SSH_KEY`.

---

### Notes on idempotency

- **VM template**: `prepare-cloudinit-template.sh` checks whether a template with `VMID` already exists and exits early unless `FORCE_REBUILD=true`. Re-running `run.sh` without changing `vmid` is safe.
- **LXC templates**: `prepare-lxc-template.sh` calls `pveam download` for each entry in `lxc_templates`. If you add a new template to the array, only the new one needs fetching - but if a listed template is already present, check the `pveam download` output; depending on your Proxmox version it may either skip silently or exit non-zero. Since the script has `set -euo pipefail`, a non-zero exit there would stop the loop - worth confirming on your version before relying on it in a fully unattended re-run.

### When to re-run

Re-run this layer whenever you want to:
- Bump the base Debian/Ubuntu image version
- Pick up a new LXC template
- Rebuild the VM template after changing what gets baked in (e.g. adding another guest-agent package)

Terraform doesn't track these templates in its own state - it just references them by ID/name - so if a template gets deleted from Proxmox outside of this script, `terraform apply` will fail deep inside the clone/create call rather than with an obvious "template not found" error. Worth remembering if `apply` fails mysteriously.