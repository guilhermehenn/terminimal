#Requires -Version 5.1
# comandos.ps1 · Roda programas para o instalador e o desinstalador do Terminimal: indicador
# girando, saída no log, últimas linhas quando falha e o PowerShell 7 com a pasta de módulos certa.
# Também escreve as linhas do plano e apaga o conteúdo de abas que o Windows Terminal deixou em disco.
# Usa as funções de ui.ps1 (carregue antes). Compatível com o PowerShell 5.1.

# "a, b e c"
function Join-Nomes {
    param([string[]]$Nomes)
    if ($Nomes.Count -lt 2) { return [string]($Nomes -join '') }
    return '{0} e {1}' -f (($Nomes | Select-Object -SkipLast 1) -join ', '), $Nomes[-1]
}

# Linha do plano com o texto quebrado em linhas que cabem ao lado do nome (a Write-UiPlanRow não quebra).
# De um caminho maior que a coluna aparece o fim, com reticências.
function Write-Plano {
    param([string]$Acao, [string]$Nome, [string]$Texto)
    $recuo = 4 + $script:UiGlyphWidth + 1 + 19
    $largura = [Math]::Max(20, $script:UiWidth - $recuo)
    $linhas = Split-UiText $Texto $largura
    $primeira = $true
    foreach ($linha in $linhas) {
        $mostrar = Get-UiFit $linha $largura
        if ($primeira) { Write-UiPlanRow $Acao $Nome $mostrar; $primeira = $false; continue }
        Write-UiLog "plano:   $mostrar"
        Write-UiPart (' ' * $recuo)
        Write-UiPart $mostrar 'Dim'
        Write-Host ''
    }
}

# Roda um programa com o indicador girando e a saída no log. Não escreve o resultado: quem
# chama decide (o winget, por exemplo, devolve códigos diferentes de 0 que são sucesso).
function Invoke-ComIndicador {
    param([string]$Descricao, [string]$Programa, [string[]]$Argumentos = @())
    Write-UiLog "`$ $Programa $($Argumentos -join ' ')"
    $saida = New-Object System.Collections.Generic.List[string]
    $inicio = Get-Date
    $codigo = 0
    if ($script:UiVerbose) { Write-UiInfo $Descricao } else { Start-UiSpinner $Descricao }
    $anterior = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        & $Programa @Argumentos 2>&1 | ForEach-Object {
            $texto = "$_"
            $saida.Add($texto)
            Write-UiRaw $texto
            if ($script:UiVerbose) {
                Write-UiPart ('      ' + $script:G.V + ' ') 'Dim'
                Write-Host $texto
            }
        }
        $codigo = $LASTEXITCODE
        if ($null -eq $codigo) { $codigo = 0 }
    }
    catch {
        $codigo = 1
        $saida.Add($_.Exception.Message)
        Write-UiRaw $_.Exception.Message
    }
    finally {
        $ErrorActionPreference = $anterior
        Stop-UiSpinner
    }
    Write-UiLog "(código de saída $codigo)"
    return @{ Codigo = [int]$codigo; Saida = $saida.ToArray(); Segundos = ((Get-Date) - $inicio).TotalSeconds }
}

# Mostra as últimas linhas da saída de um comando que falhou.
function Write-UltimasLinhas {
    param([string[]]$Linhas)
    if ($script:UiVerbose) { return }
    $ultimas = @($Linhas | Where-Object { $_ -and $_.Trim() } | Select-Object -Last 6)
    if ($ultimas.Count -eq 0) { return }
    Write-UiPart '      Últimas linhas:' 'Dim'
    Write-Host ''
    foreach ($linha in $ultimas) {
        $mostrar = $linha.Trim()
        if ($mostrar.Length -gt ($script:UiWidth - 10)) { $mostrar = $mostrar.Substring(0, $script:UiWidth - 10) }
        Write-UiPart ('      ' + $script:G.V + ' ') 'Dim'
        Write-Host $mostrar
    }
}

# O PowerShell 7 aberto daqui herdaria a pasta de módulos do Windows PowerShell; sem ela, ele
# monta a dele. Assim os módulos são procurados e instalados no lugar certo. Usa $script:Pwsh.
function Invoke-Pwsh {
    param([string]$Comando, [string]$Descricao = '')
    # O Windows PowerShell 5.1 estraga aspas duplas dentro de argumentos de programas
    if ($Comando.Contains('"')) { throw 'Invoke-Pwsh: use só aspas simples no comando.' }
    $Comando = "`$ProgressPreference = 'SilentlyContinue'; " + $Comando
    $anterior = $env:PSModulePath
    $env:PSModulePath = $null
    try {
        $argumentos = @('-NoLogo', '-NoProfile', '-NonInteractive', '-Command', $Comando)
        if ($Descricao) { return Invoke-ComIndicador $Descricao $script:Pwsh $argumentos }
        $r = Invoke-UiCapture $script:Pwsh $argumentos
        return @{ Codigo = $r.Code; Saida = @($r.Text -split "`r?`n") }
    }
    finally {
        $env:PSModulePath = $anterior
    }
}

# Apaga o conteúdo de abas de sessões anteriores que o Windows Terminal guardou em texto puro. As
# abas de administrador têm uma proteção a mais e podem pedir uma aba de administrador.
function Clear-ConteudoSalvo {
    param([string[]]$Terminais)
    $arquivos = Get-TerminimalConteudoSalvo $Terminais
    if ($arquivos.Count -eq 0) { return }
    $ficaram = 0
    foreach ($arquivo in $arquivos) {
        try { Remove-Item -LiteralPath $arquivo -Force -ErrorAction Stop }
        catch { $ficaram++; Write-UiLog "não apaguei ${arquivo}: $($_.Exception.Message)" }
    }
    $apagados = $arquivos.Count - $ficaram
    if ($apagados -gt 0) { Write-UiOk ('Conteúdo de abas antigas apagado do disco (arquivos: {0})' -f $apagados) }
    if ($ficaram -gt 0) { Write-UiInfo ('Ficou no disco o conteúdo de abas antigas de administrador (arquivos: {0}). Para apagar, rode este script numa aba PowerShell · admin.' -f $ficaram) }
}
