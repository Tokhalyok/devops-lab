terraform {
  required_version = ">= 1.0"
}

variable "container_name" {
  description = "Имя Docker-контейнера"
  type        = string
  default     = "nginx-example1"
}

variable "container_port" {
  description = "Внешний порт"
  type        = number
  default     = 8090
}

variable "student_name" {
  description = "Имя студента"
  type        = string
  default     = "Toktar Abdulaziz"
}

resource "null_resource" "nginx" {
  provisioner "local-exec" {
    command = <<-BASH
      echo "Студент: ${var.student_name}"
      echo "Контейнер: ${var.container_name} → порт ${var.container_port}"
      docker rm -f ${var.container_name} 2>/dev/null || true
      docker run -d --name ${var.container_name} -p ${var.container_port}:80 nginx:latest
    BASH
  }
  provisioner "local-exec" {
    when    = destroy
    command = "docker rm -f nginx-example1 2>/dev/null || true"
  }
}

output "url" {
  value = "http://localhost:${var.container_port}"
}
