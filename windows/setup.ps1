# Configuracao completa do lado Windows, em ordem:
#   1. install-apps.ps1        Windows Terminal, VS Code (+ extensao WSL), Git
#   2. install-wsl.ps1         WSL 2 + Ubuntu + usuario Linux
#   3. configure-terminal.ps1  Linux como terminal padrao (Windows Terminal e VS Code)
#   4. Copia este repositorio para ~/wsl-setup dentro do Linux
#
# Uso (PowerShell, a partir da pasta do repositorio no Windows):
#   powershell -ExecutionPolicy Bypass -File .\windows\setup.ps1 [-Distro Ubuntu-24.04]
#
# Pode rodar de novo quando quiser: cada etapa pula o que ja estiver feito.
# Arquivo em ASCII de proposito: o PowerShell 5.1 le .ps1 sem BOM como ANSI.

param(
    [string]$Distro = 'Ubuntu-24.04',
    # Pasta (relativa a home do Linux) para onde o repositorio e copiado.
    [string]$LinuxRepoDir = 'wsl-setup'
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

Write-Host ""
Write-Host "Lado Windows pronto. Proximo passo, no terminal Ubuntu:" -ForegroundColor Green
Write-Host "  cd ~/$LinuxRepoDir/linux"
Write-Host "  vim config.yml       # nome/e-mail do git e o que instalar"
Write-Host "  bash bootstrap.sh"
