#!/usr/bin/env bash
# Instala o Ansible (se faltar) e aplica a configuração padrão.
# Uso: ./bootstrap.sh [opções do ansible-playbook]
#   ex.: ./bootstrap.sh --tags kubernetes
#        ./bootstrap.sh --check --diff
# EXTRA_PLAYBOOKS (caminhos separados por espaço) roda outros playbooks na mesma
# execução, depois do principal; é assim que windows/wsl/bootstrap.sh aplica os extras do WSL.
set -euo pipefail
cd "$(dirname "$0")"
export PATH="$HOME/.local/bin:$PATH"

if ! command -v apt-get >/dev/null 2>&1; then
  echo "Este setup suporta Ubuntu e Debian (usa apt)." >&2
  exit 1
fi

if [ "$(id -u)" -eq 0 ]; then
  echo "Rode como seu usuário, não como root." >&2
  exit 1
fi

# deb822_repository (usado nos repositórios apt) exige ansible-core >= 2.15.
min_core=2.15
ansible_ok() {
  command -v ansible-playbook >/dev/null 2>&1 || return 1
  local v
  v=$(ansible --version 2>/dev/null | sed -n 's/.*core \([0-9][0-9.]*\).*/\1/p' | head -1)
  [ -n "$v" ] && [ "$(printf '%s\n' "$min_core" "$v" | sort -V | head -1)" = "$min_core" ]
}

missing=()
command -v ansible-playbook >/dev/null 2>&1 || missing+=(ansible)
python3 -c 'import debian' 2>/dev/null || missing+=(python3-debian)  # exigido pelo deb822_repository
if [ "${#missing[@]}" -gt 0 ]; then
  echo ">> Instalando: ${missing[*]}"
  sudo apt-get update
  sudo apt-get install -y "${missing[@]}"
fi

if ! ansible_ok; then
  # Ex.: Debian 12 traz ansible-core 2.14. Usa a versão atual via pipx, só para o usuário.
  echo ">> Ansible da distribuição é anterior a $min_core: instalando versão atual via pipx"
  sudo apt-get install -y pipx
  pipx install --include-deps --force ansible
fi

# Sudo sem senha (ex.: CI): não pergunta. `-k` ignora a senha em cache, então só
# passa se a regra for realmente NOPASSWD.
become_args=(--ask-become-pass)
if sudo -k -n true 2>/dev/null; then
  become_args=()
fi

read -r -a extra_playbooks <<< "${EXTRA_PLAYBOOKS:-}"
exec ansible-playbook playbook.yml "${extra_playbooks[@]}" "${become_args[@]}" "$@"
