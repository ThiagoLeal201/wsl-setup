#!/usr/bin/env bash
# Instala o Ansible (se faltar) e aplica a configuração padrão.
# Uso: ./bootstrap.sh [opções do ansible-playbook]
#   ex.: ./bootstrap.sh --tags kubernetes
#        ./bootstrap.sh --check --diff
# EXTRA_PLAYBOOKS (caminhos separados por espaço) roda outros playbooks na mesma
# execução, depois do principal; é assim que windows/wsl/bootstrap.sh aplica os extras do WSL.
set -euo pipefail
cd "$(dirname "$0")"

if ! command -v apt-get >/dev/null 2>&1; then
  echo "Este setup suporta Ubuntu e Debian (usa apt)." >&2
  exit 1
fi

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

read -r -a extra_playbooks <<< "${EXTRA_PLAYBOOKS:-}"
exec ansible-playbook playbook.yml "${extra_playbooks[@]}" --ask-become-pass "$@"
