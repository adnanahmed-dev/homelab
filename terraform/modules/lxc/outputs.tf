output "containers" {
  value = {
    for k, v in proxmox_virtual_environment_container.lxc : k => {
      id         = v.vm_id
      name       = k
      ip_address = v.initialization[0].ip_config[0].ipv4[0].address
    }
  }
}