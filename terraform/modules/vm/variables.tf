variable "root_password" {
  description = "Root password injected into every container."
  type        = string
  sensitive   = true
}

variable "ssh_public_keys" {
  description = "SSH public keys added to root's authorized_keys in every container."
  type        = list(string)
  sensitive   = true
}

variable "vm_configs" {
  description = "Map of VM configurations keyed by a logical name."
  type = map(object({
    node        = string

    # Identity
    id          = number
    name        = string
    description = optional(string, "")
    tags        = list(string)

    # Template
    clone_vm_id = number # VM ID to clone from

    # Resources
    cores             = number
    memory_dedicated  = number # MiB dedicated RAM
    memory_floating   = number # MiB floating (balloon) RAM
    disksize          = number # GiB
    datastore_id      = string

    # Network
    ip_address  = string # CIDR notation, e.g. "XXX.XXX.XX.XX/XX"
    gateway     = string
    bridge      = string
    vlan_tag    = optional(number, null)
    username    = string

    # Behaviour
    onboot      = optional(bool, true)
    started     = optional(bool, true)

    # Startup ordering
    startup_order      = optional(number, null)
    startup_delay_up   = optional(number, null)
    startup_delay_down = optional(number, null)
  }))
}