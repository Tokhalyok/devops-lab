terraform {
  required_providers {
    null = {
      source  = "hashicorp/null"
      version = "~> 3.0"
    }
  }
}

resource "null_resource" "nginx_container" {
  provisioner "local-exec" {
    command = "docker run -d --name nginx-devops -p 8080:80 nginx:latest"
  }

  provisioner "local-exec" {
    when    = destroy
    command = "docker rm -f nginx-devops 2>/dev/null || true"
  }
}
