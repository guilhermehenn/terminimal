# perfil-visual.ps1 · Cores, sugestões, prompt e cartão de boas-vindas (Terminimal)
# Carregado pelo perfil.ps1, na mesma pasta.

# ── Ambiente ────────────────────────────────────────────────────────
$env:BAT_THEME = 'ansi'
$env:FZF_DEFAULT_OPTS = @(
    '--layout=reverse --height=45% --border=rounded --info=inline'
    "--prompt='› ' --pointer='›' --marker='✓'"
    '--color=bg:#1C1C1E,bg+:#2C2C2E,fg:#E5E5EA,fg+:#FFFFFF,hl:#FFD60A,hl+:#FFD60A'
    '--color=info:#8E8E93,header:#8E8E93,border:#3A3A3C,prompt:#64D2FF,pointer:#64D2FF,marker:#30D158,spinner:#64D2FF'
) -join ' '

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
            InlinePrediction       = '#7C7C80'
            ListPrediction         = '#64D2FF'
            ListPredictionSelected = "$([char]27)[48;2;63;99;139m"
            Selection              = "$([char]27)[48;2;63;99;139m"
        }
    }
    try { Set-PSReadLineOption @psrl }
    catch { Write-UiLinha aviso ('As sugestões do PSReadLine ficaram desligadas neste console: {0}' -f $_.Exception.Message) }
    Set-PSReadLineKeyHandler -Key UpArrow   -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
    Set-PSReadLineKeyHandler -Key Tab       -Function MenuComplete
}

# ── Módulos pesados: carregam depois que o prompt aparece ───────────────────
$null = Register-EngineEvent -SourceIdentifier PowerShell.OnIdle -MaxTriggerCount 1 -Action {
    Import-Module Terminal-Icons      -Global -ErrorAction SilentlyContinue
    Import-Module CompletionPredictor -Global -ErrorAction SilentlyContinue
    if (Import-Module PSFzf -Global -PassThru -ErrorAction SilentlyContinue) {
        Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
    }
}

# ── Cartão de boas-vindas (quem mostra é o perfil.ps1) ─────────────────────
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

# ── Prompt (Oh My Posh) ────────────────────────────────────────────
# O "oh-my-posh init" devolve uma linha para rodar com Invoke-Expression. Ela só define três valores
# e chama um script que o próprio Oh My Posh grava na pasta de cache dele. Aqui os mesmos passos são
# dados às claras: nenhum texto é executado como código.
if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
    $ompTema   = Join-Path $PastaConfig 'grafite.omp.json'
    $ompInicio = (oh-my-posh init pwsh --config $ompTema) -join "`n"
    $ompScript = ''
    if ($ompInicio -match "&\s+'((?:[^']|'')+\.ps1)'") {
        $ompScript = $Matches[1].Replace("''", "'")
    }
    else {
        # Com acento no caminho (C:\Users\João), a linha traz o caminho de outro jeito. O script é o
        # mais novo da pasta de cache
        $ompCache = oh-my-posh cache path
        if ($ompCache) {
            $ompAchado = Get-ChildItem -LiteralPath $ompCache -Filter 'init.*.ps1' -ErrorAction SilentlyContinue |
                Sort-Object LastWriteTime -Descending | Select-Object -First 1
            if ($ompAchado) { $ompScript = $ompAchado.FullName }
        }
    }
    if ($ompScript -and (Test-Path -LiteralPath $ompScript)) {
        if ($ompInicio -match 'POSH_SESSION_ID = "([^"]+)"') { $env:POSH_SESSION_ID = $Matches[1] }
        if ($ompInicio -match "_ompSecondaryPrompt = '((?:[^']|'')*)'") { $global:_ompSecondaryPrompt = $Matches[1].Replace("''", "'") }
        $env:POSH_CONFIG = $ompTema
        try { & $ompScript }
        catch {
            if (Test-BloqueioAntivirus $_) { $TerminimalPartes['script do Oh My Posh'] = 'antivirus' }
            else { Write-UiLinha aviso ('O prompt do Oh My Posh deu erro ao carregar: {0}' -f $_.Exception.Message) }
        }
    }
    else {
        Write-UiLinha aviso 'O Oh My Posh não devolveu o script do prompt. Atualize com: winget upgrade JanDeDobbeleer.OhMyPosh'
    }
    Remove-Variable ompTema, ompInicio, ompScript, ompCache, ompAchado -ErrorAction SilentlyContinue
}
Remove-Variable psrl -ErrorAction SilentlyContinue
