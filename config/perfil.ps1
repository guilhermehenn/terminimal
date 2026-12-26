# perfil.ps1 · Perfil do PowerShell 7 no esquema Grafite (Terminimal)
# Carregado pelo $PROFILE. Ele só prepara o básico e carrega as partes, uma por uma:
#   perfil-visual.ps1     cores, sugestões, prompt e cartão de boas-vindas
#   perfil-comandos.ps1   navegação, listagem, logs, histórico e backup
#   perfil-rede.ps1       testa, portas, ip e dns
#   perfil-dados.ps1      jsonclip, b64, deb64, epoch e uuid
#   local.ps1             ajustes só desta máquina (opcional; o instalador nunca o altera)
# Uma parte com erro, ou bloqueada pelo antivírus, não derruba as outras.

if ($PSVersionTable.PSVersion.Major -lt 7) { return }
$relogio = [Diagnostics.Stopwatch]::StartNew()

$PastaConfig  = $PSScriptRoot
$NomeExibicao = (Get-Culture).TextInfo.ToTitleCase((($env:USERNAME -split '[._\- ]')[0]).ToLower())

# ── Codificação ──────────────────────────────────────────────────────
$utf8 = [System.Text.UTF8Encoding]::new($false)
[Console]::InputEncoding  = $utf8
[Console]::OutputEncoding = $utf8
$OutputEncoding = $utf8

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

# O erro é um bloqueio do antivírus ou de uma regra da empresa? (os dois códigos que o PowerShell usa)
function Test-BloqueioAntivirus($Erro) {
    return $Erro.FullyQualifiedErrorId -match '^(ScriptContainedMaliciousContent|ScriptHasAdminBlockedContent)'
}

# ── Partes do perfil ─────────────────────────────────────────────────
# $TerminimalPartes guarda como ficou cada uma: ok, falta, antivirus ou erro. O diagnóstico do
# instalador lê esta lista.
$TerminimalPartes = [ordered]@{}
$maisLenta = @{ Nome = ''; Ms = 0 }
foreach ($parte in 'perfil-visual.ps1', 'perfil-comandos.ps1', 'perfil-rede.ps1', 'perfil-dados.ps1') {
    $arquivoParte = Join-Path $PastaConfig $parte
    if (-not (Test-Path -LiteralPath $arquivoParte)) { $TerminimalPartes[$parte] = 'falta'; continue }
    $antesDaParte = $relogio.ElapsedMilliseconds
    try {
        . $arquivoParte
        $TerminimalPartes[$parte] = 'ok'
    }
    catch {
        $TerminimalPartes[$parte] = if (Test-BloqueioAntivirus $_) { 'antivirus' } else { 'erro: ' + $_.Exception.Message }
    }
    $msDaParte = $relogio.ElapsedMilliseconds - $antesDaParte
    if ($msDaParte -gt $maisLenta.Ms) { $maisLenta = @{ Nome = $parte; Ms = $msDaParte } }
}
if (-not $env:TERMINIMAL_SEM_CARTAO) {
    foreach ($item in $TerminimalPartes.GetEnumerator()) {
        if ($item.Value -eq 'antivirus') { Write-UiLinha aviso ('O antivírus bloqueou {0}; o resto do perfil funciona. Na pasta do Terminimal, rode instalar.bat -Modo diagnostico para ver o que fazer.' -f $item.Key) }
        elseif ($item.Value -like 'erro:*') { Write-UiLinha erro ('{0} não carregou ({1}). Na pasta do Terminimal, rode instalar.bat -Modo config.' -f $item.Key, $item.Value) }
    }
}

# ── Ajustes só desta máquina (podem trocar $NomeExibicao, por exemplo) ──────────
$local = Join-Path $PastaConfig 'local.ps1'
if (Test-Path -LiteralPath $local) { . $local }

# ── Cartão de boas-vindas ───────────────────────────────────────────
if ($env:WT_SESSION -and -not $env:TERMINIMAL_SEM_CARTAO -and $env:TERM_PROGRAM -ne 'vscode' -and (Get-Command Show-BoasVindas -ErrorAction SilentlyContinue)) {
    Show-BoasVindas
}

# ── zoxide por último (ele envolve o prompt do Oh My Posh) ─────────────────
# z e zi escritos aqui, em vez de rodar como código o texto que o "zoxide init" devolve.
if (Get-Command zoxide -ErrorAction SilentlyContinue) {
    function z {
        if ($args.Count -eq 0) { Set-Location -LiteralPath $HOME; return }
        if ($args.Count -eq 1 -and $args[0] -in '-', '+') { Set-Location -Path $args[0]; return }
        if ($args.Count -eq 1 -and (Test-Path -LiteralPath $args[0] -PathType Container)) { Set-Location -LiteralPath $args[0]; return }
        $destino = zoxide query --exclude (Get-Location -PSProvider FileSystem).ProviderPath '--' @args
        if ($LASTEXITCODE -eq 0 -and $destino) { Set-Location -LiteralPath $destino }
    }
    function zi {
        $destino = zoxide query --interactive '--' @args
        if ($LASTEXITCODE -eq 0 -and $destino) { Set-Location -LiteralPath $destino }
    }
    # A cada mudança de pasta, o prompt conta ao zoxide onde você está
    if (-not $global:TerminimalPromptAnterior) {
        $global:TerminimalPromptAnterior = $function:prompt
        $global:TerminimalUltimaPasta = (Get-Location).ProviderPath
        function global:prompt {
            & $global:TerminimalPromptAnterior
            $codigo = $global:LASTEXITCODE
            $aqui = Get-Location
            if ($aqui.Provider.Name -eq 'FileSystem' -and $aqui.ProviderPath -ne $global:TerminimalUltimaPasta) {
                $global:TerminimalUltimaPasta = $aqui.ProviderPath
                $null = zoxide add '--' $aqui.ProviderPath
            }
            $global:LASTEXITCODE = $codigo
        }
    }
}

# ── Tempo de carregamento ────────────────────────────────────────────
$relogio.Stop()
if ($relogio.ElapsedMilliseconds -gt 800 -and -not $env:TERMINIMAL_SEM_CARTAO) {
    Write-UiLinha aviso ('O perfil levou {0} ms para carregar ({1}: {2} ms). Na primeira abertura do dia é normal; se for sempre assim, rode verificar.bat na pasta do Terminimal.' -f $relogio.ElapsedMilliseconds, $maisLenta.Nome, $maisLenta.Ms)
}
Remove-Variable relogio, utf8, parte, arquivoParte, item, local, maisLenta, antesDaParte, msDaParte -ErrorAction SilentlyContinue
