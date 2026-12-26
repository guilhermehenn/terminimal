#Requires -Version 5.1
# backup.ps1 · Cria um ZIP com data da configuração do Terminimal.
# Roda no PowerShell 5.1 e no 7, sem depender do perfil (é o que a tarefa agendada usa).
#
# Uso:  backup.ps1 [-Destino <pasta>]
[CmdletBinding(PositionalBinding = $false)]
param([string]$Destino = '')
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$Pasta  = $PSScriptRoot
$Manter = 10
if (-not $Destino) { $Destino = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Backups\Terminal' }
$Log = Join-Path $Destino 'backup.log'

function Write-Log([string]$Texto) {
    try { Add-Content -LiteralPath $Log -Value ('{0}  {1}' -f (Get-Date -Format 'dd/MM/yyyy HH:mm:ss'), $Texto) -Encoding UTF8 } catch { }
}

$zip = ''
try {
    New-Item -ItemType Directory -Path $Destino -Force | Out-Null

    # Uma cópia do settings.json do Terminal entra no ZIP junto com o resto
    $candidatos = @(
        (Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'),
        (Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json'),
        (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\settings.json')
    )
    $wt = $candidatos | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if ($wt) {
        Copy-Item -LiteralPath $wt -Destination (Join-Path $Pasta 'settings.json') -Force
    }
    else {
        Write-Log 'aviso: settings.json do Windows Terminal não encontrado'
    }

    $itens = @(Get-ChildItem -LiteralPath $Pasta)
    $zip = Join-Path $Destino ('terminal-{0}.zip' -f (Get-Date -Format 'yyyy-MM-dd_HHmm'))
    Compress-Archive -LiteralPath ($itens | ForEach-Object { $_.FullName }) -DestinationPath $zip -Force

    # Mantém só os backups mais recentes
    Get-ChildItem -LiteralPath $Destino -Filter 'terminal-*.zip' |
        Sort-Object Name -Descending | Select-Object -Skip $Manter | Remove-Item -Force

    Write-Log "ok: $zip"
    Write-Host '  ' -NoNewline
    Write-Host ([string][char]0x2713) -ForegroundColor Green -NoNewline
    Write-Host " Backup salvo em $zip"
    exit 0
}
catch {
    Write-Log "erro: $($_.Exception.Message)"
    # Um ZIP pela metade não pode passar por backup
    if ($zip -and (Test-Path -LiteralPath $zip)) { Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue }
    Write-Host '  ' -NoNewline
    Write-Host ([string][char]0x2717) -ForegroundColor Red -NoNewline
    Write-Host " O backup não foi feito: $($_.Exception.Message)"
    Write-Host "    Veja o log em $Log" -ForegroundColor DarkGray
    exit 1
}
