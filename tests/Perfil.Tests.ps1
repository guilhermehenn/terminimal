#Requires -Version 5.1
# Testes do perfil do PowerShell 7 (config\perfil.ps1 e as partes dele). Cada teste carrega uma cópia
# do perfil num PowerShell 7 novo, com um oh-my-posh e um zoxide de mentira no PATH: nada do que está
# instalado nesta máquina é usado nem mudado.

BeforeDiscovery {
    . (Join-Path (Split-Path -Parent $PSScriptRoot) 'scripts\lib\terminimal.ps1')
    $semPwsh = -not (Find-TerminimalPwsh)
}

BeforeAll {
    $script:Raiz = Split-Path -Parent $PSScriptRoot
    . (Join-Path $script:Raiz 'scripts\lib\terminimal.ps1')
    $script:Pwsh = Find-TerminimalPwsh
    $script:Utf8 = New-Object System.Text.UTF8Encoding($false)
    $script:EncodingAntes = $null
    try {
        $script:EncodingAntes = [Console]::OutputEncoding
        [Console]::OutputEncoding = $script:Utf8
    }
    catch { }

    function Set-Texto([string]$Caminho, [string]$Texto) {
        New-Item -ItemType Directory -Path (Split-Path -Parent $Caminho) -Force | Out-Null
        [System.IO.File]::WriteAllText($Caminho, $Texto, (New-Object System.Text.UTF8Encoding($true)))
    }

    # Uma pasta com o perfil, os programas de mentira e o script que o Oh My Posh gravaria
    function New-CaixaPerfil([string]$Nome) {
        $caixa = Join-Path $TestDrive ($Nome + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
        New-Item -ItemType Directory -Path (Join-Path $caixa 'config'), (Join-Path $caixa 'bin') -Force | Out-Null
        $arquivos = Get-TerminimalArquivosConfig
        foreach ($arquivo in $arquivos) { Copy-Item -LiteralPath (Join-Path $script:Raiz "config\$arquivo") -Destination (Join-Path $caixa 'config') }
        Set-Texto (Join-Path $caixa 'cache\init.123.ps1') "`$global:OmpRodou = `$env:POSH_SESSION_ID`r`nfunction global:prompt { 'PROMPT-OMP' }`r`n"
        return $caixa
    }
    function Add-OhMyPosh([string]$Caixa, [string]$Inicio) {
        $bin = Join-Path $Caixa 'bin'
        [System.IO.File]::WriteAllText((Join-Path $bin 'init.txt'), $Inicio, $script:Utf8)
        [System.IO.File]::WriteAllText((Join-Path $bin 'cache.txt'), (Join-Path $Caixa 'cache'), $script:Utf8)
        [System.IO.File]::WriteAllText((Join-Path $bin 'oh-my-posh.cmd'), "@echo off`r`nif `"%1`"==`"init`" type `"%~dp0init.txt`"`r`nif `"%1`"==`"cache`" type `"%~dp0cache.txt`"`r`nexit /b 0`r`n", $script:Utf8)
    }
    function Add-Zoxide([string]$Caixa, [string]$Destino) {
        $bin = Join-Path $Caixa 'bin'
        [System.IO.File]::WriteAllText((Join-Path $bin 'destino.txt'), $Destino, $script:Utf8)
        [System.IO.File]::WriteAllText((Join-Path $bin 'zoxide.cmd'), "@echo off`r`nif `"%1`"==`"add`" echo %* >>`"%~dp0zoxide.log`"`r`nif `"%1`"==`"query`" type `"%~dp0destino.txt`"`r`nexit /b 0`r`n", $script:Utf8)
    }
    # Carrega o perfil e roda o roteiro no escopo global, como no uso normal
    function Invoke-Perfil([string]$Caixa, [string]$Roteiro) {
        $arquivo = Join-Path $Caixa 'roteiro.ps1'
        Set-Texto $arquivo (". '{0}'`r`n{1}`r`n" -f (Join-Path $Caixa 'config\perfil.ps1').Replace("'", "''"), $Roteiro)
        $linhas = Invoke-Comando $Caixa (". '{0}'" -f $arquivo.Replace("'", "''"))
        return , $linhas
    }
    function Invoke-Comando([string]$Caixa, [string]$Comando) {
        # No 5.1, com Stop, a primeira linha que um programa escreve em erro viraria uma exceção
        $ErrorActionPreference = 'Continue'
        $antes = @{ PATH = $env:PATH; PSModulePath = $env:PSModulePath; Cartao = $env:TERMINIMAL_SEM_CARTAO }
        $env:PATH = (Join-Path $Caixa 'bin') + ';' + (Join-Path $env:SystemRoot 'System32')
        $env:PSModulePath = $null
        $env:TERMINIMAL_SEM_CARTAO = '1'
        try { return , @(& $script:Pwsh -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command $Comando 2>&1 | ForEach-Object { "$_" }) }
        finally {
            $env:PATH = $antes.PATH
            $env:PSModulePath = $antes.PSModulePath
            $env:TERMINIMAL_SEM_CARTAO = $antes.Cartao
        }
    }
    # Uma parte que falha como se o antivírus a tivesse bloqueado
    $script:ParteBloqueada = "throw ([System.Management.Automation.ErrorRecord]::new([Exception]::new('bloqueado'), 'ScriptContainedMaliciousContent', 'ParserError', `$null))`r`n"
}

AfterAll {
    if ($null -ne $script:EncodingAntes) {
        try { [Console]::OutputEncoding = $script:EncodingAntes } catch { }
    }
}

Describe 'Carregamento' -Skip:$semPwsh {
    It 'carrega todas as partes e os comandos' {
        $caixa = New-CaixaPerfil 'limpo'
        $linhas = Invoke-Comando $caixa (Get-TerminimalComandoPerfil (Join-Path $caixa 'config'))
        $r = ConvertFrom-TerminimalPartes $linhas
        $r.Carregou | Should -BeTrue -Because ($linhas -join ' | ')
        ($r.Erros + $r.Antivirus + $r.Faltam) -join '; ' | Should -BeNullOrEmpty
        $saida = Invoke-Perfil $caixa "foreach (`$c in 'mkcd', 'which', 'segue', 'hist', 'backup-terminal', 'testa', 'portas', 'ip', 'dns', 'jsonclip', 'b64', 'deb64', 'epoch', 'uuid') { if (-not (Get-Command `$c -ErrorAction Ignore)) { 'FALTA ' + `$c } }; 'ação' | b64 | deb64"
        ($saida -join '|') | Should -Be 'ação'
    }
    It 'uma parte bloqueada pelo antivírus não derruba as outras' {
        $caixa = New-CaixaPerfil 'bloqueio'
        Set-Texto (Join-Path $caixa 'config\perfil-rede.ps1') $script:ParteBloqueada
        $r = ConvertFrom-TerminimalPartes (Invoke-Comando $caixa (Get-TerminimalComandoPerfil (Join-Path $caixa 'config')))
        $r.Carregou | Should -BeTrue
        $r.Antivirus -join ',' | Should -Be 'perfil-rede.ps1'
        $r.Erros.Count | Should -Be 0
        (Invoke-Perfil $caixa "'x' | b64") -join '|' | Should -Be 'eA=='
    }
    It 'uma parte com erro aparece como erro, não como antivírus' {
        $caixa = New-CaixaPerfil 'erro'
        Set-Texto (Join-Path $caixa 'config\perfil-dados.ps1') "function quebrada {`r`n"
        $r = ConvertFrom-TerminimalPartes (Invoke-Comando $caixa (Get-TerminimalComandoPerfil (Join-Path $caixa 'config')))
        $r.Antivirus.Count | Should -Be 0
        $r.Erros.Count | Should -Be 1
        $r.Erros[0] | Should -BeLike 'perfil-dados.ps1: *'
    }
    It 'um perfil.ps1 que não abre é acusado' {
        $caixa = New-CaixaPerfil 'quebrado'
        Set-Texto (Join-Path $caixa 'config\perfil.ps1') "function quebrada {`r`n"
        $r = ConvertFrom-TerminimalPartes (Invoke-Comando $caixa (Get-TerminimalComandoPerfil (Join-Path $caixa 'config')))
        $r.Carregou | Should -BeFalse
        $r.Erros[0] | Should -BeLike 'perfil.ps1: *'
    }
    It 'o local.ps1 é carregado' {
        $caixa = New-CaixaPerfil 'local'
        Set-Texto (Join-Path $caixa 'config\local.ps1') "`$NomeExibicao = 'Ana'`r`n"
        (Invoke-Perfil $caixa '$NomeExibicao') -join '|' | Should -Be 'Ana'
    }
}

Describe 'Comandos de dados' -Skip:$semPwsh {
    It 'o jsonclip só muda os espaços: data, lista de um item, número e acento ficam iguais' {
        $caixa = New-CaixaPerfil 'json'
        $json = '[{"data":"2026-12-25T10:00:00.000+00:00","valor":1.0,"grande":12345678901234567890,"nome":"ação","vazio":[]}]'
        $saida = Invoke-Perfil $caixa ("`$t = Format-JsonTexto '{0}'; (`$t -split '\n').Count -gt 1; `$t -replace '\s', ''" -replace '\{0\}', $json)
        $saida[0] | Should -Be 'True' -Because ($saida -join ' | ')
        $saida[1] | Should -BeExactly $json
    }
    It 'um JSON quebrado não passa' {
        $caixa = New-CaixaPerfil 'json-quebrado'
        (Invoke-Perfil $caixa "try { Format-JsonTexto '{ quebrado'; 'passou' } catch { 'recusou' }") -join '|' | Should -Be 'recusou'
    }
    It 'o deb64 explica quando o texto não é Base64' {
        $caixa = New-CaixaPerfil 'deb64'
        (Invoke-Perfil $caixa "deb64 'isto não é base64'") -join ' ' | Should -Match 'não é Base64 válido'
    }
}

Describe 'Prompt do Oh My Posh sem Invoke-Expression' -Skip:$semPwsh {
    It 'roda o script que o init indica e define a sessão, o tema e o segundo prompt' {
        $caixa = New-CaixaPerfil 'omp'
        $arquivoInit = (Join-Path $caixa 'cache\init.123.ps1').Replace("'", "''")
        Add-OhMyPosh $caixa ('$env:POSH_SESSION_ID = "11111111-2222-3333-4444-555555555555"; $env:POSH_CONFIG = ''x''; $global:_ompSecondaryPrompt = ''it''''s> '';& ''' + $arquivoInit + "'")
        $saida = Invoke-Perfil $caixa '$OmpRodou; $_ompSecondaryPrompt; Split-Path -Leaf $env:POSH_CONFIG; prompt'
        $saida[0] | Should -Be '11111111-2222-3333-4444-555555555555' -Because ($saida -join ' | ')
        $saida[1] | Should -Be "it's> "
        $saida[2] | Should -Be 'grafite.omp.json'
        $saida[3] | Should -Be 'PROMPT-OMP'
    }
    It 'acha o script quando o caminho tem acento' {
        $caixa = New-CaixaPerfil 'joão'
        # É assim que o Oh My Posh escreve um caminho com acento
        Add-OhMyPosh $caixa '$env:POSH_SESSION_ID = "22222222-2222-3333-4444-555555555555"; $env:POSH_CONFIG = ''x''; $global:_ompSecondaryPrompt = '''';& "$(''C:\Users\Jo'' + [char]0xE3 + ''o\init.123.ps1'')"'
        $saida = Invoke-Perfil $caixa '$OmpRodou'
        $saida[0] | Should -Be '22222222-2222-3333-4444-555555555555' -Because ($saida -join ' | ')
    }
    It 'avisa se o Oh My Posh não devolver o script' {
        $caixa = New-CaixaPerfil 'sem-script'
        Remove-Item -LiteralPath (Join-Path $caixa 'cache\init.123.ps1')
        Add-OhMyPosh $caixa 'echo erro'
        (Invoke-Perfil $caixa "'fim'") -join ' ' | Should -Match 'winget upgrade JanDeDobbeleer\.OhMyPosh.*fim'
    }
}

Describe 'zoxide' -Skip:$semPwsh {
    It 'conta as mudanças de pasta, vai com o z e mantém o prompt anterior' {
        $caixa = New-CaixaPerfil 'zoxide'
        $visitada = Join-Path $caixa 'pasta visitada'
        $destino = Join-Path $caixa 'destino'
        New-Item -ItemType Directory -Path $visitada, $destino -Force | Out-Null
        Add-Zoxide $caixa $destino
        $roteiro = "Set-Location -LiteralPath '{0}'; `$null = prompt; `$null = prompt; z qualquer coisa; Split-Path -Leaf (Get-Location).Path; (prompt).Length -gt 0" -replace '\{0\}', $visitada.Replace("'", "''")
        $saida = Invoke-Perfil $caixa $roteiro
        $saida[0] | Should -Be 'destino' -Because ($saida -join ' | ')
        $saida[1] | Should -Be 'True'
        $log = @([System.IO.File]::ReadAllLines((Join-Path $caixa 'bin\zoxide.log')))
        @($log | Where-Object { $_ -like '*pasta visitada*' }).Count | Should -Be 1
    }
    It 'z com uma pasta que existe vai direto nela' {
        $caixa = New-CaixaPerfil 'zoxide-direto'
        Add-Zoxide $caixa 'C:\nao-usar'
        $pasta = Join-Path $caixa 'config'
        (Invoke-Perfil $caixa ("z '{0}'; Split-Path -Leaf (Get-Location).Path" -f $pasta.Replace("'", "''")))[0] | Should -Be 'config'
    }
}
