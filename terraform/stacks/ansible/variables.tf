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

variable "ansible_ssh_private_key" {
  description = "SSH private key for Ansible access."
  type        = string
  sensitive   = true
}

variable "ansible_workload" {
  description = "Map of Ansible workload configurations."
  type = object({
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

    # Behaviour
    onboot      = optional(bool, true)
    started     = optional(bool, true)

    # Startup ordering
    startup_order       = optional(number, null)
    startup_delay_up    = optional(number, null)
    startup_delay_down  = optional(number, null)
  })
}