#!/usr/bin/env bash
# Testa linux/ num container Ubuntu/Debian limpo, como root do container:
#   1. cria um usuário "ci" com sudo sem senha
#   2. roda o bootstrap.sh duas vezes, com tudo ligado (inclusive as CLIs de cloud)
#   3. exige idempotência (segunda execução com changed=0)
#   4. confere se cada ferramenta responde
#
# Local: docker run --rm -v "$PWD:/repo:ro" ubuntu:24.04 bash /repo/tests/container-test.sh
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
export DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8 LC_ALL=C.UTF-8

echo "::group::Preparação"
# Imagens Docker do Ubuntu são "minimizadas" e não instalam /usr/share/doc, onde o
# fzf guarda os atalhos do shell. Uma instalação normal tem essa pasta.
rm -f /etc/dpkg/dpkg.cfg.d/excludes
apt-get update -qq
apt-get install -y -qq sudo ca-certificates >/dev/null
id ci >/dev/null 2>&1 || useradd -m -s /bin/bash ci
echo 'ci ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/ci
rm -rf /home/ci/wsl-setup
cp -r "$repo" /home/ci/wsl-setup
cat > /home/ci/wsl-setup/linux/config.local.yml <<'EOF'
git_user_name: "CI"
git_user_email: "ci@example.com"
git_ssh_signing: true
install_aws_cli: true
install_azure_cli: true
install_gcloud_cli: true
install_doctl: true
docker_manage_service: false   # container sem systemd
EOF
chown -R ci:ci /home/ci/wsl-setup
echo "::endgroup::"

run_bootstrap() {
  sudo -u ci -H env LANG=C.UTF-8 LC_ALL=C.UTF-8 bash /home/ci/wsl-setup/linux/bootstrap.sh
}

echo "::group::Primeira execução"
run_bootstrap 2>&1 | tee /tmp/run1.log
echo "::endgroup::"

echo "::group::Segunda execução (idempotência)"
run_bootstrap 2>&1 | tee /tmp/run2.log
echo "::endgroup::"

recap=$(grep -A1 'PLAY RECAP' /tmp/run2.log | grep 'localhost')
echo "Segunda execução: $recap"
if ! grep -qE 'changed=0[[:space:]]' <<< "$recap"; then
  echo "ERRO: a segunda execução mudou algo (não idempotente):"
  grep -B1 -E '^changed:' /tmp/run2.log | grep -E '^TASK|^changed' || true
  exit 1
fi
if grep -qE '^\[WARNING\]' /tmp/run2.log; then
  echo "ERRO: avisos do Ansible:"; grep -A2 '^\[WARNING\]' /tmp/run2.log
  exit 1
fi

echo "::group::Ferramentas"
sudo -u ci -H bash -s <<'EOF'
export PATH="$HOME/.local/bin:$PATH"
fail=0
check() { if out=$("$@" 2>&1 | head -1) && [ -n "$out" ]; then printf '  ok    %-16s %s\n' "$1" "$out"; else printf '  FALHA %-16s %s\n' "$1" "$out"; fail=1; fi; }
check zsh --version
check git --version
check docker --version
check kubectl version --client
check helm version --short
check k9s version --short
check kubectx --version
check kubens --version
check stern --version
check kind version
check kustomize version
check terraform version
check tflint --version
check terraform-docs --version
check trivy --version
check gitleaks version
check hadolint --version
check sops --version --disable-version-check
check age --version
check age-keygen --version
check syft version
check cosign version
check yq --version
check eza --version
check lazygit --version
check lazydocker --version
check gh --version
check mise --version
check fzf --version
check rg --version
check fd --version
check bat --version
check tmux -V
check direnv version
check pre-commit --version
check aws --version
check az version
check kubelogin --version
check gcloud --version
check doctl version
[ "$(getent passwd "$USER" | cut -d: -f7)" = /usr/bin/zsh ] && echo "  ok    shell padrão zsh" || { echo "  FALHA shell padrão"; fail=1; }
[ "$(git config --global gpg.format)" = ssh ] && echo "  ok    assinatura SSH do git" || { echo "  FALHA assinatura SSH"; fail=1; }
# Num pseudo-terminal, como um terminal de verdade (o zle do zsh exige TTY).
if zsh_out=$(script -qec "zsh -i -c 'exit 0'" /dev/null 2>&1) && ! grep -qiE "no such file|not found|error|can't|unknown" <<< "$zsh_out"; then
  echo "  ok    zsh inicia sem erros"
else
  echo "  FALHA zsh:"; echo "$zsh_out"; fail=1
fi
exit $fail
EOF
echo "::endgroup::"
echo "OK: playbook aplicado, idempotente e ferramentas funcionando."
