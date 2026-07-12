output "ansible_private_key_path" {
  value = local_file.ansible_private_key.filename
}

output "k3s_nodes" {
  value = module.k3s-stack.k3s_resources
}

output "ai_workloads" {
  value = module.ai-stack.ai_resources
}

output "ansible_lxc_ip" {
  value = module.ansible-stack.ansible_resource
}