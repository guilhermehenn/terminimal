#Requires -Version 5.1
# Testes do desinstalador de ponta a ponta. Como nos testes do instalador, cada teste roda o
# script num processo novo com TERMINIMAL_SANDBOX numa pasta temporária: nada do Windows é tocado
# (programas, registro de fontes, Git, tarefa agendada e política ficam de fora).

BeforeAll {
    $script:Raiz = Split-Path -Parent $PSScriptRoot
    . (Join-Path $script:Raiz 'scripts\lib\terminimal.ps1')
    $script:Instalador = Join-Path $script:Raiz 'scripts\instalar.ps1'
    $script:Desinstalador = Join-Path $script:Raiz 'scripts\desinstalar.ps1'
    $script:Exe = (Get-Process -Id $PID).Path
    $script:EncodingAntes = $null
    try {
        $script:EncodingAntes = [Console]::OutputEncoding
        [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
    }
    catch { }

    function New-Caixa([string]$Nome = '') {
        if (-not $Nome) { $Nome = [guid]::NewGuid().ToString('N') }
        $pasta = Join-Path $TestDrive $Nome
        New-Item -ItemType Directory -Path $pasta -Force | Out-Null
        return $pasta
    }

    function Invoke-Script {
        param([string]$Script, [string]$Caixa, [string[]]$Argumentos = @())
        $antes = $env:TERMINIMAL_SANDBOX
        $env:TERMINIMAL_SANDBOX = $Caixa
        try {
            $saida = & $script:Exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $Script @Argumentos 2>&1 | Out-String
            return @{ Codigo = $LASTEXITCODE; Saida = $saida }
        }
        finally { $env:TERMINIMAL_SANDBOX = $antes }
    }
    function Invoke-Instalador([string]$Caixa, [string[]]$Argumentos = @()) { return Invoke-Script $script:Instalador $Caixa $Argumentos }
    function Invoke-Desinstalador([string]$Caixa, [string[]]$Argumentos = @()) { return Invoke-Script $script:Desinstalador $Caixa $Argumentos }

    function Get-Settings([string]$Caixa) { return Join-Path $Caixa 'terminal\settings.json' }
    function Get-PerfilPs([string]$Caixa) { return Join-Path $Caixa 'perfil\Microsoft.PowerShell_profile.ps1' }
    function Set-Arquivo([string]$Caminho, [string]$Texto) {
        New-Item -ItemType Directory -Path (Split-Path -Parent $Caminho) -Force | Out-Null
        [System.IO.File]::WriteAllText($Caminho, $Texto, (New-Object System.Text.UTF8Encoding($false)))
    }
    function Get-Copias([string]$Caixa) {
        return @(Get-ChildItem -LiteralPath (Join-Path $Caixa 'backups') -Filter 'antes-de-desinstalar_*.zip' -ErrorAction SilentlyContinue)
    }
    function Get-EntradasZip([string]$Zip) {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $arquivo = [System.IO.Compression.ZipFile]::OpenRead($Zip)
        try { return @($arquivo.Entries | ForEach-Object { $_.FullName.Replace('\', '/') }) }
        finally { $arquivo.Dispose() }
    }
}

AfterAll {
    if ($null -ne $script:EncodingAntes) {
        try { [Console]::OutputEncoding = $script:EncodingAntes } catch { }
    }
}

Describe 'Desinstalador: opções' {
    It '-Ajuda mostra o uso e sai com 0' {
        $r = Invoke-Desinstalador (New-Caixa) @('-Ajuda')
        $r.Codigo | Should -Be 0
        $r.Saida | Should -Match 'Uso:'
    }
    It 'opção desconhecida sai com 2' {
        (Invoke-Desinstalador (New-Caixa) @('-Xyz')).Codigo | Should -Be 2
    }
    It 'modo que não existe sai com 2' {
        (Invoke-Desinstalador (New-Caixa) @('-Modo', 'metade')).Codigo | Should -Be 2
    }
    It 'aceita o modo com acento' {
        $r = Invoke-Desinstalador (New-Caixa) @('-Modo', 'configuração', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
    }
}

Describe 'Desinstalação numa pasta de teste' {
    It 'sem o Terminimal, diz que não há nada para remover e não cria nada' {
        $caixa = New-Caixa
        $r = Invoke-Desinstalador $caixa @('-Modo', 'tudo', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        $r.Saida | Should -Match 'Nada para remover'
        @(Get-ChildItem -LiteralPath $caixa -Force).Count | Should -Be 0
    }
    It 'tira o que a instalação pôs e guarda uma cópia em ZIP' {
        $caixa = New-Caixa
        $null = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $salvo = Join-Path $caixa 'terminal\buffer_FD40D746-163E-444C-B9B2-6A3EA2B26722.txt'
        Set-Arquivo $salvo 'conteúdo de uma aba'
        $r = Invoke-Desinstalador $caixa @('-Modo', 'config', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        $r.Saida | Should -Match 'Terminimal removido'
        Get-Settings $caixa | Should -Not -Exist
        $salvo | Should -Not -Exist
        Get-PerfilPs $caixa | Should -Not -Exist
        foreach ($pasta in 'config-terminal', 'dados', 'Projetos', 'Trabalho') { Join-Path $caixa $pasta | Should -Not -Exist }
        $copias = Get-Copias $caixa
        $copias.Count | Should -Be 1
        $entradas = Get-EntradasZip $copias[0].FullName
        foreach ($e in 'LEIA-ME.txt', 'terminal-1-settings.json', 'perfil-1-Microsoft.PowerShell_profile.ps1', 'config-terminal/perfil.ps1') { $entradas | Should -Contain $e }
        @($entradas | Where-Object { $_ -like 'dados-1/backups/*/manifesto.json' }).Count | Should -Be 1
    }
    It 'mantém um settings.json sem o Terminimal' {
        $caixa = New-Caixa
        Set-Arquivo (Get-Settings $caixa) '{ "copyOnSelect": false }'
        Set-Arquivo (Join-Path $caixa 'config-terminal\perfil.ps1') '# perfil'
        $r = Invoke-Desinstalador $caixa @('-Modo', 'config', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        [System.IO.File]::ReadAllText((Get-Settings $caixa)) | Should -Be '{ "copyOnSelect": false }'
        Join-Path $caixa 'config-terminal' | Should -Not -Exist
    }
    It 'devolve o perfil que havia antes do Terminimal' {
        $caixa = New-Caixa
        Set-Arquivo (Get-PerfilPs $caixa) "Set-Alias k kubectl`r`n"
        $null = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $r = Invoke-Desinstalador $caixa @('-Modo', 'config', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        [System.IO.File]::ReadAllText((Get-PerfilPs $caixa)) | Should -Be "Set-Alias k kubectl`r`n"
    }
    It 'num perfil com outras linhas, tira só a do Terminimal' {
        $caixa = New-Caixa
        $null = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $perfil = Get-PerfilPs $caixa
        [System.IO.File]::AppendAllText($perfil, "Set-Alias g git`r`n")
        $r = Invoke-Desinstalador $caixa @('-Modo', 'config', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        $texto = [System.IO.File]::ReadAllText($perfil)
        $texto.Trim() | Should -Be 'Set-Alias g git'
        Test-TerminimalPonteiro $texto | Should -BeFalse
    }
    It 'tira a linha do perfil do Windows PowerShell também' {
        $caixa = New-Caixa
        $null = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $perfil51 = Join-Path $caixa 'perfil51\Microsoft.PowerShell_profile.ps1'
        Set-Arquivo $perfil51 ('. "{0}"' -f (Join-Path $caixa 'config-terminal\perfil.ps1'))
        $r = Invoke-Desinstalador $caixa @('-Modo', 'config', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        $perfil51 | Should -Not -Exist
    }
    It 'no modo tudo, tira módulos, fonte e dados dos programas, e deixa o resto' {
        $caixa = New-Caixa
        $null = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        foreach ($p in 'modulos7\PSFzf\2.7.12', 'modulos51\Terminal-Icons\0.11.0', 'modulos7\Outro', 'programas\zoxide') { New-Item -ItemType Directory -Path (Join-Path $caixa $p) -Force | Out-Null }
        foreach ($f in 'fontes\GeistMonoNerdFont-Regular.otf', 'fontes\JetBrainsMono-Regular.ttf', 'programas\zoxide\db.zo') { Set-Arquivo (Join-Path $caixa $f) 'x' }
        $r = Invoke-Desinstalador $caixa @('-Modo', 'tudo', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        foreach ($p in 'modulos7\PSFzf', 'modulos51', 'fontes\GeistMonoNerdFont-Regular.otf', 'programas\zoxide') { Join-Path $caixa $p | Should -Not -Exist }
        # O plano avisa antes, e as pastas lembradas pelo zoxide vão para a cópia
        $r.Saida | Should -Match 'Cache e histórico'
        $r.Saida | Should -Match 'Pastas vazias'
        $copias = Get-Copias $caixa
        Get-EntradasZip $copias[0].FullName | Should -Contain 'zoxide/db.zo'
        Join-Path $caixa 'modulos7\Outro' | Should -Exist
        Join-Path $caixa 'fontes\JetBrainsMono-Regular.ttf' | Should -Exist
    }
    It 'não apaga o que está do outro lado de um link' {
        $caixa = New-Caixa
        $null = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $fora = New-Caixa
        Set-Arquivo (Join-Path $fora 'meu.txt') 'meu'
        $null = New-Item -ItemType Junction -Path (Join-Path $caixa 'config-terminal\atalho') -Target $fora
        $r = Invoke-Desinstalador $caixa @('-Modo', 'config', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        Join-Path $caixa 'config-terminal' | Should -Not -Exist
        Join-Path $fora 'meu.txt' | Should -Exist
    }
    It 'mantém as pastas Projetos e Trabalho que têm arquivos' {
        $caixa = New-Caixa
        $null = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        Set-Arquivo (Join-Path $caixa 'Projetos\notas.txt') 'meu'
        $null = Invoke-Desinstalador $caixa @('-Modo', 'config', '-Sim')
        Join-Path $caixa 'Projetos\notas.txt' | Should -Exist
        Join-Path $caixa 'Trabalho' | Should -Not -Exist
    }
    It 'funciona numa pasta com espaço, acento, apóstrofo e &' {
        $caixa = New-Caixa "caixa D'Ávila & cia"
        $null = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $r = Invoke-Desinstalador $caixa @('-Modo', 'tudo', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        Get-Settings $caixa | Should -Not -Exist
        (Get-Copias $caixa).Count | Should -Be 1
    }
    It 'rodar de novo diz que não há nada para remover' {
        $caixa = New-Caixa
        $null = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $null = Invoke-Desinstalador $caixa @('-Modo', 'tudo', '-Sim')
        $r = Invoke-Desinstalador $caixa @('-Modo', 'tudo', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        $r.Saida | Should -Match 'Nada para remover'
        (Get-Copias $caixa).Count | Should -Be 1
    }
    It 'instala de novo depois de desinstalar' {
        $caixa = New-Caixa
        $null = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $null = Invoke-Desinstalador $caixa @('-Modo', 'tudo', '-Sim')
        $r = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        $r = Invoke-Instalador $caixa @('-Modo', 'diagnostico', '-Sim')
        $r.Saida | Should -Match 'Tudo certo'
    }
    It 'arquivo em uso sai no próximo login, e instalar de novo cancela essa limpeza' {
        $caixa = New-Caixa
        $null = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $fonte = Join-Path $caixa 'fontes\GeistMonoNerdFont-Regular.otf'
        Set-Arquivo $fonte 'x'
        $preso = [System.IO.File]::Open($fonte, 'Open', 'Read', 'None')
        try {
            $r = Invoke-Desinstalador $caixa @('-Modo', 'tudo', '-Sim')
        }
        finally { $preso.Dispose() }
        $r.Codigo | Should -Be 0 -Because $r.Saida
        $r.Saida | Should -Match 'Reinicie o computador'
        $limpeza = Join-Path $caixa 'limpeza.ps1'
        $limpeza | Should -Exist
        [System.IO.File]::ReadAllText($limpeza) | Should -Match 'GeistMonoNerdFont-Regular\.otf'
        $r = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        $limpeza | Should -Not -Exist
    }
}

Describe 'desinstalar.bat' {
    It 'repassa as opções e o código de saída' {
        $antes = $env:CI
        $env:CI = '1'
        try {
            $null = & cmd.exe /c (Join-Path $script:Raiz 'desinstalar.bat') -Xyz 2>&1
            $LASTEXITCODE | Should -Be 2
            $saida = & cmd.exe /c (Join-Path $script:Raiz 'desinstalar.bat') -Ajuda 2>&1 | Out-String
            $LASTEXITCODE | Should -Be 0
            $saida | Should -Match 'Uso:'
        }
        finally { $env:CI = $antes }
    }
}
