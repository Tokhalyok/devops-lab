terraform {
  required_version = ">= 1.0"
}

resource "null_resource" "prepare_config" {
  provisioner "local-exec" {
    command = <<-BASH
      echo "Шаг 1: Создаю HTML-файл..."
      mkdir -p /tmp/nginx-config
      echo '<h1>Toktar Abdulaziz - depends_on demo</h1>' > /tmp/nginx-config/index.html
      echo "HTML готов!"
    BASH
  }
}

resource "null_resource" "start_nginx" {
  depends_on = [null_resource.prepare_config]

  provisioner "local-exec" {
    command = <<-BASH
      echo "Шаг 2: Запускаю контейнер (ПОСЛЕ создания HTML)..."
      docker rm -f nginx-depends 2>/dev/null || true
      docker run -d --name nginx-depends -p 8095:80 nginx:latest
      sleep 2
      docker cp /tmp/nginx-config/index.html nginx-depends:/usr/share/nginx/html/index.html
      docker exec nginx-depends nginx -s reload
      echo "Готово! http://localhost:8095"
    BASH
  }
  provisioner "local-exec" {
    when    = destroy
    command = "docker rm -f nginx-depends 2>/dev/null || true"
  }
}

output "порядок" { value = "prepare_config → start_nginx (благодаря depends_on)" }
output "url"     { value = "http://localhost:8095" }
