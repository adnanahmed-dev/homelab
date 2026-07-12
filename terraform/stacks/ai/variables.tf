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

variable "ai_workloads" {
  type = map(object({
    # Identity
    id          = number
    name        = string
    description = optional(string, "")
    tags        = list(string)

    # Resources
    cores       = number
    memory      = number # MiB dedicated RAM
    disksize    = number # GiB

    # Network
    ip_address  = string
    gateway     = string

    # Behaviour
    onboot      = optional(bool, true)
    started     = optional(bool, true)

    # Startup ordering
    startup_order       = optional(number, null)
    startup_delay_up    = optional(number, null)
    startup_delay_down  = optional(number, null)
  }))
}