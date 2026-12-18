# Gerado pelo wsl-setup: comum ao bash e ao zsh. Não edite aqui: altere
# files/shell-common.sh no repositório e rode o playbook de novo.

case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac

export EDITOR=vim

alias ll='ls -alF'
alias la='ls -A'
