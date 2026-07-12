provider "proxmox" {
  endpoint  = var.proxmox_api_url
  api_token = "${var.proxmox_api_token_id}=${var.proxmox_api_token_secret}"
  insecure  = true
}

resource "tls_private_key" "ansible" {
  algorithm = "ED25519"
}

resource "local_file" "ansible_private_key" {
  content         = tls_private_key.ansible.private_key_openssh
  filename        = "/data/keys/ansible_ed25519"
  file_permission = "0600" # Restricts read/write access to the owner only
}

resource "local_file" "ansible_public_key" {
  content         = tls_private_key.ansible.public_key_openssh
  filename        = "/data/keys/ansible_ed25519.pub"
  file_permission = "0600" # Restricts read/write access to the owner only
}

module "k3s-stack" {
  source                  = "../../stacks/k3s"
  k3s_workloads           = var.k3s_workloads
  root_password           = var.root_password
  ssh_public_keys         = concat(var.ssh_public_keys, [tls_private_key.ansible.public_key_openssh])
}

module "ai-stack" {
  source                  = "../../stacks/ai"
  ai_workloads            = var.ai_workloads
  root_password           = var.root_password
  ssh_public_keys         = concat(var.ssh_public_keys, [tls_private_key.ansible.public_key_openssh])
}

module "ansible-stack" {
  source                  = "../../stacks/ansible"
  ansible_workload        = var.ansible_workload
  root_password           = var.root_password
  ssh_public_keys         = concat(var.ssh_public_keys, [tls_private_key.ansible.public_key_openssh])
  ansible_ssh_private_key = tls_private_key.ansible.private_key_openssh
}