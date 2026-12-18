# Instala os programas do lado Windows via winget (pula o que ja estiver instalado):
#   - Windows Terminal
#   - VS Code (+ extensao WSL)
#   - Git for Windows (o Git Credential Manager dele e usado pelo git do Linux)
#
# Uso: powershell -ExecutionPolicy Bypass -File .\windows\install-apps.ps1
# Arquivo em ASCII de proposito: o PowerShell 5.1 le .ps1 sem BOM como ANSI.

$ErrorActionPreference = 'Stop'

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw "winget nao encontrado. Instale o 'App Installer' pela Microsoft Store e rode de novo."
}

$apps = @(
    @{ Id = 'Microsoft.WindowsTerminal';  Name = 'Windows Terminal' },
    @{ Id = 'Microsoft.VisualStudioCode'; Name = 'VS Code'; Scope = 'user' },
    @{ Id = 'Git.Git';                    Name = 'Git for Windows' }
)

foreach ($app in $apps) {
    winget list --id $app.Id --exact --accept-source-agreements *> $null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "[ok] $($app.Name) ja instalado"
        continue
    }
    Write-Host ">> Instalando $($app.Name)..."
    $wingetArgs = @('install', '--id', $app.Id, '--exact', '--silent',
                    '--accept-package-agreements', '--accept-source-agreements')
    if ($app.Scope) { $wingetArgs += @('--scope', $app.Scope) }
    winget @wingetArgs
    if ($LASTEXITCODE -ne 0) { throw "Falha ao instalar $($app.Name) (winget saiu com $LASTEXITCODE)" }
    Write-Host "[ok] $($app.Name) instalado"
}

# Extensoes do VS Code. O 'code' pode ainda nao estar no PATH desta sessao.
$codeCmd = @(
    (Join-Path $env:LOCALAPPDATA 'Programs\Microsoft VS Code\bin\code.cmd'),
    (Join-Path $env:ProgramFiles 'Microsoft VS Code\bin\code.cmd')
) | Where-Object { Test-Path $_ } | Select-Object -First 1

$extensions = @('ms-vscode-remote.remote-wsl')

if ($codeCmd) {
    $installed = & $codeCmd --list-extensions 2>$null
    foreach ($ext in $extensions) {
        if ($installed -contains $ext) {
            Write-Host "[ok] Extensao $ext ja instalada"
        } else {
            & $codeCmd --install-extension $ext 2>$null | Out-Null
            Write-Host "[ok] Extensao $ext instalada"
        }
    }
} else {
    Write-Warning "VS Code nao encontrado; extensoes nao instaladas."
}

exit 0
