# Instala a fonte MesloLGS NF (recomendada pelo Powerlevel10k) so para o usuario atual,
# sem precisar de administrador. Ela e usada pelo configure-terminal.ps1 no
# Windows Terminal e no terminal do VS Code, para os icones do prompt do zsh.
#
# Uso: powershell -ExecutionPolicy Bypass -File .\windows\install-fonts.ps1
# Arquivo em ASCII de proposito: o PowerShell 5.1 le .ps1 sem BOM como ANSI.

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$baseUrl = 'https://github.com/romkatv/powerlevel10k-media/raw/master/'
$files = @(
    'MesloLGS NF Regular.ttf',
    'MesloLGS NF Bold.ttf',
    'MesloLGS NF Italic.ttf',
    'MesloLGS NF Bold Italic.ttf'
)

$userFonts = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
$sysFonts  = Join-Path $env:WINDIR 'Fonts'
$regKey    = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'

if (-not (Test-Path $userFonts)) { New-Item -ItemType Directory -Path $userFonts | Out-Null }
if (-not (Test-Path $regKey))    { New-Item -Path $regKey | Out-Null }

$installed = 0
foreach ($file in $files) {
    if (Test-Path (Join-Path $sysFonts $file)) { continue }   # ja instalada para todos
    $dest = Join-Path $userFonts $file
    if (-not (Test-Path $dest)) {
        Invoke-WebRequest -Uri ($baseUrl + [uri]::EscapeDataString($file)) -OutFile $dest -UseBasicParsing
        $installed++
    }
    $name = [IO.Path]::GetFileNameWithoutExtension($file) + ' (TrueType)'
    Set-ItemProperty -Path $regKey -Name $name -Value $dest
}

if ($installed -gt 0) {
    Write-Host "[ok] MesloLGS NF instalada ($installed arquivos). Feche e abra os programas para ver a fonte."
} else {
    Write-Host "[ok] MesloLGS NF ja instalada"
}
exit 0
