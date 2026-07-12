module "k3s-vms" {
  source = "../../modules/vm"
  vm_configs = {
    for k, v in var.k3s_workloads : k => {
      node                = "pve"
      id                  = v.id
      name                = v.name
      description         = v.description
      tags                = toset(concat(["k3s"], v.tags))
      clone_vm_id         = 1001
      cores               = v.cores
      memory_dedicated    = v.memory
      memory_floating     = floor(v.memory * 0.6)
      disksize            = v.disksize
      datastore_id        = "local-lvm"
      ip_address          = v.ip_address
      gateway             = v.gateway
      bridge              = "vmbr0"
      vlan_tag            = null
      username            = v.username
      onboot              = v.onboot
      started             = v.started        
      startup_order       = v.startup_order
      startup_delay_up    = v.startup_delay_up
      startup_delay_down  = v.startup_delay_down
    }
  }
  root_password   = var.root_password
  ssh_public_keys = var.ssh_public_keys
}