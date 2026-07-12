## 🛠️ Terraform - Infrastructure Provisioning

This layer clones the templates baked by `/proxmox` into running VMs and LXCs: the K3s server/agent nodes, the Ollama LXC, and the Ansible LXC. It runs entirely inside a pinned `hashicorp/terraform` Docker container, so you don't need Terraform installed locally.

> **Prerequisite:** run `/proxmox/run.sh` first - the VM and LXC templates referenced here must already exist on the Proxmox host, or `apply` will fail.

---

### 1. Proxmox Permissions (Least Privilege)

Instead of using the `root` account, create a dedicated Terraform user and role.

#### A. Create the Custom Role

Via **Datacenter > Permissions > Roles** in the UI, or from the **Proxmox Host Shell**:

```bash
pveum role add TerraformRole -privs "Datastore.Allocate Datastore.AllocateSpace Datastore.Audit SDN.Use Sys.Modify VM.Allocate VM.Audit VM.Clone VM.Config.CDROM VM.Config.CPU VM.Config.Cloudinit VM.Config.Disk VM.Config.HWType VM.Config.Memory VM.Config.Network VM.Config.Options VM.Console VM.PowerMgmt"
```

#### B. Create the User & API Token

1. **Create User**: Go to **Datacenter > Permissions > Users** and add `terraform-user@pve`.
2. **Generate Token**: Go to **API Tokens**, select the user, set the Token ID to `terraform`.
   - **Important**: Uncheck "Privilege Separation" so the token inherits the user's permissions.
3. **Save Secret**: Copy the secret value immediately - you'll need it for `.env`.

#### C. Assign ACL Permissions

1. Go to **Datacenter > Permissions**.
2. Click **Add > User Permission**.
3. Set **Path** to `/`, **User** to `terraform-user@pve`, **Role** to `TerraformRole`.
4. Ensure **Propagate** is checked.

---

### 2. Local Environment Configuration

Secrets are handled via a `.env` file, which is git-ignored - never commit it.

```bash
cp .env.example .env
```

Fill in `.env`:

| Variable | Value |
| :--- | :--- |
| `TF_VAR_proxmox_api_url` | Your PVE URL, e.g. `https://192.168.18.100:8006/` |
| `TF_VAR_proxmox_api_token_id` | `terraform-user@pve!terraform` |
| `TF_VAR_proxmox_api_token_secret` | The secret UUID saved in step 1.B |
| `TF_VAR_ssh_public_key` | The list of public SSH keys, e.g. ["your-workstation's-public-ssh-key"] |
| `TF_VAR_root_password` | Root password injected into every VM/LXC |

Then set your node specs (counts, sizes, IPs) in `environments/dev/config.auto.tfvars` - this file **is** tracked in git (it's whitelisted in `.gitignore`), since it holds shape/topology, not secrets.

---

### 3. Deployment

`run.sh` wraps `docker compose run --rm terraform` so every command runs inside a consistent, pinned Terraform container:

```bash
chmod +x run.sh

# Preview changes
./run.sh plan dev

# Apply
./run.sh apply dev

# Tear down
./run.sh destroy dev
```

`dev` is the environment name - it maps to `environments/dev/`. To view outputs (Ansible LXC IP, K3s node IPs, Ollama IP) after an apply:

```bash
docker compose run --rm terraform -chdir=environments/dev output
```

---

### 4. SSH Troubleshooting

If you recreate VMs/LXCs and get a `REMOTE HOST IDENTIFICATION HAS CHANGED` error, clear the stale key from your local `known_hosts`:

```bash
ssh-keygen -R <VM_OR_LXC_IP>
```

---

### Notes

- `terraform.tfstate` and `.env` are git-ignored on purpose - they contain secrets (including, in state's case, the generated Ansible private key). Treat any copy of this repo that includes them as sensitive.
- The `ansible-stack` module also provisions a `tls_private_key`, writes it to `../data/keys/ansible_ed25519{,.pub}` (mounted from the container's `/data`), and pushes the public half into every other VM/LXC's `authorized_keys` - so Ansible can SSH into every node without any manual key distribution.
- `provider.insecure = true` disables TLS certificate verification against the Proxmox API - fine for a self-signed cert on a home LAN, not something to carry into a real prod environment.

### Single-host assumptions (by design, for now)

This setup currently assumes **one** Proxmox host, referenced twice in the repo in two different forms:
- `proxmox/run.sh` → `proxmox_host` (bare IP, used for SSH template baking)
- `terraform/.env` → `TF_VAR_proxmox_api_url` (full HTTPS URL, used for the Terraform provider's API calls)

These aren't the same code path, so keeping them in sync is manual today. If the host's address ever changes, update both. Each stack module (`k3s`, `ai`, `ansible`) also hardcodes `node = "pve"` internally, which only works because everything currently lives on one node.

None of this is broken - it's just scoped to a single-node homelab. The plan for going beyond that (multiple Proxmox nodes, remote state, real secrets management) is tracked in the root `README.md` roadmap under "Prod-readiness track," rather than solved here preemptively.