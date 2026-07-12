k3s_workloads = {
  "k3s-c1-server-1"	= {  id = 201, name = "k3s-c1-server-1", tags = ["k3s-c1","k3s-server"], cores = 2, memory = 2048, disksize = 10, ip_address = "192.168.18.201/24", gateway = "192.168.18.1", username = "root", started = true, onboot = true, startup_order = 10, }
  "k3s-c1-agent-1"	= {  id = 211, name = "k3s-c1-agent-1",	 tags = ["k3s-c1","k3s-agent"],  cores = 1, memory = 1024, disksize = 10, ip_address = "192.168.18.211/24", gateway = "192.168.18.1", username = "root", started = true, onboot = true, startup_order = 11, }
  "k3s-c1-agent-2"	= {  id = 212, name = "k3s-c1-agent-2",	 tags = ["k3s-c1","k3s-agent"],  cores = 1, memory = 1024, disksize = 10, ip_address = "192.168.18.212/24", gateway = "192.168.18.1", username = "root", started = true, onboot = true, startup_order = 11, }
}

ai_workloads = {
  "ollama" = {
    id            = 601
    name          = "ollama"
    description   = "Ollama - Local LLM Inference"
    tags          = ["always-on"]
    cores         = 8
    memory        = 8192
    disksize      = 30
    ip_address    = "192.168.18.231/24"
    gateway       = "192.168.18.1"
    onboot        = true
    started       = true
    startup_order = 20
  }
}

ansible_workload = {
  id              = 102
  name            = "ansible"
  description     = "Ansible Workload"
  tags            = []
  cores           = 2
  memory          = 2048
  disksize        = 10
  ip_address      = "192.168.18.230/24"
  gateway         = "192.168.18.1"
  onboot          = true
  started         = true
  startup_order   = 30
}