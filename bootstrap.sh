#!/usr/bin/env bash
# Instala o Ansible (se faltar) e aplica a configuração padrão.
# Uso: ./bootstrap.sh [opções do ansible-playbook]
#   ex.: ./bootstrap.sh --tags kubernetes
#        ./bootstrap.sh --check --diff
set -euo pipefail
cd "$(dirname "$0")"

if [ "$(id -u)" -eq 0 ]; then
  echo "Rode como seu usuário, não como root." >&2
  exit 1
fi

if ! command -v ansible-playbook >/dev/null 2>&1 || ! python3 -c 'import debian' 2>/dev/null; then
  echo ">> Instalando Ansible..."
  sudo apt-get update
  # python3-debian é exigido pelo módulo deb822_repository.
  sudo apt-get install -y ansible python3-debian
fi

exec ansible-playbook playbook.yml --ask-become-pass "$@"
