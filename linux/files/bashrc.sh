# shellcheck shell=bash disable=SC1090,SC1091
# Gerado pelo wsl-setup. Não edite aqui: altere files/bashrc.sh no repositório
# e rode o playbook de novo. Personalizações locais vão no ~/.bashrc.

[ -f "$HOME/.config/wsl-setup/shell-common.sh" ] && . "$HOME/.config/wsl-setup/shell-common.sh"

# Histórico
HISTSIZE=50000
HISTFILESIZE=100000
HISTCONTROL=ignoreboth:erasedups
shopt -s histappend

# Aliases (no zsh, os equivalentes vêm dos plugins do Oh My Zsh)
alias ..='cd ..'
alias ...='cd ../..'
alias gs='git status'
alias gl='git log --oneline --graph --decorate -20'

# Kubernetes
if command -v kubectl >/dev/null 2>&1; then
  source <(kubectl completion bash)
  alias k=kubectl
  complete -o default -F __start_kubectl k
fi
command -v helm >/dev/null 2>&1 && source <(helm completion bash)

# Terraform
if command -v terraform >/dev/null 2>&1; then
  alias tf=terraform
  complete -C "$(command -v terraform)" terraform
  complete -C "$(command -v terraform)" tf
fi

# Devtools (no zsh, vêm dos plugins do Oh My Zsh)
[ -f /usr/share/doc/fzf/examples/key-bindings.bash ] && . /usr/share/doc/fzf/examples/key-bindings.bash
command -v direnv >/dev/null 2>&1 && eval "$(direnv hook bash)"
command -v mise >/dev/null 2>&1 && eval "$(mise activate bash)"
command -v gh >/dev/null 2>&1 && eval "$(gh completion -s bash)"
