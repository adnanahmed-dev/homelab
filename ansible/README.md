## 🤖 Ansible - OS Configuration & Cluster Bootstrap

This directory runs **from inside the dedicated Ansible LXC** that Terraform provisions (`terraform/stacks/ansible`) - it isn't meant to run from your workstation. Terraform already generates an ED25519 keypair for it and distributes the public half to every K3s node and the Ollama LXC, so passwordless root SSH is ready to go by the time you log in.

---

### 1. Get onto the Ansible LXC

Grab the IP from your Terraform output (`ansible_lxc_ip`), then:

```bash
ssh root@<ansible_lxc_ip>
```

### 2. Clone the repo

The LXC template is minimal - `git` isn't preinstalled:

```bash
apt-get update && apt-get install -y git
git clone <this-repo-url>
cd homelab/ansible
```

### 3. One-time setup: `init.sh`

Installs Docker + Compose on the LXC itself. **Only needs to run once** per LXC lifetime - it's not re-run on every deploy, unlike `run.sh`.

```bash
chmod +x init.sh run.sh
./init.sh
```

### 4. Run the playbook: `run.sh`

```bash
./run.sh
```

This starts the pinned Ansible container (`docker-compose.yml`), runs `playbooks/main.yml` against `inventory.yml`, then tears the container back down. Safe to re-run - every role is written to be idempotent.

---

### Inventory

`inventory.yml` is currently **static** (a dynamic inventory generated from Terraform state is on the roadmap). Two top-level groups:

| Group | Hosts | Purpose |
| :--- | :--- | :--- |
| `k3s` → `k3s-c1` → `k3s-c1-server` / `k3s-c1-agent` | `k3s-c1-server-1`, `k3s-c1-agent-1`, `k3s-c1-agent-2` | The K3s cluster |
| `ollama` | `ollama-1` | The Ollama LXC |

Cluster-wide variables (K3s version, CIDR ranges, NodePort range, etc.) live under `k3s.vars`; per-cluster variables (server IP, token path) live under `k3s.children.k3s-c1.vars`. If you add a second cluster later, duplicate the `k3s-c1` block as `k3s-c2` with its own `vars`.

---

### Roles (run in this order by `playbooks/main.yml`)

| Role | Runs on | Does |
| :--- | :--- | :--- |
| `prepare` | all hosts | apt update, install `curl` |
| `k3s-prepare` | `k3s` group | disables swap, loads `br_netfilter`/`overlay`, sets K8s sysctls, configures UFW, populates `/etc/hosts` |
| `k3s-server` | `k3s-c*-server` | installs K3s in server mode, waits for Ready, saves the join token + kubeconfig back to the Ansible controller |
| `k3s-agent` | `k3s-c*-agent` | installs K3s in agent mode using the token saved by `k3s-server`, waits for the node to join |
| `ollama` | `ollama` group | installs Ollama, configures the systemd bind address/port, pulls the models listed in `inventory.yml` |

---

### Heads up: Docker Compose version

`init.sh` currently installs Debian's `docker.io` + `docker-compose` (the older, hyphenated v1 package), while `run.sh` invokes `docker compose` (the v2 `compose` subcommand). On this repo's tested Debian 13 (trixie) template these have worked together, but if you rebuild against a different base image and hit `docker: 'compose' is not a docker command`, swap the package in `init.sh` for `docker-compose-v2` (Debian-native) or install the official `docker-compose-plugin` from Docker's apt repo.

---

### Fetching results

- The kubeconfig for the cluster is fetched to the Ansible controller (this LXC) under `local_tmp_dir` (see `inventory.yml`, default `/tmp/k3s-ansible/c1/k3s.yaml`) with `127.0.0.1` rewritten to the real server IP - copy it off the LXC to use `kubectl` from your workstation.
- The join token is cached alongside it at `local_tmp_dir/node-token`, which is what lets you safely re-run the playbook without re-provisioning the server.