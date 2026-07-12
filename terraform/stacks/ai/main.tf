module "ai-lxcs" {
  source = "../../modules/lxc"
  lxc_configs = {
    for k, v in var.ai_workloads : k => {
      node        = "pve"

      # Identity
      id          = v.id
      name        = v.name
      description = v.description
      tags        = toset(concat(["ai"], v.tags))

      # Template
      template_file_id  = "local:vztmpl/debian-13-standard_13.1-2_amd64.tar.zst"
      os_type           = "debian"

      # Resources
      cores         = v.cores
      memory        = v.memory
      swap          = 512
      disk_size     = v.disksize
      datastore_id  = "local-lvm"

      # Network
      ip_address    = v.ip_address
      gateway       = v.gateway
      bridge        = "vmbr0"
      vlan_tag      = null
      dns_servers   = ["1.1.1.1", "8.8.8.8"]
      dns_domain    = ""

      # Behaviour
      onboot        = v.onboot
      started       = v.started
      unprivileged  = true

      # LXC features
      features_nesting  = true
      features_fuse     = false

      # Startup ordering
      startup_order       = v.startup_order
      startup_delay_up    = v.startup_delay_up
      startup_delay_down  = v.startup_delay_down
    }
  }
  root_password   = var.root_password
  ssh_public_keys = var.ssh_public_keys
}