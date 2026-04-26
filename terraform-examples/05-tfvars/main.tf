terraform {
  required_version = ">= 1.0"
}

variable "student_name"   { type = string }
variable "container_name" { type = string }
variable "port"           { type = number }
variable "environment"    { type = string }

resource "null_resource" "nginx_tfvars" {
  provisioner "local-exec" {
    command = <<-BASH
      echo "Студент: ${var.student_name} | Среда: ${var.environment}"
      docker rm -f ${var.container_name} 2>/dev/null || true
      docker run -d --name ${var.container_name} -p ${var.port}:80 \
        --label env=${var.environment} nginx:latest
    BASH
  }
  provisioner "local-exec" {
    when    = destroy
    command = "docker rm -f nginx-tfvars 2>/dev/null || true"
  }
}

output "info" {
  value = "Студент: ${var.student_name} | http://localhost:${var.port}"
}
