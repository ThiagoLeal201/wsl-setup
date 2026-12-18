# wsl-setup

Configuração padrão do usuário Linux no WSL (Ubuntu), via Ansible rodando em `localhost`.

## O que instala

| Grupo (tag) | Conteúdo |
|---|---|
| `base` | `apt upgrade`, pacotes essenciais (build-essential, curl, jq, unzip, vim...), `~/.local/bin` |
| `git` | nome, e-mail, branch padrão, `pull.rebase`, e login compartilhado com o Windows (Git Credential Manager) |
| `shell` | `files/bashrc.sh`: PATH, histórico, aliases (`k`, `tf`, `ll`, `gs`...) e autocomplete |
| `kubernetes` | `kubectl` (repo oficial), `helm` e `k9s` (última release), `~/.kube/config` ligado ao do Windows |
| `terraform` | `terraform` (repo da HashiCorp) |
| `cloud` | AWS CLI, Azure CLI e/ou gcloud, conforme ligado no `config.yml` |

## Uso

Clone **dentro do Linux** (ex.: `~/wsl-setup`), não em `/mnt/c`: lá é mais rápido e o
Ansible ignora o `ansible.cfg` em pastas com permissão de escrita para todos, como `/mnt/c`.

```bash
git clone <url-do-repo> ~/wsl-setup
cd ~/wsl-setup
vim config.yml          # preencha git_user_name / git_user_email e ligue o que quiser
bash bootstrap.sh       # pede a senha do sudo
```

Pode rodar quantas vezes quiser: só aplica o que mudou.

```bash
bash bootstrap.sh --tags kubernetes   # só uma parte
bash bootstrap.sh --check --diff      # mostra o que mudaria, sem aplicar
```

## Adicionar uma ferramenta do GitHub

Inclua um item em `kubernetes_tools` no `config.yml` (`TAG` e `ARCH` são substituídos):

```yaml
  - name: kubectx
    repo: ahmetb/kubectx
    url: https://github.com/ahmetb/kubectx/releases/download/TAG/kubectx_TAG_linux_x86_64.tar.gz
    binary_in_archive: kubectx
    version_args: --version
```
