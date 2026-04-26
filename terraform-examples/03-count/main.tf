terraform {
  required_version = ">= 1.0"
}

variable "instance_count" {
  description = "Сколько контейнеров запустить"
  type        = number
  default     = 3
}

resource "null_resource" "nginx_cluster" {
  count = var.instance_count

  provisioner "local-exec" {
    command = <<-BASH
      CONTAINER="nginx-${count.index}"
      PORT="${8092 + count.index}"
      echo "Запускаю #${count.index}: $CONTAINER на порту $PORT"
      docker rm -f $CONTAINER 2>/dev/null || true
      docker run -d --name $CONTAINER -p $PORT:80 \
        --label instance="${count.index}" nginx:latest
    BASH
  }
  provisioner "local-exec" {
    when    = destroy
    command = "docker rm -f nginx-${count.index} 2>/dev/null || true"
  }
}

output "instances" {
  value = [for i in range(var.instance_count) : "nginx-${i} → http://localhost:${8092 + i}"]
}
