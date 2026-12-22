#Requires -Version 5.1
# Testes do instalador de ponta a ponta. Cada teste roda o instalar.ps1 num processo novo, com
# TERMINIMAL_SANDBOX apontando para uma pasta temporária: nada do Windows é tocado
# (programas, fonte, módulos, Git, tarefa agendada e política ficam de fora).

BeforeAll {
    $script:Raiz = Split-Path -Parent $PSScriptRoot
    . (Join-Path $script:Raiz 'scripts\lib\terminimal.ps1')
    $script:Instalador = Join-Path $script:Raiz 'scripts\instalar.ps1'
    $script:Exe = (Get-Process -Id $PID).Path
    $script:Dados = Join-Path $PSScriptRoot 'dados'
    $script:Inicio = Get-Date
    $script:EncodingAntes = $null
    try {
        $script:EncodingAntes = [Console]::OutputEncoding
        [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
    }
    catch { }

    function New-Caixa {
        $pasta = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $pasta | Out-Null
        return $pasta
    }

    function Invoke-Instalador {
        param([string]$Caixa, [string[]]$Argumentos = @(), [string]$PastaModulos = '')
        $antes = $env:TERMINIMAL_SANDBOX
        $modulosAntes = $env:PSModulePath
        $env:TERMINIMAL_SANDBOX = $Caixa
        if ($PastaModulos) { $env:PSModulePath = $PastaModulos }
        try {
            $saida = & $script:Exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $script:Instalador @Argumentos 2>&1 | Out-String
            return @{ Codigo = $LASTEXITCODE; Saida = $saida }
        }
        finally {
            $env:TERMINIMAL_SANDBOX = $antes
            $env:PSModulePath = $modulosAntes
        }
    }

    function Get-Settings([string]$Caixa) { return Join-Path $Caixa 'terminal\settings.json' }
    function Get-PerfilPs([string]$Caixa) { return Join-Path $Caixa 'perfil\Microsoft.PowerShell_profile.ps1' }

    function Set-Arquivo([string]$Caminho, [string]$Texto) {
        New-Item -ItemType Directory -Path (Split-Path -Parent $Caminho) -Force | Out-Null
        [System.IO.File]::WriteAllText($Caminho, $Texto, (New-Object System.Text.UTF8Encoding($false)))
    }
}

AfterAll {
    if ($null -ne $script:EncodingAntes) {
        try { [Console]::OutputEncoding = $script:EncodingAntes } catch { }
    }
}

Describe 'Opções' {
    It '-Ajuda mostra o uso e sai com 0' {
        $r = Invoke-Instalador (New-Caixa) @('-Ajuda')
        $r.Codigo | Should -Be 0
        $r.Saida | Should -Match 'Uso:'
        $r.Saida | Should -Match 'diagnostico'
    }
    It 'opção desconhecida sai com 2' {
        $r = Invoke-Instalador (New-Caixa) @('-Xyz')
        $r.Codigo | Should -Be 2
        $r.Saida | Should -Match 'desconhecida'
        $r.Saida | Should -Match '-Xyz'
    }
    It 'modo que não existe sai com 2' {
        $r = Invoke-Instalador (New-Caixa) @('-Modo', 'tudo')
        $r.Codigo | Should -Be 2
    }
}

Describe 'Instalação numa pasta de teste' {
    It 'configura tudo do zero' {
        $caixa = New-Caixa
        $r = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        foreach ($nome in 'perfil.ps1', 'grafite.omp.json', 'backup.ps1') {
            Join-Path $caixa "config-terminal\$nome" | Should -Exist
        }
        $perfil = [System.IO.File]::ReadAllText((Get-PerfilPs $caixa))
        Test-TerminimalPonteiro $perfil | Should -BeTrue
        $settings = ConvertFrom-TerminimalJson ([System.IO.File]::ReadAllText((Get-Settings $caixa)))
        $settings['theme'] | Should -Be 'Grafite'
        Join-Path $caixa 'Projetos' | Should -Exist
        Join-Path $caixa 'Trabalho' | Should -Exist
        (Get-TerminimalBackups (Join-Path $caixa 'dados\backups')).Count | Should -Be 1
    }
    It 'grava o perfil em UTF-8 com BOM e o settings.json sem BOM' {
        $caixa = New-Caixa
        $null = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $bytes = [System.IO.File]::ReadAllBytes((Get-PerfilPs $caixa))
        ($bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) | Should -BeTrue
        [System.IO.File]::ReadAllBytes((Get-Settings $caixa))[0] | Should -Be ([byte][char]'{')
    }
    It 'rodar de novo não muda o settings.json' {
        $caixa = New-Caixa
        $null = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $antes = [System.IO.File]::ReadAllText((Get-Settings $caixa))
        $r = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        [System.IO.File]::ReadAllText((Get-Settings $caixa)) | Should -Be $antes
        (Get-TerminimalBackups (Join-Path $caixa 'dados\backups')).Count | Should -Be 2
    }
    It 'mantém o que o usuário tinha e o desfazer volta o arquivo igual' {
        $caixa = New-Caixa
        $original = [System.IO.File]::ReadAllBytes((Join-Path $script:Dados 'settings-comentarios.json'))
        New-Item -ItemType Directory -Path (Join-Path $caixa 'terminal') -Force | Out-Null
        [System.IO.File]::WriteAllBytes((Get-Settings $caixa), $original)

        $r = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        $settings = ConvertFrom-TerminimalJson ([System.IO.File]::ReadAllText((Get-Settings $caixa)))
        @($settings['profiles']['list'] | Where-Object { $_['name'] -eq 'Ubuntu' }).Count | Should -Be 1

        $r = Invoke-Instalador $caixa @('-Modo', 'desfazer', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        [System.IO.File]::ReadAllBytes((Get-Settings $caixa)) | Should -Be $original
        Get-PerfilPs $caixa | Should -Not -Exist
        Join-Path $caixa 'config-terminal\perfil.ps1' | Should -Not -Exist
    }
    It 'o desfazer volta para antes da primeira instalação' {
        $caixa = New-Caixa
        Set-Arquivo (Get-Settings $caixa) '{ "copyOnSelect": false }'
        $null = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        Start-Sleep -Milliseconds 1100
        $null = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $r = Invoke-Instalador $caixa @('-Modo', 'desfazer', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        [System.IO.File]::ReadAllText((Get-Settings $caixa)) | Should -Be '{ "copyOnSelect": false }'
        $r = Invoke-Instalador $caixa @('-Modo', 'desfazer', '-Sim')
        $r.Saida | Should -Match 'Nada para desfazer'
    }
    It 'guarda o perfil anterior e o desfazer devolve' {
        $caixa = New-Caixa
        Set-Arquivo (Get-PerfilPs $caixa) "Set-Alias k kubectl`r`n"
        $r = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        [System.IO.File]::ReadAllText((Join-Path $caixa 'config-terminal\perfil-anterior.ps1')) | Should -Be "Set-Alias k kubectl`r`n"
        $null = Invoke-Instalador $caixa @('-Modo', 'desfazer', '-Sim')
        [System.IO.File]::ReadAllText((Get-PerfilPs $caixa)) | Should -Be "Set-Alias k kubectl`r`n"
        Join-Path $caixa 'config-terminal\perfil-anterior.ps1' | Should -Not -Exist
    }
    It '-Nome grava o local.ps1 e o desfazer tira' {
        $caixa = New-Caixa
        $r = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim', '-Nome', "Ana D'Ávila")
        $r.Codigo | Should -Be 0 -Because $r.Saida
        $local = Join-Path $caixa 'config-terminal\local.ps1'
        [System.IO.File]::ReadAllText($local) | Should -Match ([regex]::Escape("`$NomeExibicao = 'Ana D''Ávila'"))
        $null = Invoke-Instalador $caixa @('-Modo', 'desfazer', '-Sim')
        $local | Should -Not -Exist
    }
    It 'troca um settings.json quebrado por um novo e guarda o antigo' {
        $caixa = New-Caixa
        Set-Arquivo (Get-Settings $caixa) ([System.IO.File]::ReadAllText((Join-Path $script:Dados 'settings-invalido.json')))
        $r = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        @(Get-ChildItem -Path (Join-Path $caixa 'terminal') -Filter 'settings.json.invalido-*').Count | Should -Be 1
        (ConvertFrom-TerminimalJson ([System.IO.File]::ReadAllText((Get-Settings $caixa))))['theme'] | Should -Be 'Grafite'
    }
    It 'sem terminal, não escreve códigos de cor' {
        $r = Invoke-Instalador (New-Caixa) @('-Modo', 'config', '-Sim')
        $r.Saida | Should -Not -Match ([regex]::Escape([string][char]27))
    }
}

Describe 'Outros fluxos' {
    It 'sem -Modo e com -Sim roda a Completa' {
        $r = Invoke-Instalador (New-Caixa) @('-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        $r.Saida | Should -Match 'Completa'
    }
    It 'o modo <_> roda na pasta de teste' -ForEach @('essencial', 'completa') {
        $r = Invoke-Instalador (New-Caixa) @('-Modo', $_, '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
    }
    It 'aceita o modo com acento' {
        $r = Invoke-Instalador (New-Caixa) @('-Modo', 'diagnóstico', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
    }
    It '-Detalhes e -SemCor funcionam' {
        $r = Invoke-Instalador (New-Caixa) @('-Modo', 'config', '-Sim', '-Detalhes', '-SemCor')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        $r.Saida | Should -Not -Match ([regex]::Escape([string][char]27))
    }
    It 'funciona numa pasta com espaço, acento, apóstrofo e &' {
        $caixa = Join-Path $TestDrive "caixa D'Ávila & cia"
        New-Item -ItemType Directory -Path $caixa -Force | Out-Null
        $r = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        $r = Invoke-Instalador $caixa @('-Modo', 'diagnostico', '-Sim')
        $r.Saida | Should -Match 'Tudo certo'
    }
    It 'troca um settings.json vazio por um novo' {
        $caixa = New-Caixa
        Set-Arquivo (Get-Settings $caixa) ''
        $r = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        (ConvertFrom-TerminimalJson ([System.IO.File]::ReadAllText((Get-Settings $caixa))))['theme'] | Should -Be 'Grafite'
    }
    It 'lê um settings.json gravado com BOM' {
        $caixa = New-Caixa
        New-Item -ItemType Directory -Path (Join-Path $caixa 'terminal') -Force | Out-Null
        $texto = [System.IO.File]::ReadAllText((Join-Path $script:Dados 'settings-comentarios.json'))
        [System.IO.File]::WriteAllText((Get-Settings $caixa), $texto, (New-Object System.Text.UTF8Encoding($true)))
        $r = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        $settings = ConvertFrom-TerminimalJson ([System.IO.File]::ReadAllText((Get-Settings $caixa)))
        @($settings['profiles']['list'] | Where-Object { $_['name'] -eq 'Ubuntu' }).Count | Should -Be 1
    }
    It '-Nome não sobrescreve um local.ps1 que já existe' {
        $caixa = New-Caixa
        Set-Arquivo (Join-Path $caixa 'config-terminal\local.ps1') "`$NomeExibicao = 'Meu'"
        $r = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim', '-Nome', 'Outro')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        [System.IO.File]::ReadAllText((Join-Path $caixa 'config-terminal\local.ps1')) | Should -Be "`$NomeExibicao = 'Meu'"
        $r.Saida | Should -Match 'local\.ps1 já existe'
    }
    It 'move os backups da versão anterior; o diagnóstico não mexe neles' {
        $caixa = New-Caixa
        New-Item -ItemType Directory -Path (Join-Path $caixa 'dados-antigos\backups\2026-01-01_000000') -Force | Out-Null
        $null = Invoke-Instalador $caixa @('-Modo', 'diagnostico', '-Sim')
        Join-Path $caixa 'dados-antigos' | Should -Exist
        $r = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        Join-Path $caixa 'dados\backups\2026-01-01_000000' | Should -Exist
        Join-Path $caixa 'dados-antigos' | Should -Not -Exist
    }
    It 'instalar.bat repassa as opções e o código de saída' {
        $antes = $env:CI
        $env:CI = '1'
        try {
            $null = & cmd.exe /c (Join-Path $script:Raiz 'instalar.bat') -Xyz 2>&1
            $LASTEXITCODE | Should -Be 2
            $saida = & cmd.exe /c (Join-Path $script:Raiz 'instalar.bat') -Ajuda 2>&1 | Out-String
            $LASTEXITCODE | Should -Be 0
            $saida | Should -Match 'Uso:'
        }
        finally { $env:CI = $antes }
    }
}

Describe 'Diagnóstico' {
    It 'não muda nada' {
        $caixa = New-Caixa
        $r = Invoke-Instalador $caixa @('-Modo', 'diagnostico', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        @(Get-ChildItem -LiteralPath $caixa -Force).Count | Should -Be 0
    }
    It 'depois de instalar, diz que está tudo certo' {
        $caixa = New-Caixa
        $null = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $r = Invoke-Instalador $caixa @('-Modo', 'diagnostico', '-Sim')
        $r.Codigo | Should -Be 0 -Because $r.Saida
        $r.Saida | Should -Match 'Tudo certo'
    }
}

Describe 'Aberto a partir do PowerShell 7' {
    It 'funciona com a pasta de módulos do PowerShell 7 herdada' {
        $caixa = New-Caixa
        $null = Invoke-Instalador $caixa @('-Modo', 'config', '-Sim')
        $documentos = [Environment]::GetFolderPath('MyDocuments')
        $doSete = @(
            (Join-Path $documentos 'PowerShell\Modules'),
            (Join-Path $env:ProgramFiles 'PowerShell\Modules'),
            (Join-Path $env:ProgramFiles 'PowerShell\7\Modules')
        ) -join ';'
        $r = Invoke-Instalador $caixa @('-Modo', 'diagnostico', '-Sim') -PastaModulos $doSete
        $r.Codigo | Should -Be 0 -Because $r.Saida
        $r.Saida | Should -Match 'Tudo certo'
    }
}

Describe 'Log' {
    It 'cria o log em scripts\logs' {
        $null = Invoke-Instalador (New-Caixa) @('-Modo', 'diagnostico', '-Sim')
        $logs = @(Get-ChildItem -Path (Join-Path $script:Raiz 'scripts\logs') -Filter 'instalar_*.log' | Where-Object { $_.LastWriteTime -ge $script:Inicio.AddSeconds(-2) })
        $logs.Count | Should -BeGreaterThan 0
    }
}
