# Instala o WSL 2 e a distro Ubuntu, cria o usuario Linux e define a distro como padrao.
#
# Uso: powershell -ExecutionPolicy Bypass -File .\windows\install-wsl.ps1 [-Distro Ubuntu-24.04]
#
# Em uma maquina sem WSL, a primeira execucao instala o WSL (pede permissao de
# administrador) e termina com codigo 3010: reinicie o Windows e rode de novo.
# Arquivo em ASCII de proposito: o PowerShell 5.1 le .ps1 sem BOM como ANSI.

param(
    [string]$Distro = 'Ubuntu-24.04'
)

$ErrorActionPreference = 'Stop'
$env:WSL_UTF8 = '1'   # faz o wsl.exe responder em UTF-8 em vez de UTF-16

function Test-WslInstalled {
    try { wsl.exe --version *> $null; return ($LASTEXITCODE -eq 0) } catch { return $false }
}

# 1. WSL
if (-not (Test-WslInstalled)) {
    Write-Host ">> Instalando o WSL (vai pedir permissao de administrador)..."
    wsl.exe --install --no-distribution
    if ($LASTEXITCODE -ne 0) { throw "Falha ao instalar o WSL (codigo $LASTEXITCODE)." }
    Write-Host ""
    Write-Host "WSL instalado. REINICIE o computador e rode este script de novo." -ForegroundColor Yellow
    exit 3010
}

Write-Host ">> Atualizando o WSL..."
wsl.exe --update
wsl.exe --set-default-version 2 | Out-Null
Write-Host "[ok] WSL 2 pronto"

# 2. Distro
$distros = @(wsl.exe --list --quiet | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$justInstalled = $false
if ($distros -notcontains $Distro) {
    Write-Host ">> Instalando $Distro..."
    wsl.exe --install --distribution $Distro --no-launch
    if ($LASTEXITCODE -ne 0) { throw "Falha ao instalar $Distro (codigo $LASTEXITCODE)." }
    $justInstalled = $true
} else {
    Write-Host "[ok] $Distro ja instalado"
}

# 3. Usuario Linux (a criacao e interativa: so voce pode definir a senha)
if ($justInstalled) {
    Write-Host ""
    Write-Host "Crie o usuario e a senha do Linux a seguir." -ForegroundColor Yellow
    Write-Host "Quando aparecer o prompt do Ubuntu, digite 'exit' para continuar." -ForegroundColor Yellow
    Write-Host ""
    wsl.exe --distribution $Distro
}

$linuxUser = (wsl.exe --distribution $Distro -- whoami | Out-String).Trim()
if ($linuxUser -eq 'root') {
    Write-Warning ("O usuario padrao do $Distro e root. Crie um usuario com: " +
        "wsl -d $Distro -u root -- adduser <nome>; adicione-o ao sudo (usermod -aG sudo <nome>) " +
        "e defina [user] default=<nome> no /etc/wsl.conf.")
}

wsl.exe --set-default $Distro | Out-Null
Write-Host "[ok] $Distro e a distro padrao (usuario Linux: $linuxUser)"
exit 0
