resource "proxmox_virtual_environment_container" "lxc" {
  for_each = var.lxc_configs

  node_name     = each.value.node
  vm_id         = each.value.id
  description   = "Managed by Terraform<br/>Key: ${each.key}<br/>${each.value.description}"
  tags          = toset(concat(["terraform"], each.value.tags))
  start_on_boot = each.value.onboot
  started       = each.value.started

  operating_system {
    template_file_id  = each.value.template_file_id
    type              = each.value.os_type
  }

  cpu {
    cores = each.value.cores
  }

  memory {
    dedicated = each.value.memory
    swap      = each.value.swap # set to 0 to disable swap
  }

  disk {
    datastore_id = each.value.datastore_id
    size         = each.value.disk_size
  }

  network_interface {
    name     = "eth0"
    bridge   = each.value.bridge
    vlan_id  = each.value.vlan_tag
    firewall = true
  }

  initialization {
    hostname = each.value.name

    user_account {
      password = var.root_password
      keys     = var.ssh_public_keys
    }

    ip_config {
      ipv4 {
        address = each.value.ip_address
        gateway = each.value.gateway
      }
    }

    dns {
      servers = each.value.dns_servers
      domain  = each.value.dns_domain
    }
  }

  startup {
    order      = each.value.startup_order
    up_delay   = each.value.startup_delay_up
    down_delay = each.value.startup_delay_down
  }

  # Unprivileged is safer; flip to false only for containers needing raw device access (e.g. GPU passthrough via CUDA/ROCm).
  unprivileged = each.value.unprivileged

  # Required for Docker-inside-LXC or any workload that needs nesting.
  features {
    nesting = each.value.features_nesting
    fuse    = each.value.features_fuse
  }

  # Optional: extra bind-mounts for model storage, datasets, etc.
  dynamic "mount_point" {
    for_each = each.value.mount_points
    content {
      volume    = mount_point.value.volume       # e.g. "/mnt/pve/nfs-models"
      path      = mount_point.value.path         # mountpoint inside the container
      size      = mount_point.value.size         # only relevant for volume mounts
      read_only = mount_point.value.read_only
    }
  }
}