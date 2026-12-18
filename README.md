# wsl-setup

Configuração padrão de uma máquina Windows para desenvolver no Linux (WSL + Ubuntu).

```
wsl-setup/
├── windows/   1º  PowerShell no Windows: programas, WSL, Ubuntu e terminal padrão
└── linux/     2º  Ansible dentro do Ubuntu: pacotes, git, shell, kubernetes, terraform, cloud
```

As duas partes podem ser usadas separadamente:

- **Máquina nova:** `windows/` e depois `linux/`.
- **WSL já existente:** só `linux/`.

Tudo pode ser rodado de novo: cada passo pula o que já está feito.

---

## Caso 1: máquina nova (começa pelo Windows)

1. Baixe o repositório no Windows (`git clone` ou "Download ZIP" no GitHub).
2. No PowerShell, **dentro da pasta do repositório**:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\windows\setup.ps1
   ```

   | Etapa | Script | O que faz |
   |---|---|---|
   | 1 | `install-apps.ps1` | Windows Terminal, VS Code + extensão WSL e Git for Windows (via winget) |
   | 2 | `install-wsl.ps1` | WSL 2 e Ubuntu 24.04; pede para você criar **usuário e senha** do Linux |
   | 3 | `configure-terminal.ps1` | Linux como terminal padrão (Windows Terminal e VS Code) e atalho **VS Code (Ubuntu)** |
   | 4 | `setup.ps1` | Copia o repositório para `~/wsl-setup` dentro do Linux (mantendo o remote do git) |

   > Em um Windows **sem WSL**, a etapa 2 instala o WSL e pede para **reiniciar**.
   > Depois de reiniciar, rode o mesmo comando de novo: ele continua de onde parou.

3. Abra o **Windows Terminal** (já abre no Ubuntu) e siga o caso 2.

Para usar outra distro: `.\windows\setup.ps1 -Distro Ubuntu-26.04`.

## Caso 2: configurar o Linux (WSL já existe)

Dentro do Ubuntu. O repositório tem que estar **no Linux** (ex.: `~/wsl-setup`), não em `/mnt/c`:
lá é mais rápido, e o Ansible ignora o `ansible.cfg` em pastas do Windows.

```bash
git clone <url-do-repo> ~/wsl-setup    # se ainda não estiver lá
cd ~/wsl-setup/linux
vim config.yml          # nome/e-mail do git e o que instalar
bash bootstrap.sh       # pede a senha do sudo
```

| Tag | Conteúdo |
|---|---|
| `base` | `apt upgrade`, pacotes essenciais (build-essential, curl, jq, unzip, vim...), `~/.local/bin` |
| `wsl` | `/etc/wsl.conf`: systemd, usuário padrão, integração com o Windows (`code .`, `explorer.exe .`) |
| `git` | nome, e-mail, branch padrão, `pull.rebase`, e login compartilhado com o Windows (Git Credential Manager) |
| `shell` | `files/bashrc.sh`: PATH, histórico, aliases (`k`, `tf`, `ll`, `gs`...) e autocomplete |
| `kubernetes` | `kubectl` (repo oficial), `helm` e `k9s` (última release), `~/.kube/config` ligado ao do Windows |
| `terraform` | `terraform` (repo da HashiCorp) |
| `cloud` | AWS CLI, Azure CLI e/ou gcloud, conforme ligado no `config.yml` |

```bash
bash bootstrap.sh --tags kubernetes   # só uma parte
bash bootstrap.sh --check --diff      # mostra o que mudaria, sem aplicar
```

### Adicionar uma ferramenta do GitHub

Inclua um item em `kubernetes_tools` no `linux/config.yml` (`TAG` e `ARCH` são substituídos):

```yaml
  - name: kubectx
    repo: ahmetb/kubectx
    url: https://github.com/ahmetb/kubectx/releases/download/TAG/kubectx_TAG_linux_x86_64.tar.gz
    binary_in_archive: kubectx
    version_args: --version
```

## Backups

`configure-terminal.ps1` salva uma cópia de cada `settings.json` (Windows Terminal e VS Code)
como `settings.json.bak-<data>` antes de alterar.
