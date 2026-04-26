terraform {
  required_version = ">= 1.0"
}

locals {
  project        = "devops-lab"
  student        = "Toktar"
  environment    = "development"
  container_name = "${local.project}-${local.environment}"
}

resource "null_resource" "nginx_locals" {
  provisioner "local-exec" {
    command = <<-BASH
      echo "Проект: ${local.project} | Среда: ${local.environment}"
      docker rm -f ${local.container_name} 2>/dev/null || true
      docker run -d --name ${local.container_name} -p 8091:80 \
        --label project=${local.project} nginx:latest
    BASH
  }
  provisioner "local-exec" {
    when    = destroy
    command = "docker rm -f devops-lab-development 2>/dev/null || true"
  }
}

output "container_name" { value = local.container_name }
output "environment"    { value = local.environment }
output "url"            { value = "http://localhost:8091" }
