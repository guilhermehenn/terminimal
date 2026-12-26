# perfil-comandos.ps1 · Navegação, listagem, logs, histórico e backup (Terminimal)
# Carregado pelo perfil.ps1, na mesma pasta.

# ── Navegação e listagem ────────────────────────────────────────────
function ..  { Set-Location .. }
function ... { Set-Location ..\.. }
function mkcd {
    param([Parameter(Mandatory)][string]$Pasta)
    New-Item -ItemType Directory -Path $Pasta -Force | Out-Null
    Set-Location -LiteralPath $Pasta
}
function which {
    param([Parameter(Mandatory)][string]$Nome)
    Get-Command $Nome -All | Select-Object CommandType, Name, Source
}
function config {
    if (Get-Command code -ErrorAction SilentlyContinue) { code $PastaConfig } else { Invoke-Item $PastaConfig }
}
if (Get-Command eza -ErrorAction SilentlyContinue) {
    function ll { eza -l  --icons --git --group-directories-first @args }
    function la { eza -la --icons --git --group-directories-first @args }
    function lt { eza --tree --level=2 --icons --git-ignore @args }
}
Set-Alias -Name g  -Value git
Set-Alias -Name lg -Value lazygit

# ── Logs ─────────────────────────────────────────────────────────────────
function segue {
    param([Parameter(Mandatory)][string]$Arquivo, [int]$Linhas = 50)
    Get-Content -Path $Arquivo -Tail $Linhas -Wait | ForEach-Object {
        $cor = if ($_ -match 'ERROR|FATAL|EXCEPTION|ERRO') { 'Red' } elseif ($_ -match 'WARN|AVISO') { 'Yellow' } else { 'Gray' }
        Write-Host $_ -ForegroundColor $cor
    }
}

# ── Histórico ────────────────────────────────────────────────────────────
function hist {
    param([Parameter(Mandatory)][string]$Termo)
    Select-String -Path (Get-PSReadLineOption).HistorySavePath -Pattern $Termo -SimpleMatch |
        Select-Object -Last 30 -ExpandProperty Line
}
if (-not [Console]::IsOutputRedirected) {
    # Comando que começa com espaço fica fora do histórico, como no bash. Para o resto vale a regra do
    # próprio PSReadLine, que já não grava em disco linhas com senha ou token
    Set-PSReadLineOption -AddToHistoryHandler {
        param([string]$line)
        if ($line -match '^\s') { return $false }
        return [Microsoft.PowerShell.PSConsoleReadLine]::GetDefaultAddToHistoryOption($line)
    }
}

# ── Backup da configuração ───────────────────────────────────────────
function backup-terminal {
    # A lógica fica em backup.ps1, que a tarefa agendada também usa
    & (Join-Path $PastaConfig 'backup.ps1') @args
}
