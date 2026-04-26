#!/usr/bin/env bash
# =============================================================
# deploy.sh — Главный скрипт деплоя
# Запускает Terraform, затем Ansible в правильном порядке.
# Использование: bash deploy.sh [destroy]
# =============================================================

# --- Настройки безопасности Bash ---
# -e : завершить скрипт при любой ошибке
# -u : завершить при использовании необъявленной переменной
# -o pipefail : ошибка в конвейере = ошибка всей команды
set -euo pipefail

# --- Цвета для красивого вывода в терминал ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color (сброс цвета)

# --- Вспомогательные функции логирования ---
log_info()    { echo -e "${BLUE}[INFO]${NC}  $*"; }
log_success() { echo -e "${GREEN}[OK]${NC}    $*"; }
log_warn()    { echo -e "${YELLOW}[WARN]${NC}  $*"; }
log_error()   { echo -e "${RED}[ERROR]${NC} $*" >&2; }

# --- Баннер ---
print_banner() {
  echo -e "${CYAN}"
  echo "╔══════════════════════════════════════════╗"
  echo "║     DevOps Lab — Deploy Script           ║"
  echo "║     Terraform + Ansible + Docker         ║"
  echo "╚══════════════════════════════════════════╝"
  echo -e "${NC}"
}

# --- Проверка зависимостей ---
# Убеждаемся, что все нужные утилиты установлены,
# прежде чем начинать деплой.
check_dependencies() {
  log_info "Проверяю зависимости..."
  local deps=("terraform" "ansible-playbook" "docker" "curl")
  local missing=()

  for dep in "${deps[@]}"; do
    if ! command -v "$dep" &>/dev/null; then
      missing+=("$dep")
    fi
  done

  if [[ ${#missing[@]} -gt 0 ]]; then
    log_error "Не найдены следующие утилиты: ${missing[*]}"
    log_error "Установи их перед запуском скрипта."
    exit 1
  fi

  # Проверяем, что Docker daemon запущен
  if ! docker info &>/dev/null; then
    log_error "Docker daemon не запущен. Выполни: sudo systemctl start docker"
    exit 1
  fi

  log_success "Все зависимости найдены."
}

# --- Проверка наличия нужных файлов ---
check_files() {
  log_info "Проверяю наличие файлов конфигурации..."
  local required_files=("main.tf" "playbook.yml")

  for file in "${required_files[@]}"; do
    if [[ ! -f "$file" ]]; then
      log_error "Файл '$file' не найден в текущей директории."
      exit 1
    fi
  done

  log_success "Все конфигурационные файлы на месте."
}

# --- Установка Ansible-коллекции community.docker ---
install_ansible_collection() {
  log_info "Проверяю Ansible-коллекцию community.docker..."
  if ! ansible-galaxy collection list 2>/dev/null | grep -q "community.docker"; then
    log_warn "Коллекция community.docker не найдена. Устанавливаю..."
    ansible-galaxy collection install community.docker
    log_success "Коллекция установлена."
  else
    log_success "Коллекция community.docker уже установлена."
  fi
}

# ============================================================
# ЭТАП 1: TERRAFORM
# Инициализируем и применяем конфигурацию.
# terraform init   — скачивает провайдер kreuzwerker/docker
# terraform apply  — создаёт Docker-контейнер с Nginx
# ============================================================
run_terraform() {
  log_info "━━━ ЭТАП 1: Terraform ━━━━━━━━━━━━━━━━━━━━━━━━━"

  # Инициализация (скачивает провайдеры, создаёт .terraform/)
  log_info "Запускаю terraform init..."
  terraform init -upgrade

  # Валидация конфигурации перед применением
  log_info "Проверяю конфигурацию (terraform validate)..."
  terraform validate
  log_success "Конфигурация Terraform корректна."

  # Применяем изменения без интерактивного подтверждения (-auto-approve)
  # В учебном проекте это нормально; в продакшне лучше убрать этот флаг
  log_info "Применяю конфигурацию (terraform apply)..."
  terraform apply -auto-approve

  log_success "Terraform: контейнер создан и запущен."

  # Пауза — даём Nginx время запуститься
  log_info "Ожидаю запуска Nginx (5 секунд)..."
  sleep 5
}

# ============================================================
# ЭТАП 2: ANSIBLE
# Запускаем playbook для настройки содержимого Nginx.
# -i localhost, — явно указываем инвентарь (один хост)
# -v             — подробный вывод (verbose)
# ============================================================
run_ansible() {
  log_info "━━━ ЭТАП 2: Ansible ━━━━━━━━━━━━━━━━━━━━━━━━━━━"

  log_info "Запускаю Ansible Playbook..."
  ansible-playbook playbook.yml \
    -i "localhost," \
    -c local \
    -v

  log_success "Ansible: Nginx настроен, страница обновлена."
}

# ============================================================
# ЭТАП 3: ПРОВЕРКА
# Финальная проверка — убеждаемся, что сайт отвечает.
# ============================================================
run_smoke_test() {
  log_info "━━━ ЭТАП 3: Smoke Test ━━━━━━━━━━━━━━━━━━━━━━━━"

  local url="http://localhost:8080"
  local http_code

  http_code=$(curl -s -o /dev/null -w "%{http_code}" "$url" || echo "000")

  if [[ "$http_code" == "200" ]]; then
    log_success "Smoke test пройден! Сайт доступен: $url"
  else
    log_error "Smoke test провалился. HTTP код: $http_code. URL: $url"
    exit 1
  fi
}

# ============================================================
# DESTROY — удаление всех ресурсов
# Вызывается: bash deploy.sh destroy
# ============================================================
run_destroy() {
  log_warn "Удаляю все ресурсы (terraform destroy)..."
  terraform destroy -auto-approve
  log_success "Все ресурсы удалены."
}

# --- Вывод итоговой информации ---
print_summary() {
  echo ""
  echo -e "${GREEN}╔══════════════════════════════════════════╗${NC}"
  echo -e "${GREEN}║           ДЕПЛОЙ УСПЕШЕН! ✓              ║${NC}"
  echo -e "${GREEN}╠══════════════════════════════════════════╣${NC}"
  echo -e "${GREEN}║  URL:  http://localhost:8080              ║${NC}"
  echo -e "${GREEN}║  Контейнер: nginx-devops                  ║${NC}"
  echo -e "${GREEN}╚══════════════════════════════════════════╝${NC}"
  echo ""
  echo -e "  Для удаления: ${YELLOW}bash deploy.sh destroy${NC}"
  echo ""
}

# ============================================================
# ТОЧКА ВХОДА
# ============================================================
main() {
  print_banner

  # Переходим в директорию скрипта
  # (чтобы скрипт работал из любого места)
  cd "$(dirname "${BASH_SOURCE[0]}")"

  # Обработка аргументов
  if [[ "${1:-}" == "destroy" ]]; then
    run_destroy
    exit 0
  fi

  # Полный деплой
  check_dependencies
  check_files
  install_ansible_collection
  run_terraform
  run_ansible
  run_smoke_test
  print_summary
}

main "$@"
