# wsl-setup

[![CI](https://github.com/ThiagoLeal201/wsl-setup/actions/workflows/ci.yml/badge.svg)](https://github.com/ThiagoLeal201/wsl-setup/actions/workflows/ci.yml)
![Ansible](https://img.shields.io/badge/ansible-ansible--lint%20production-EE0000?logo=ansible)
![Ubuntu 24.04 | Debian 12](https://img.shields.io/badge/testado-Ubuntu%2024.04%20%7C%20Debian%2012-E95420?logo=ubuntu)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Configuração padrão de máquina de desenvolvimento DevOps/DevSecOps (Ansible + PowerShell),
em dois cenários:

```
wsl-setup/
├── windows/                 Caso 1: Windows + WSL
│   ├── setup.ps1            roda tudo em ordem (etapas abaixo)
│   ├── install-apps.ps1     Windows Terminal, VS Code + extensão WSL, Git (winget)
│   ├── install-fonts.ps1    fonte MesloLGS NF (ícones do prompt zsh)
│   ├── install-wsl.ps1      WSL 2 + Ubuntu + usuário Linux
│   ├── configure-terminal.ps1  Linux como terminal padrão + atalho "VS Code (Ubuntu)"
│   └── wsl/                 extras do Linux que só fazem sentido no WSL
│       ├── bootstrap.sh     aplica linux/ + estes extras
│       ├── config.yml
│       └── tasks/           wsl.conf, login do git do Windows, kubeconfig do Windows
└── linux/                   Caso 2: Linux puro (Ubuntu/Debian); também é a base do WSL
    ├── bootstrap.sh
    ├── config.yml           valores padrão (versionado)
    ├── config.local.yml.example   modelo para seus valores pessoais
    ├── templates/zshrc.j2
    └── tasks/               base, git, shell, zsh, devtools, docker, kubernetes,
                             terraform, security, cloud
tests/container-test.sh      aplica linux/ num container limpo e testa (usado no CI)
.github/workflows/ci.yml     lint + PowerShell + playbook em Ubuntu e Debian
```

Tudo pode ser rodado de novo: cada passo pula o que já está feito.

**Valores pessoais** (nome/e-mail do git, CLIs de cloud...) ficam em `config.local.yml`,
que o git ignora e que sobrescreve o `config.yml`. Assim o repositório fica genérico
e cada máquina guarda só os próprios dados.

---

## Caso 1: Windows + WSL

1. Baixe o repositório no Windows (`git clone` ou "Download ZIP" no GitHub).
2. (Opcional) Ajuste o que instalar em `linux/config.yml` / `windows/wsl/config.yml`.
   O nome/e-mail do git é lido do git do Windows; o usuário do Windows é detectado sozinho.
3. No PowerShell, **dentro da pasta do repositório**:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\windows\setup.ps1
   ```

   | Etapa | O que faz |
   |---|---|
   | 1. `install-apps.ps1` | Windows Terminal, VS Code + extensão WSL e Git for Windows (via winget) |
   | `install-fonts.ps1` | Fonte **MesloLGS NF** (ícones do prompt Powerlevel10k), só para o seu usuário |
   | 2. `install-wsl.ps1` | WSL 2 e Ubuntu 24.04; pede para você criar **usuário e senha** do Linux |
   | 3. `configure-terminal.ps1` | Linux como terminal padrão (Windows Terminal e VS Code, com a fonte MesloLGS NF) e atalho **VS Code (Ubuntu)** |
   | 4. Cópia do repositório | Copia o repositório para `~/wsl-setup` no Linux (mantendo o remote do git) |
   | 5. Config local | Cria `linux/config.local.yml` com nome/e-mail do git do Windows (se não existir) |
   | 6. `wsl/bootstrap.sh` | Configura o Linux: `linux/` + extras do WSL; pede a **senha do sudo** |

   > Em um Windows **sem WSL**, a etapa 2 instala o WSL e pede para **reiniciar**.
   > Depois de reiniciar, rode o mesmo comando de novo: ele continua de onde parou.

   Opções: `-Distro Ubuntu-26.04` (outra distro), `-SkipLinux` (para antes da etapa 6),
   `-LinuxRepoDir <pasta>` (destino no Linux, padrão `wsl-setup`).

Para reaplicar só a parte do Linux depois, no terminal Ubuntu (na pasta do repositório):

```bash
cd windows/wsl && bash bootstrap.sh
```

### Extras do WSL (`windows/wsl/`)

| Tag | Conteúdo |
|---|---|
| `wsl` | `/etc/wsl.conf`: systemd, usuário padrão, integração com o Windows (`code .`, `explorer.exe .`) |
| `git` | git do Linux usa o login do Windows (Git Credential Manager do Git for Windows) |
| `kubernetes` | `~/.kube/config` ligado ao `C:\Users\<usuario>\.kube\config` (mesmos clusters nos dois lados) |

## Caso 2: Linux puro (Ubuntu/Debian)

```bash
git clone <url-do-repo> ~/wsl-setup
cd ~/wsl-setup/linux
cp config.local.yml.example config.local.yml
vim config.local.yml    # seu nome/e-mail do git (e o que mais quiser mudar)
bash bootstrap.sh       # pede a senha do sudo
```

Outras distros (Fedora, Arch...) não são suportadas: o playbook usa `apt` e repositórios `.deb`.

## O que o `linux/` configura (os dois casos)

| Tag | Conteúdo |
|---|---|
| `base` | `apt upgrade`, pacotes essenciais (build-essential, curl, jq, unzip, vim...), `~/.local/bin` |
| `git` | nome, e-mail, branch padrão, `pull.rebase`, `fetch.prune`; opcional: **commits assinados com chave SSH** (`git_ssh_signing`) |
| `shell` | `files/shell-common.sh` (PATH, editor, aliases `ll`/`lt` com eza, `lg`, `lzd`) e `files/bashrc.sh` (histórico, aliases `k`, `tf`, `gs`..., autocomplete, fzf, direnv, mise) |
| `zsh` | zsh como shell padrão + **Oh My Zsh** + tema **Powerlevel10k** + plugins `zsh-autosuggestions`, `zsh-syntax-highlighting`, `git`, `kubectl`, `helm`, `terraform`, `docker`, `fzf`, `direnv`, `mise`, `gh`, `kubectx`; fonte MesloLGS NF |
| `devtools` | `fzf`, `ripgrep`, `fd`, `bat`, `tmux`, `direnv`, `pre-commit` (apt); `yq`, `eza`, `lazygit`, `lazydocker`, `gh`, `mise` (última release) |
| `docker` | Docker Engine oficial (`docker-ce`, `buildx`, `compose`) com systemd; seu usuário no grupo `docker`. No WSL substitui o Docker Desktop |
| `kubernetes` | `kubectl` (repo oficial); `helm`, `k9s`, `kubectx`/`kubens`, `stern`, `kind`, `kustomize` (última release) |
| `terraform` | `terraform` (repo da HashiCorp); `tflint`, `terraform-docs` |
| `security` | `trivy` (vulnerabilidades em imagens/IaC/k8s), `gitleaks` (segredos), `hadolint` (Dockerfile), `sops` + `age` (segredos criptografados), `syft` (SBOM), `cosign` (assinatura de imagens) |
| `cloud` | AWS CLI, Azure CLI + `kubelogin`, gcloud e/ou `doctl`, conforme ligado no `config.yml` |

Cada grupo liga/desliga no `config.yml` (`install_devtools`, `install_security`, `install_docker`...).

```bash
bash bootstrap.sh --tags kubernetes   # só uma parte
bash bootstrap.sh --check --diff      # mostra o que mudaria, sem aplicar
```

### Zsh e Powerlevel10k

- O prompt começa com o estilo `p10k_style` do `config.yml` (`lean`, `classic`, `rainbow` ou `pure`).
  Para escolher outro visual: `p10k configure`. O playbook não sobrescreve o `~/.p10k.zsh` depois disso.
- O `~/.zshrc` é gerado pelo playbook (com backup do anterior). Personalizações vão no `~/.zshrc.local`.
- Plugins em `zsh_plugins`; `zsh_update_plugins: true` atualiza Oh My Zsh, tema e plugins a cada execução.
- Em Linux com interface gráfica, escolha a fonte **MesloLGS NF** no seu terminal (o playbook a instala).

### Commits assinados (selo "Verified")

Com `git_ssh_signing: true` no `config.local.yml`, o playbook cria `~/.ssh/id_ed25519` (se não
existir) e configura o git para assinar commits e tags com ela. Depois cadastre a chave no GitHub:

```bash
gh ssh-key add ~/.ssh/id_ed25519.pub --type signing
```

### Adicionar uma ferramenta do GitHub

Inclua um item em uma das listas `*_tools` do `linux/config.yml`. A versão mais recente é
descoberta sozinha, e a ferramenta só é baixada de novo quando sai uma versão nova:

```yaml
  - name: dive
    repo: wagoodman/dive
    # TAG = v0.13.1, VERSION = 0.13.1, ARCH = amd64/arm64 (ou o nome do projeto, via arch_map)
    url: https://github.com/wagoodman/dive/releases/download/TAG/dive_VERSION_linux_ARCH.tar.gz
    binary_in_archive: dive
    version_args: --version
```

Para um binário solto (sem `.tar.gz`/`.zip`) use `archive: false`; veja os exemplos no `config.yml`.

## Qualidade e CI

A cada push, e toda segunda-feira (para pegar quebras de releases novas), o
[GitHub Actions](.github/workflows/ci.yml) roda:

| Job | O que verifica |
|---|---|
| Lint | `pre-commit` (gitleaks, shellcheck, YAML, finais de linha) e `ansible-lint` no perfil `production` |
| PowerShell | scripts em ASCII, parse no Windows PowerShell 5.1 e `PSScriptAnalyzer` |
| Playbook | aplica `linux/` em containers **Ubuntu 24.04** e **Debian 12**, roda **duas vezes** (a segunda tem que dar `changed=0`) e testa se cada ferramenta responde |

Localmente:

```bash
pre-commit install                     # checagens a cada commit
docker run --rm -v "$PWD:/repo:ro" ubuntu:24.04 bash /repo/tests/container-test.sh
```

## Backups

`configure-terminal.ps1` salva uma cópia de cada `settings.json` (Windows Terminal e VS Code)
como `settings.json.bak-<data>` antes de alterar.

## Licença

[MIT](LICENSE)
