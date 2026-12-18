# Deixa o Linux (WSL) como terminal padrao no Windows.
#   - Windows Terminal: perfil "Ubuntu" como padrao, abrindo no ~ do Linux
#   - Windows Terminal como aplicativo de terminal padrao do Windows
#   - VS Code: terminal integrado padrao = Ubuntu (WSL)
#   - Fonte MesloLGS NF nos dois (se instalada pelo install-fonts.ps1)
#   - Atalho "VS Code (Ubuntu)" no Menu Iniciar, abrindo o VS Code direto no WSL
#
# Uso (PowerShell, sem admin; normalmente chamado pelo setup.ps1):
#   powershell -ExecutionPolicy Bypass -File .\windows\configure-terminal.ps1 [-Distro Ubuntu-24.04]
#
# Pode rodar de novo quando quiser. Faz backup (.bak-<data>) antes de alterar cada settings.json.
# Arquivo mantido em ASCII de proposito: o PowerShell 5.1 le .ps1 sem BOM como ANSI.

param(
    [string]$Distro = 'Ubuntu-24.04',
    [string]$LinuxUser
)

$ErrorActionPreference = 'Stop'
$utf8NoBom = New-Object System.Text.UTF8Encoding $false
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'

if (-not $LinuxUser) {
    $LinuxUser = (wsl.exe -d $Distro -- whoami | Out-String).Trim()
}

function Read-JsonFile([string]$Path) {
    if (-not (Test-Path $Path)) { return New-Object psobject }
    $raw = Get-Content $Path -Raw -Encoding UTF8
    if (-not $raw.Trim()) { return New-Object psobject }
    try { return $raw | ConvertFrom-Json }
    catch { throw "Nao consegui ler $Path como JSON (tem comentarios?). Ajuste manualmente. $_" }
}

# So escreve (e so faz backup) se o conteudo mudou.
function Write-JsonFile([string]$Path, $Object) {
    $json = $Object | ConvertTo-Json -Depth 32
    if (Test-Path $Path) {
        $current = ((Get-Content $Path -Raw -Encoding UTF8) | ConvertFrom-Json) | ConvertTo-Json -Depth 32
        if ($current -eq $json) { return $false }
        Copy-Item $Path "$Path.bak-$stamp"
    }
    [IO.File]::WriteAllText($Path, $json, $utf8NoBom)
    return $true
}

function Add-JsonProp($Object, [string]$Name, $Value) {
    $Object | Add-Member -NotePropertyName $Name -NotePropertyValue $Value -Force
}

# Fonte com icones para o prompt do zsh (Powerlevel10k), se o install-fonts.ps1 ja instalou.
$fontFace = 'MesloLGS NF'
$hasFont = (Test-Path (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts\MesloLGS NF Regular.ttf')) -or
           (Test-Path (Join-Path $env:WINDIR 'Fonts\MesloLGS NF Regular.ttf'))

# --- Windows Terminal --------------------------------------------------------
$wtPath = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'
if (Test-Path $wtPath) {
    $wt = Read-JsonFile $wtPath
    $guid = '{8f1b2c4e-6a2d-4c7e-9b1a-3d5e7f9a1c2b}'

    $ubuntu = [pscustomobject]@{
        guid        = $guid
        name        = 'Ubuntu'
        commandline = "wsl.exe -d $Distro --cd ~"
        icon        = 'ms-appx:///ProfileIcons/{9acb9455-ca41-5af7-950f-6bca1bc9722f}.png'
        hidden      = $false
    }
    if ($hasFont) { $ubuntu | Add-Member -NotePropertyName 'font' -NotePropertyValue ([pscustomobject]@{ face = $fontFace }) }

    if (-not $wt.profiles) { Add-JsonProp $wt 'profiles' ([pscustomobject]@{ defaults = @{}; list = @() }) }
    $others = @($wt.profiles.list | Where-Object { $_ -and $_.guid -ne $guid })
    # Esconde os perfis WSL criados automaticamente (Ubuntu duplicado, docker-desktop).
    foreach ($p in $others) {
        if ($p.source -in @('Microsoft.WSL', 'Windows.Terminal.Wsl')) { Add-JsonProp $p 'hidden' $true }
    }
    Add-JsonProp $wt.profiles 'list' (@($ubuntu) + $others)
    Add-JsonProp $wt 'defaultProfile' $guid

    # Impede o gerador antigo de WSL de recriar perfis.
    $sources = @(@($wt.disabledProfileSources) + 'Windows.Terminal.Wsl' | Where-Object { $_ } | Select-Object -Unique)
    Add-JsonProp $wt 'disabledProfileSources' $sources

    $changed = Write-JsonFile $wtPath $wt
    Write-Host ("[ok] Windows Terminal: perfil padrao 'Ubuntu' ($Distro, inicia em ~" +
        $(if ($hasFont) { ", fonte $fontFace" }) + ")" + $(if (-not $changed) { ' - sem mudancas' }))
} else {
    Write-Host "[--] Windows Terminal nao encontrado; pulando."
}

# Windows Terminal como terminal padrao do Windows (em vez de "deixar o Windows decidir").
$consoleKey = 'HKCU:\Console\%%Startup'
if (-not (Test-Path $consoleKey)) { New-Item -Path $consoleKey | Out-Null }
Set-ItemProperty -Path $consoleKey -Name 'DelegationConsole'  -Value '{2EACA947-7F5F-4CFA-BA87-8F7FBEEFBE69}'
Set-ItemProperty -Path $consoleKey -Name 'DelegationTerminal' -Value '{E12CFF52-A866-4C77-9A90-F570A7AA2C6B}'
Write-Host "[ok] Windows Terminal definido como aplicativo de terminal padrao"

# --- VS Code -----------------------------------------------------------------
$vsDir  = Join-Path $env:APPDATA 'Code\User'
$vsPath = Join-Path $vsDir 'settings.json'
if (Test-Path $vsDir) {
    $vs = Read-JsonFile $vsPath

    $profiles = $vs.'terminal.integrated.profiles.windows'
    if (-not $profiles) { $profiles = New-Object psobject }
    Add-JsonProp $profiles 'Ubuntu (WSL)' ([pscustomobject]@{
        path = 'C:\Windows\System32\wsl.exe'
        args = @('-d', $Distro)
        icon = 'terminal-ubuntu'
    })
    Add-JsonProp $vs 'terminal.integrated.profiles.windows' $profiles
    Add-JsonProp $vs 'terminal.integrated.defaultProfile.windows' 'Ubuntu (WSL)'
    # No Linux, o VS Code usa o shell padrao do usuario (zsh, se o playbook trocou).
    $vs.PSObject.Properties.Remove('terminal.integrated.defaultProfile.linux')
    if ($hasFont) { Add-JsonProp $vs 'terminal.integrated.fontFamily' $fontFace }

    $changed = Write-JsonFile $vsPath $vs
    Write-Host ("[ok] VS Code: terminal integrado padrao = Ubuntu (WSL)" + $(if (-not $changed) { ' - sem mudancas' }))
} else {
    Write-Host "[--] VS Code nao encontrado; pulando."
}

# Atalho no Menu Iniciar que abre o VS Code direto no Linux.
$codeExe = @(
    (Join-Path $env:LOCALAPPDATA 'Programs\Microsoft VS Code\Code.exe'),
    (Join-Path $env:ProgramFiles 'Microsoft VS Code\Code.exe')
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if ($codeExe) {
    $shell = New-Object -ComObject WScript.Shell
    $lnkPath = Join-Path ([Environment]::GetFolderPath('Programs')) 'VS Code (Ubuntu).lnk'
    $lnk = $shell.CreateShortcut($lnkPath)
    $lnk.TargetPath   = $codeExe
    $lnk.Arguments    = "--folder-uri vscode-remote://wsl+$Distro/home/$LinuxUser"
    $lnk.IconLocation = "$codeExe,0"
    $lnk.Description  = "VS Code conectado ao $Distro"
    $lnk.Save()
    Write-Host "[ok] Atalho 'VS Code (Ubuntu)' criado no Menu Iniciar"
}

Write-Host ""
Write-Host "Feche e abra o Windows Terminal e o VS Code para aplicar."
