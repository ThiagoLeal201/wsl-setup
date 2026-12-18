# Gerado pelo wsl-setup. Não edite aqui: altere files/bashrc.sh no repositório
# e rode o playbook de novo. Personalizações locais vão no ~/.bashrc.

case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac

export EDITOR=vim

# Histórico
HISTSIZE=50000
HISTFILESIZE=100000
HISTCONTROL=ignoreboth:erasedups
shopt -s histappend

# Aliases gerais
alias ll='ls -alF'
alias la='ls -A'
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
