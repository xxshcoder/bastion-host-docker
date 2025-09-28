terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {
  host = "unix:///var/run/docker.sock"  # Use "tcp://localhost:2375" for Windows
}

variable "bastion_count" {
  description = "Number of bastion host containers to deploy (for scalability)"
  type        = number
  default     = 1
}

resource "docker_image" "bastion" {
  name = "bastion_ssh:latest"
  build {
    context    = "."
    dockerfile = "Dockerfile"
  }
}

resource "docker_network" "bastion_network" {
  name = "bastion_network"
}

resource "docker_volume" "bastion_logs" {
  count = var.bastion_count
  name  = "bastion_logs_${count.index}"
}

resource "docker_container" "bastion_host" {
  count = var.bastion_count
  image = docker_image.bastion.name
  name  = "bastion-host-${count.index}"

  ports {
    internal = 22
    external = 2222 + count.index
  }

  volumes {
    volume_name    = docker_volume.bastion_logs[count.index].name
    container_path = "/var/log"
  }

  networks_advanced {
    name = docker_network.bastion_network.name
  }

  must_run = true
}
