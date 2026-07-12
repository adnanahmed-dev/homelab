module "ansible-lxc" {
  source = "../../modules/lxc"
  lxc_configs = {
    (var.ansible_workload.name) = {
      node        = "pve"

      # Identity
      id          = var.ansible_workload.id
      name        = var.ansible_workload.name
      description = var.ansible_workload.description
      tags        = toset(concat(["ansible"], var.ansible_workload.tags))

      # Template
      template_file_id  = "local:vztmpl/debian-13-standard_13.1-2_amd64.tar.zst"
      os_type           = "debian"

      # Resources
      cores         = var.ansible_workload.cores
      memory        = var.ansible_workload.memory
      swap          = 512
      disk_size     = var.ansible_workload.disksize
      datastore_id  = "local-lvm"

      # Network
      ip_address    = var.ansible_workload.ip_address
      gateway       = var.ansible_workload.gateway
      bridge        = "vmbr0"
      vlan_tag      = null
      dns_servers   = ["1.1.1.1", "8.8.8.8"]
      dns_domain    = ""

      # Behaviour
      onboot        = true
      started       = true
      unprivileged  = true

      # LXC features
      features_nesting  = true
      features_fuse     = false

      # Startup ordering
      startup_order       = var.ansible_workload.startup_order
      startup_delay_up    = var.ansible_workload.startup_delay_up
      startup_delay_down  = var.ansible_workload.startup_delay_down
    }
  }
  root_password   = var.root_password
  ssh_public_keys = var.ssh_public_keys
}

resource "null_resource" "ansible_bootstrap" {
  depends_on = [module.ansible-lxc]

  connection {
    type        = "ssh"
    host        = split("/", var.ansible_workload.ip_address)[0]
    user        = "root"
    private_key = var.ansible_ssh_private_key
  }

  provisioner "file" {
    content     = var.ansible_ssh_private_key
    destination = "/root/.ssh/id_ed25519"
  }

  provisioner "remote-exec" {
    inline = [
      "chmod 600 /root/.ssh/id_ed25519"
    ]
  }
}