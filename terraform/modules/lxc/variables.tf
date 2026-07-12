variable "root_password" {
  description = "Root password injected into every container."
  type        = string
  sensitive   = true
}

variable "ssh_public_keys" {
  description	= "SSH public keys added to root's authorized_keys in every container."
  type		= list(string)
  sensitive	= true
}

variable "lxc_configs" {
  description = "Map of LXC container configurations keyed by a logical name."
  type = map(object({
    node  = string

    # Identity
    id            = number
    name          = string
    description   = optional(string, "")
    tags          = list(string)

    # Template
    template_file_id  = string
    os_type           = string # e.g. "debian", "ubuntu", "alpine", etc.

    # Resources
    cores         = number
    memory        = number # MiB dedicated RAM
    swap          = number # MiB swap; 0 to disable
    disk_size     = number # GiB
    datastore_id  = string

    # Network
    ip_address    = string # CIDR notation, e.g. "XXX.XXX.XX.XX/XX"
    gateway       = string
    bridge        = string
    vlan_tag      = optional(number, null)
    dns_servers   = optional(list(string), [])
    dns_domain    = optional(string, "")

    # Behaviour
    onboot        = optional(bool, true)
    started       = optional(bool, true)
    unprivileged  = optional(bool, true)

    # LXC features
    features_nesting  = optional(bool, false) # enable for Docker-in-LXC
    features_fuse     = optional(bool, false) # enable for FUSE mounts (e.g. rclone)

    # Startup ordering
    startup_order       = optional(number, null)
    startup_delay_up    = optional(number, null)
    startup_delay_down  = optional(number, null)

    # Additional bind/volume mounts (model storage, datasets, shared NFS, etc.)
    mount_points = optional(list(object({
      volume    = string
      path      = string
      size      = optional(string, "")
      read_only = optional(bool, false)
    })), [])
  }))
}