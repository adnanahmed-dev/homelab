variable "proxmox_api_url" {
  type = string
}

variable "proxmox_api_token_id" {
  type = string
  sensitive = true
}

variable "proxmox_api_token_secret" {
  type = string
  sensitive = true
}

variable "root_password" {
  description = "Root password injected into every container."
  type = string
  sensitive = true
}

variable "ssh_public_keys" {
  description = "SSH public keys added to root's authorized_keys in every container."
  type = list(string)
  sensitive = true
}

variable "k3s_workloads" {
  description = "Map of K3s node configurations keyed by logical name."
  type = map(object({
      # Identity
      id          = number
      name        = string
      description = optional(string, "")
      tags        = list(string)

      # Resources
      cores       = number
      memory      = number
      disksize    = number

      # Network
      ip_address  = string
      gateway     = string
      username    = string

      # Behaviour
      onboot      = optional(bool, true)
      started     = optional(bool, true)

      # Startup ordering
      startup_order       = optional(number, null)
      startup_delay_up    = optional(number, null)
      startup_delay_down  = optional(number, null)
    }))
}

variable "ai_workloads" {
  type = map(object({
    # Identity
    id            = number
    name          = string
    description   = optional(string, "")
    tags          = list(string)

    # Resources
    cores         = number
    memory        = number # MiB dedicated RAM
    disksize      = number # GiB

    # Network
    ip_address    = string
    gateway       = string

    # Behaviour
    onboot        = optional(bool, true)
    started       = optional(bool, true)

    # Startup ordering
    startup_order       = optional(number, null)
    startup_delay_up    = optional(number, null)
    startup_delay_down  = optional(number, null)
  }))
}

variable "ansible_workload" {
  description = "Ansible workload configurations."
  type = object({
    # Identity
    id            = number
    name          = string
    description   = optional(string, "")
    tags          = list(string)

    # Resources
    cores         = number
    memory        = number
    disksize      = number

    # Network
    ip_address    = string
    gateway       = string

    # Behaviour
    onboot        = optional(bool, true)
    started       = optional(bool, true)

    # Startup ordering
    startup_order       = optional(number, null)
    startup_delay_up    = optional(number, null)
    startup_delay_down  = optional(number, null)
  })
}