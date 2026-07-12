output "vms" {
  value = {
    for k, v in proxmox_virtual_environment_vm.cloud_init_vm : k => {
      id         = v.vm_id
      name       = v.name
      ip_address = v.initialization[0].ip_config[0].ipv4[0].address
      # ip_address = v.ip_address
    }
  }
}