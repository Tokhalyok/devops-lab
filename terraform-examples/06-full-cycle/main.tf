terraform {
  required_version = ">= 1.0"
}

locals {
  container_name = "nginx-fullcycle"
  port           = 8097
}

resource "null_resource" "step1_create_html" {
  provisioner "local-exec" {
    command = <<-BASH
      DATE=$(date +%Y-%m-%d)
      cat > /tmp/fullcycle-index.html << HTML
<!DOCTYPE html>
<html>
<head><meta charset="UTF-8"><title>Full Cycle</title>
<style>body{background:#1a1a2e;color:white;font-family:sans-serif;text-align:center;padding:100px}
h1{color:#e94560}</style></head>
<body>
<h1>Toktar Abdulaziz</h1>
<p>Terraform Пример 6 — Полный цикл</p>
<p>Дата: $DATE</p>
</body></html>
HTML
      echo "HTML создан"
    BASH
  }
}

resource "null_resource" "step2_start_container" {
  depends_on = [null_resource.step1_create_html]
  provisioner "local-exec" {
    command = <<-BASH
      docker rm -f nginx-fullcycle 2>/dev/null || true
      docker run -d --name nginx-fullcycle -p 8097:80 nginx:latest
      sleep 2
      echo "Контейнер запущен"
    BASH
  }
  provisioner "local-exec" {
    when    = destroy
    command = "docker rm -f nginx-fullcycle 2>/dev/null || true"
  }
}

resource "null_resource" "step3_configure" {
  depends_on = [null_resource.step2_start_container]
  provisioner "local-exec" {
    command = <<-BASH
      docker cp /tmp/fullcycle-index.html nginx-fullcycle:/usr/share/nginx/html/index.html
      docker exec nginx-fullcycle nginx -s reload
      echo "Nginx настроен"
    BASH
  }
}

resource "null_resource" "step4_smoke_test" {
  depends_on = [null_resource.step3_configure]
  provisioner "local-exec" {
    command = <<-BASH
      sleep 2
      HTTP=$(curl -s -o /dev/null -w "%%{http_code}" http://localhost:8097)
      echo "HTTP Status: $HTTP"
      [ "$HTTP" = "200" ] && echo "PASSED!" || (echo "FAILED!" && exit 1)
    BASH
  }
}

output "url"  { value = "http://localhost:8097" }
output "цикл" { value = "step1_html → step2_container → step3_configure → step4_smoke_test" }
