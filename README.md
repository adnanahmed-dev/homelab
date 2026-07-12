# 🏗️ DevOps HomeLab - Infrastructure as Code

**Source of truth for my personal DevOps homelab.** The goal is to move from manual "Click-Ops" in the Proxmox UI to a fully automated, from-bare-metal-to-cluster infrastructure - and to use it as a playground for practicing Cloud-Native, GitOps, and SRE workflows.

Every layer below has been built, run against real hardware, and verified end-to-end: bake templates → provision infra → configure OS → bootstrap K3s and Ollama.

---

## 🏠 The Hardware

| | |
|---|---|
| **Host** | Dell Optiplex 7060 |
| **CPU / RAM** | Intel i7 (8th Gen) · 40GB DDR4 |
| **Disk** | 256GB NVMe SSD (no additional storage yet) |
| **Hypervisor** | Proxmox VE 9 |

---

## 🛠️ Tech Stack

| Layer | Tool | Purpose |
| :--- | :--- | :--- |
| **Virtualization** | [Proxmox VE](https://www.proxmox.com/) | Type-1 hypervisor hosting VMs and LXCs |
| **Templates** | Custom scripts (`/proxmox`) | Bakes the Cloud-Init VM template and downloads LXC templates |
| **IaC** | [Terraform](https://www.terraform.io/) (`bpg/proxmox` provider) | Provisions VMs and LXCs against the Proxmox API |
| **Configuration** | [Ansible](https://www.ansible.com/) | OS hardening, UFW, K3s bootstrapping, Ollama install |
| **Orchestration** | [K3s](https://k3s.io/) | Lightweight Kubernetes for a home cluster |
| **Local AI** | [Ollama](https://ollama.com/) | Self-hosted LLM inference on a dedicated LXC |

---

## 📐 Architecture

The lab is built as three automation layers, each handing off to the next:

1. **Template Layer (`/proxmox`)** - SSHes into the Proxmox host to bake a Debian cloud-init **VM** template (used to clone K3s nodes) and pull down the Debian/Ubuntu **LXC** templates (used for the AI and Ansible containers).
2. **Infrastructure Layer (`/terraform`)** - Clones those templates into K3s server/agent VMs, an Ollama LXC, and a dedicated Ansible LXC. It also generates a fresh ED25519 keypair for Ansible and automatically distributes the public key to every node it creates - no manual key copying required.
3. **Configuration Layer (`/ansible`)** - Runs *from* the Ansible LXC Terraform just created. Disables swap, applies K3s-required sysctl/UFW rules, bootstraps the K3s server + agents, and installs Ollama with the configured models.

---

## 📁 Repository Layout

```
homelab/
├── proxmox/                 # Template baking (run once per template refresh)
│   ├── prepare-cloudinit-template.sh
│   ├── prepare-lxc-template.sh
│   └── run.sh                # orchestrates both, edit vars at the top
├── terraform/                # Infrastructure provisioning
│   ├── environments/dev/     # your actual variable values live here
│   ├── modules/{vm,lxc}/     # reusable Proxmox resource definitions
│   ├── stacks/{k3s,ai,ansible}/  # workload groupings that consume the modules
│   ├── .env.example          # copy to .env, fill in Proxmox credentials
│   └── run.sh                # docker-compose wrapper around terraform
└── ansible/                  # OS configuration + K3s/Ollama bootstrap
    ├── inventory.yml         # static inventory (see Roadmap - dynamic is planned)
    ├── playbooks/main.yml    # entrypoint playbook
    ├── init.sh               # one-time: installs Docker on the Ansible LXC
    └── run.sh                # runs the Ansible container against inventory.yml
```

---

## 🚀 Getting Started

### Prerequisites
- An SSH keypair on your workstation at `~/.ssh/id_ed25519` (used to reach the Proxmox host and the freshly built VM template).
- Root SSH access to the Proxmox host.
- Docker + Docker Compose on your workstation (used to run Terraform in a container - see `terraform/README.md`).

### 1. Bake the templates (`/proxmox`)
```bash
cd proxmox
chmod +x run.sh
# Edit the variables at the top of run.sh: proxmox_host, vmid, image_url, lxc_templates, etc.
./run.sh
```
This builds the Cloud-Init **VM** template Terraform will clone for K3s nodes, and downloads the **LXC** templates used for the Ollama and Ansible containers.

### 2. Provision the infrastructure (`/terraform`)
```bash
cd terraform
cp .env.example .env        # fill in your Proxmox API URL, token, and root password
# Review/adjust terraform/environments/dev/config.auto.tfvars for node specs, IPs, etc.
chmod +x run.sh
./run.sh plan dev
./run.sh apply dev
```
When `apply` finishes, check the outputs - it prints the Ansible LXC's IP address, along with every K3s node and the Ollama container's IP, so you don't need to go hunting in the Proxmox UI:
```bash
docker compose run --rm terraform -chdir=environments/dev output
```

### 3. Configure the OS + bootstrap K3s/Ollama (`/ansible`)
SSH into the Ansible LXC using the IP from the Terraform output above (auth is already handled - Terraform generated a dedicated key and pushed it to every node):
```bash
ssh root@<ansible_lxc_ip>

# the base template is minimal - git isn't preinstalled
apt-get update && apt-get install -y git
git clone <this-repo-url>
cd homelab/ansible

chmod +x init.sh run.sh
./init.sh    # one-time: installs Docker + Compose on this LXC
./run.sh     # spins up the Ansible container and runs playbooks/main.yml
```

That's the full loop, verified start to finish on a freshly wiped Proxmox host.

---

## 🌐 Current Node Layout

| Role | VMID | IP | Provisioned by |
| :--- | :--- | :--- | :--- |
| Cloud-Init template | 1001 | - | `proxmox/prepare-cloudinit-template.sh` |
| K3s server (c1) | 201 | 192.168.18.201 | `terraform/stacks/k3s` |
| K3s agent (c1) | 211 | 192.168.18.211 | `terraform/stacks/k3s` |
| K3s agent (c1) | 212 | 192.168.18.212 | `terraform/stacks/k3s` |
| Ollama LXC | 601 | 192.168.18.231 | `terraform/stacks/ai` |
| Ansible LXC | 102 | 192.168.18.230 | `terraform/stacks/ansible` |

> The VMID and IP-octet numbering don't follow the same scheme yet (e.g. Ollama is VMID `601` but IP `.231`) - bringing these into alignment is on the roadmap below.

---

## 📈 Roadmap

**Done**
- [x] Manual Proxmox setup and initial VM testing
- [x] Automated VM + LXC template baking (`/proxmox`)
- [x] Automated infrastructure provisioning with Terraform
- [x] Automated OS hardening + K3s cluster bootstrap via Ansible
- [x] Ollama deployment via Ansible

**Next up**
- [ ] pfSense + Tailscale for network segmentation and secure remote access
- [ ] Dynamic Ansible inventory (replacing the current static `inventory.yml`)
- [ ] More AI workloads: Open WebUI, Qdrant, n8n, and additional LXCs
- [ ] VS Code Server for in-browser development
- [ ] GitLab/Gitea + CI/CD pipelines
- [ ] Deploy and practice microservices / agentic AI apps
- [ ] Practice general app deployment patterns on K3s
- [ ] Align VMID and IP-range numbering into one consistent scheme
- [ ] Broader self-hosted services (media, notes, monitoring, etc.)
- [ ] GitOps with ArgoCD
- [ ] Observability stack (Prometheus/Grafana)

**Prod-readiness track** (deferred - this lab currently targets a single Proxmox host with local state)
- [ ] Move `node_name` out of hardcoded stack values into `.env`/Vault to support multiple Proxmox nodes
- [ ] Remote Terraform state (with locking) instead of local `terraform.tfstate`
- [ ] Multi-node Proxmox cluster support (template baking + resource placement per node)
- [ ] Proper secrets management (Vault, SOPS, or similar) instead of local `.env`/`.tfvars` files

---

## ✍️ Learning Logs

I write up the "aha!" moments and dead ends from this project here:

- **LinkedIn:** [Adnan Ahmed](https://www.linkedin.com/in/adnanahmed-dev/)
- **Blog:** coming soon

---

*"If you have to do it twice, automate it."*