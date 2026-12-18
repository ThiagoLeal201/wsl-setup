#!/usr/bin/env bash
# Configura o Linux dentro do WSL: aplica linux/playbook.yml (base comum)
# e depois os extras do WSL (windows/wsl/playbook.yml), numa execução só.
# Uso: bash bootstrap.sh [opções do ansible-playbook]
#   ex.: bash bootstrap.sh --tags kubernetes
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"

EXTRA_PLAYBOOKS="$here/playbook.yml" exec bash "$here/../../linux/bootstrap.sh" "$@"
