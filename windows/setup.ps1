# Configuracao completa do lado Windows, em ordem:
#   1. install-apps.ps1        Windows Terminal, VS Code (+ extensao WSL), Git
#   2. install-wsl.ps1         WSL 2 + Ubuntu + usuario Linux
#   3. configure-terminal.ps1  Linux como terminal padrao (Windows Terminal e VS Code)
#   4. Copia este repositorio para ~/wsl-setup dentro do Linux
#   5. Configura o Linux: windows/wsl/bootstrap.sh (linux/ + extras do WSL; pede a senha do sudo)
#
# Uso (PowerShell, a partir da pasta do repositorio no Windows):
#   powershell -ExecutionPolicy Bypass -File .\windows\setup.ps1 [-Distro Ubuntu-24.04]
#
# Pode rodar de novo quando quiser: cada etapa pula o que ja estiver feito.
# Arquivo em ASCII de proposito: o PowerShell 5.1 le .ps1 sem BOM como ANSI.

param(
    [string]$Distro = 'Ubuntu-24.04',
    # Pasta (relativa a home do Linux) para onde o repositorio e copiado.
    [string]$LinuxRepoDir = 'wsl-setup',
    # Nao roda a configuracao do Linux (windows/wsl/bootstrap.sh) no final.
    [switch]$SkipLinux
)

$ErrorActionPreference = 'Stop'
$env:WSL_UTF8 = '1'

function Invoke-Step([string]$Title, [scriptblock]$Body) {
    Write-Host ""
    Write-Host "=== $Title ===" -ForegroundColor Cyan
    & $Body
}

Invoke-Step 'Programas' {
    & (Join-Path $PSScriptRoot 'install-apps.ps1')
}

Invoke-Step 'WSL e Ubuntu' {
    & (Join-Path $PSScriptRoot 'install-wsl.ps1') -Distro $Distro
    if ($LASTEXITCODE -eq 3010) { exit 3010 }   # precisa reiniciar o Windows
}

Invoke-Step 'Terminal padrao' {
    & (Join-Path $PSScriptRoot 'configure-terminal.ps1') -Distro $Distro
}

Invoke-Step 'Repositorio no Linux' {
    $repoRoot  = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..')).TrimEnd('\')
    $linuxUser = (wsl.exe -d $Distro -- whoami | Out-String).Trim()
    $target    = "/home/$linuxUser/$LinuxRepoDir"

    if ($repoRoot -like '\\wsl*') {
        Write-Host "[ok] O repositorio ja esta dentro do Linux ($repoRoot)"
        return
    }
    wsl.exe -d $Distro --exec test -e $target
    if ($LASTEXITCODE -eq 0) {
        Write-Host "[ok] $target ja existe no Linux; nada copiado"
        return
    }

    $src = (wsl.exe -d $Distro --exec wslpath -a $repoRoot | Out-String).Trim()
    if (Test-Path (Join-Path $repoRoot '.git')) {
        # Clona a partir da copia do Windows (sem precisar de login) e aponta o origin para o remoto real.
        wsl.exe -d $Distro --exec git clone --quiet $src $target
        if ($LASTEXITCODE -ne 0) { throw "Falha ao clonar o repositorio para $target." }
        $origin = (git -C $repoRoot remote get-url origin 2>$null | Out-String).Trim()
        if ($origin) { wsl.exe -d $Distro --exec git -C $target remote set-url origin $origin }
    } else {
        wsl.exe -d $Distro --exec cp -r $src $target
        if ($LASTEXITCODE -ne 0) { throw "Falha ao copiar o repositorio para $target." }
    }
    Write-Host "[ok] Repositorio copiado para $target"
}

$linuxCmd = "cd ~/$LinuxRepoDir/windows/wsl && bash bootstrap.sh"

if ($SkipLinux) {
    Write-Host ""
    Write-Host "Lado Windows pronto. Para configurar o Linux, no terminal Ubuntu:" -ForegroundColor Green
    Write-Host "  vim ~/$LinuxRepoDir/linux/config.yml    # nome/e-mail do git e o que instalar"
    Write-Host "  $linuxCmd"
    exit 0
}

Invoke-Step 'Configuracao do Linux' {
    Write-Host "Usa ~/$LinuxRepoDir/linux/config.yml e windows/wsl/config.yml. A senha pedida e a do sudo do Linux."
    wsl.exe -d $Distro -- bash -lc $linuxCmd
    if ($LASTEXITCODE -ne 0) {
        throw "A configuracao do Linux falhou (codigo $LASTEXITCODE). Corrija e rode de novo no Ubuntu: $linuxCmd"
    }
}

Write-Host ""
Write-Host "Tudo pronto. Feche e abra o Windows Terminal e o VS Code." -ForegroundColor Green
