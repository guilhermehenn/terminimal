# perfil.ps1 · Perfil do PowerShell 7 no esquema Grafite (Terminimal)
# Carregado pelo $PROFILE. Ajustes só desta máquina vão em local.ps1, na mesma pasta.

if ($PSVersionTable.PSVersion.Major -lt 7) { return }
$relogio = [Diagnostics.Stopwatch]::StartNew()

$PastaConfig  = $PSScriptRoot
$NomeExibicao = (Get-Culture).TextInfo.ToTitleCase((($env:USERNAME -split '[._\- ]')[0]).ToLower())

# ── Codificação ──────────────────────────────────────────────────────
$utf8 = [System.Text.UTF8Encoding]::new($false)
[Console]::InputEncoding  = $utf8
[Console]::OutputEncoding = $utf8
$OutputEncoding = $utf8

# ── Ambiente ────────────────────────────────────────────────────────
$env:BAT_THEME = 'ansi'
$env:FZF_DEFAULT_OPTS = @(
    '--layout=reverse --height=45% --border=rounded --info=inline'
    "--prompt='› ' --pointer='›' --marker='✓'"
    '--color=bg:#1C1C1E,bg+:#2C2C2E,fg:#E5E5EA,fg+:#FFFFFF,hl:#FFD60A,hl+:#FFD60A'
    '--color=info:#8E8E93,header:#8E8E93,border:#3A3A3C,prompt:#64D2FF,pointer:#64D2FF,marker:#30D158,spinner:#64D2FF'
) -join ' '

# ── Prompt (Oh My Posh) ────────────────────────────────────────────
if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
    oh-my-posh init pwsh --config (Join-Path $PastaConfig 'grafite.omp.json') | Invoke-Expression
}

# ── PSReadLine (só num console de verdade: com a saída redirecionada ele recusa as sugestões) ──
if (-not [Console]::IsOutputRedirected) {
    $psrl = @{
        EditMode                      = 'Windows'
        PredictionSource              = 'HistoryAndPlugin'
        PredictionViewStyle           = 'ListView'
        HistoryNoDuplicates           = $true
        HistorySearchCursorMovesToEnd = $true
        MaximumHistoryCount           = 10000
        BellStyle                     = 'None'
        Colors = @{
            Command                = '#64D2FF'
            Parameter              = '#8E8E93'
            String                 = '#30D158'
            Number                 = '#FFD60A'
            Variable               = '#DA8FFF'
            Keyword                = '#BF5AF2'
            Type                   = '#409CFF'
            Operator               = '#E5E5EA'
            Comment                = '#8E8E93'
            Error                  = '#FF453A'
            InlinePrediction       = '#636366'
            ListPrediction         = '#64D2FF'
            ListPredictionSelected = "$([char]27)[48;2;63;99;139m"
            Selection              = "$([char]27)[48;2;63;99;139m"
        }
    }
    Set-PSReadLineOption @psrl
    Set-PSReadLineKeyHandler -Key UpArrow   -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
    Set-PSReadLineKeyHandler -Key Tab       -Function MenuComplete
    Set-PSReadLineOption -AddToHistoryHandler {
        param([string]$line)
        if ($line -match '^\s') { return $false }   # começa com espaço: fora do histórico
        return [Microsoft.PowerShell.PSConsoleReadLine]::GetDefaultAddToHistoryOption($line)
    }
}

# ── Módulos pesados: carregam depois que o prompt aparece ───────────────────
$null = Register-EngineEvent -SourceIdentifier PowerShell.OnIdle -MaxTriggerCount 1 -Action {
    Import-Module Terminal-Icons      -Global -ErrorAction SilentlyContinue
    Import-Module CompletionPredictor -Global -ErrorAction SilentlyContinue
    if (Import-Module PSFzf -Global -PassThru -ErrorAction SilentlyContinue) {
        Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
    }
}

# ── Mensagens no padrão dos scripts (✓ › ! ✗) ─────────────────────────────
function Write-UiLinha {
    param(
        [Parameter(Mandatory)][ValidateSet('ok', 'info', 'aviso', 'erro')][string]$Tipo,
        [Parameter(Mandatory)][string]$Texto
    )
    $estilo = @{
        ok    = @('✓', 'Green')
        info  = @('›', 'Cyan')
        aviso = @('!', 'Yellow')
        erro  = @('✗', 'Red')
    }[$Tipo]
    Write-Host "  $($estilo[0]) " -ForegroundColor $estilo[1] -NoNewline
    Write-Host $Texto
}

# ── Navegação e listagem ────────────────────────────────────────────
function ..  { Set-Location .. }
function ... { Set-Location ..\.. }
function mkcd {
    param([Parameter(Mandatory)][string]$Pasta)
    New-Item -ItemType Directory -Path $Pasta -Force | Out-Null
    Set-Location $Pasta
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

# ── Rede ─────────────────────────────────────────────────────────────────
function testa {
    param(
        [Parameter(Mandatory)][string]$Servidor,
        [Parameter(Mandatory)][int]$Porta
    )
    $r = Test-NetConnection -ComputerName $Servidor -Port $Porta -WarningAction SilentlyContinue
    if ($r.TcpTestSucceeded) {
        Write-UiLinha ok "${Servidor}:$Porta respondeu ($($r.RemoteAddress))"
    } else {
        Write-UiLinha erro "${Servidor}:$Porta não respondeu. Confira a VPN, o firewall ou se o serviço está no ar."
    }
}
function portas {
    param([int]$Porta)
    $escuta = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue
    if ($Porta) { $escuta = $escuta | Where-Object LocalPort -EQ $Porta }
    $escuta | Sort-Object LocalPort -Unique | ForEach-Object {
        [pscustomobject]@{
            Porta    = $_.LocalPort
            Processo = (Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue).ProcessName
            PID      = $_.OwningProcess
        }
    } | Format-Table -AutoSize
}
function ip {
    param([switch]$Publico)
    Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' } |
        Select-Object @{ n = 'Interface'; e = { $_.InterfaceAlias } }, @{ n = 'IP'; e = { $_.IPAddress } } |
        Format-Table -AutoSize
    if ($Publico) {
        Write-UiLinha info "IP público: $(Invoke-RestMethod -Uri 'https://api.ipify.org' -TimeoutSec 5)"
    }
}
function dns {
    param([Parameter(Mandatory)][string]$Nome)
    Resolve-DnsName -Name $Nome | Select-Object Name, Type, IPAddress, NameHost | Format-Table -AutoSize
}

# ── Dados ────────────────────────────────────────────────────────────────
function jsonclip {
    try {
        Get-Clipboard -Raw | ConvertFrom-Json -ErrorAction Stop | ConvertTo-Json -Depth 100 | Set-Clipboard
        Write-UiLinha ok 'JSON formatado e copiado de volta.'
    } catch {
        Write-UiLinha erro 'A área de transferência não tem um JSON válido. Copie o JSON inteiro e rode de novo.'
    }
}
function b64 {
    param([Parameter(Mandatory, ValueFromPipeline)][string]$Texto)
    process { [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($Texto)) }
}
function deb64 {
    param([Parameter(Mandatory, ValueFromPipeline)][string]$Texto)
    process { [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Texto)) }
}
function epoch {
    param([Parameter(Mandatory)][long]$Valor)
    $data = if ($Valor -gt 99999999999) { [DateTimeOffset]::FromUnixTimeMilliseconds($Valor) } else { [DateTimeOffset]::FromUnixTimeSeconds($Valor) }
    $data.ToLocalTime().ToString('dd/MM/yyyy HH:mm:ss')
}
function uuid {
    $novo = [guid]::NewGuid().ToString()
    $novo | Set-Clipboard
    $novo
}

# ── Logs e histórico ───────────────────────────────────────────────
function segue {
    param([Parameter(Mandatory)][string]$Arquivo, [int]$Linhas = 50)
    Get-Content -Path $Arquivo -Tail $Linhas -Wait | ForEach-Object {
        $cor = if ($_ -match 'ERROR|FATAL|EXCEPTION|ERRO') { 'Red' } elseif ($_ -match 'WARN|AVISO') { 'Yellow' } else { 'Gray' }
        Write-Host $_ -ForegroundColor $cor
    }
}
function hist {
    param([Parameter(Mandatory)][string]$Termo)
    Select-String -Path (Get-PSReadLineOption).HistorySavePath -Pattern $Termo -SimpleMatch |
        Select-Object -Last 30 -ExpandProperty Line
}

# ── Backup da configuração ───────────────────────────────────────────
function backup-terminal {
    # A lógica fica em backup.ps1, que a tarefa agendada também usa
    & (Join-Path $PastaConfig 'backup.ps1') @args
}

# ── Ajustes só desta máquina (podem trocar $NomeExibicao, por exemplo) ──────────
$local = Join-Path $PastaConfig 'local.ps1'
if (Test-Path $local) { . $local }

# ── Cartão de boas-vindas ───────────────────────────────────────────
function Show-BoasVindas {
    $reg = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $windows = $reg.ProductName
    # O registro ainda diz "Windows 10" no Windows 11; o número do build resolve
    if ([int]$reg.CurrentBuild -ge 22000) { $windows = $windows -replace 'Windows 10', 'Windows 11' }
    $ligado = [TimeSpan]::FromMilliseconds([Environment]::TickCount64)
    $tempo  = if ($ligado.TotalHours -ge 24) { '{0} d {1} h' -f $ligado.Days, $ligado.Hours } else { '{0} h {1} min' -f $ligado.Hours, $ligado.Minutes }
    $agora  = Get-Date
    $ptBR   = [cultureinfo]'pt-BR'
    $linha1 = '{0} · {1} {2} · PowerShell {3}' -f $NomeExibicao, $windows, $reg.DisplayVersion, $PSVersionTable.PSVersion
    $dia    = $agora.ToString('ddd', $ptBR).TrimEnd('.')   # "seg", sem o ponto
    $linha2 = '{0} {1} · {2} · ligado há {3}' -f $dia, $agora.ToString('dd/MM/yyyy'), $agora.ToString('HH:mm'), $tempo

    $w = [Math]::Max($linha1.Length, $linha2.Length) + 3
    if (($w + 6) -gt $Host.UI.RawUI.WindowSize.Width) { return }   # janela estreita: sem cartão
    $traco = '─' * ($w + 2)

    Write-Host ''
    Write-Host "  ╭$traco╮" -ForegroundColor DarkGray
    Write-Host '  │ ' -ForegroundColor DarkGray -NoNewline
    Write-Host '●  ' -ForegroundColor Yellow -NoNewline
    Write-Host $linha1.PadRight($w - 3) -ForegroundColor White -NoNewline
    Write-Host ' │' -ForegroundColor DarkGray
    Write-Host '  │    ' -ForegroundColor DarkGray -NoNewline
    Write-Host $linha2.PadRight($w - 3) -ForegroundColor DarkGray -NoNewline
    Write-Host ' │' -ForegroundColor DarkGray
    Write-Host "  ╰$traco╯" -ForegroundColor DarkGray
}
if ($env:WT_SESSION -and -not $env:TERMINIMAL_SEM_CARTAO -and $env:TERM_PROGRAM -ne 'vscode') {
    Show-BoasVindas
}

# ── zoxide por último (ele envolve o prompt do Oh My Posh) ─────────────────
if (Get-Command zoxide -ErrorAction SilentlyContinue) {
    Invoke-Expression (& { (zoxide init powershell | Out-String) })
}

# ── Tempo de carregamento ────────────────────────────────────────────
$relogio.Stop()
if ($relogio.ElapsedMilliseconds -gt 800 -and -not $env:TERMINIMAL_SEM_CARTAO) {
    Write-UiLinha aviso ('O perfil levou {0} ms para carregar. Rode instalar.bat -Modo diagnostico para ver o que pesa.' -f $relogio.ElapsedMilliseconds)
}
Remove-Variable relogio, utf8, psrl, local -ErrorAction SilentlyContinue
