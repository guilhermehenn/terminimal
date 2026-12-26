#Requires -Version 5.1
# Confere os arquivos do projeto: codificação, fim de linha, sintaxe no PowerShell em que roda,
# nada que só exista no PowerShell 7 e JSON válido. Ver o padrão em README.md.

BeforeDiscovery {
    $raiz = Split-Path -Parent $PSScriptRoot
    $fora = '\\(\.git|logs)\\'
    $arquivosPs1 = @(Get-ChildItem -Path $raiz -Recurse -File -Filter '*.ps1' | Where-Object { $_.FullName -notmatch $fora } |
            ForEach-Object { @{ Caminho = $_.FullName; Nome = $_.FullName.Substring($raiz.Length + 1) } })
    $arquivosBat = @(Get-ChildItem -Path $raiz -File -Filter '*.bat' |
            ForEach-Object { @{ Caminho = $_.FullName; Nome = $_.Name } })
    $arquivosJson = @(Get-ChildItem -Path (Join-Path $raiz 'config') -File -Filter '*.json' |
            ForEach-Object { @{ Caminho = $_.FullName; Nome = 'config\' + $_.Name } })
    $temAnalisador = [bool](Get-Module -ListAvailable -Name PSScriptAnalyzer)
}

BeforeAll {
    function Get-Bytes([string]$Caminho) { return [System.IO.File]::ReadAllBytes($Caminho) }
    function Test-SoCrlf([byte[]]$Bytes) {
        for ($i = 0; $i -lt $Bytes.Length; $i++) {
            if ($Bytes[$i] -eq 10 -and ($i -eq 0 -or $Bytes[$i - 1] -ne 13)) { return $false }
        }
        return $true
    }
}

Describe 'Scripts do PowerShell' {
    It '<Nome> está em UTF-8 com BOM' -ForEach $arquivosPs1 {
        $b = Get-Bytes $Caminho
        ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) | Should -BeTrue
    }
    It '<Nome> usa CRLF' -ForEach $arquivosPs1 {
        Test-SoCrlf (Get-Bytes $Caminho) | Should -BeTrue
    }
    It '<Nome> não tem erro de sintaxe' -ForEach $arquivosPs1 {
        $tokens = $null
        $erros = $null
        $null = [System.Management.Automation.Language.Parser]::ParseFile($Caminho, [ref]$tokens, [ref]$erros)
        ($erros | ForEach-Object { "linha $($_.Extent.StartLineNumber): $($_.Message)" }) -join '; ' | Should -BeNullOrEmpty
    }
    It '<Nome> não usa sintaxe que só existe no PowerShell 7' -ForEach $arquivosPs1 {
        $tokens = $null
        $erros = $null
        $null = [System.Management.Automation.Language.Parser]::ParseFile($Caminho, [ref]$tokens, [ref]$erros)
        $proibidos = @('AndAnd', 'OrOr', 'QuestionQuestion', 'QuestionQuestionEquals', 'QuestionDot', 'QuestionLBracket', 'QuestionMark')
        $achados = @($tokens | Where-Object { $proibidos -contains [string]$_.Kind } | ForEach-Object { "linha $($_.Extent.StartLineNumber): $($_.Text)" })
        $achados -join '; ' | Should -BeNullOrEmpty
    }
    It '<Nome> não usa .Keys em dicionários (use .get_Keys())' -ForEach $arquivosPs1 {
        # Num dicionário com a chave "keys" (os atalhos do Terminal têm), $d.Keys devolve o valor
        # dessa chave. O perfil.ps1 fica de fora: ele não lê o settings.json.
        if ($Nome -like 'tests\*' -or $Nome -eq 'config\perfil.ps1') { return }
        $linhas = @(Select-String -LiteralPath $Caminho -Pattern '\.Keys\b' |
                Where-Object { $_.Line -notmatch '^\s*#' } | ForEach-Object { "linha $($_.LineNumber)" })
        $linhas -join '; ' | Should -BeNullOrEmpty
    }
    It 'o perfil não executa texto como código nem acessa a internet' {
        # São os padrões que os antivírus mais associam a ataques com PowerShell (veja docs\antivirus.md)
        $raiz = Split-Path -Parent $PSScriptRoot
        $proibidos = @('Invoke-Expression', 'iex', 'Invoke-RestMethod', 'irm', 'Invoke-WebRequest', 'iwr', 'curl', 'wget', 'Start-BitsTransfer', 'Add-Type', 'Invoke-Command')
        $achados = @()
        foreach ($arquivo in @(Get-ChildItem -Path (Join-Path $raiz 'config') -File -Filter '*.ps1')) {
            $tokens = $null
            $erros = $null
            $ast = [System.Management.Automation.Language.Parser]::ParseFile($arquivo.FullName, [ref]$tokens, [ref]$erros)
            foreach ($c in $ast.FindAll({ param($no) $no -is [System.Management.Automation.Language.CommandAst] }, $true)) {
                if ($proibidos -contains $c.GetCommandName()) { $achados += ('{0}:{1} {2}' -f $arquivo.Name, $c.Extent.StartLineNumber, $c.GetCommandName()) }
            }
            if ([System.IO.File]::ReadAllText($arquivo.FullName) -match '\[scriptblock\]::Create|DownloadString|EncodedCommand') { $achados += $arquivo.Name }
        }
        $achados -join '; ' | Should -BeNullOrEmpty
    }
    It 'todo .ps1 e .json do perfil está na lista que o instalador copia' {
        $raiz = Split-Path -Parent $PSScriptRoot
        . (Join-Path $raiz 'scripts\lib\terminimal.ps1')
        $lista = Get-TerminimalArquivosConfig
        $pasta = @(Get-ChildItem -Path (Join-Path $raiz 'config') -File | Where-Object { $_.Name -ne 'terminal.json' } | ForEach-Object { $_.Name })
        (@($lista) | Sort-Object) -join ',' | Should -Be (($pasta | Sort-Object) -join ',')
    }
    It 'não tem erros do PSScriptAnalyzer' -Skip:(-not $temAnalisador) {
        $raiz = Split-Path -Parent $PSScriptRoot
        $achados = @(foreach ($pasta in 'scripts', 'config', 'tests') {
                Invoke-ScriptAnalyzer -Path (Join-Path $raiz $pasta) -Recurse -Severity Error
            })
        ($achados | ForEach-Object { "$($_.ScriptName):$($_.Line) $($_.RuleName)" }) -join '; ' | Should -BeNullOrEmpty
    }
}

Describe 'Segurança' {
    It 'a fonte vem de uma versão fixa e tem o SHA-256 conferido' {
        $texto = [System.IO.File]::ReadAllText((Join-Path (Split-Path -Parent $PSScriptRoot) 'scripts\instalar.ps1'))
        $texto | Should -Match "UrlFonte = 'https://github\.com/ryanoasis/nerd-fonts/releases/download/v[\d.]+/GeistMono\.zip'"
        $texto | Should -Match "HashFonte = '[0-9A-F]{64}'"
        $texto | Should -Match 'if \(\$hash -ne \$HashFonte\)'
    }
    It 'nada que fica no computador roda com Bypass (tarefa semanal e limpeza do próximo login)' {
        $raiz = Split-Path -Parent $PSScriptRoot
        foreach ($arquivo in 'scripts\instalar.ps1', 'scripts\lib\terminimal.ps1') {
            [System.IO.File]::ReadAllText((Join-Path $raiz $arquivo)) | Should -Not -Match '-ExecutionPolicy Bypass'
        }
    }
    It 'o nome e o e-mail do Git não passam pelo log' {
        $raiz = Split-Path -Parent $PSScriptRoot
        $achados = @()
        foreach ($arquivo in @(Get-ChildItem -Path (Join-Path $raiz 'scripts') -Recurse -File -Filter '*.ps1')) {
            $achados += @(Select-String -LiteralPath $arquivo.FullName -Pattern '(Invoke-UiCapture|Invoke-Filho|Invoke-ComIndicador).*user\.(name|email)' | ForEach-Object { '{0}:{1}' -f $arquivo.Name, $_.LineNumber })
        }
        $achados -join '; ' | Should -BeNullOrEmpty
    }
    It 'texto vira código só pelo ConvertTo-TerminimalLiteral' {
        # Dobrar só o apóstrofo reto deixa passar as aspas curvas, que o PowerShell também aceita
        $raiz = Split-Path -Parent $PSScriptRoot
        $achados = @()
        foreach ($arquivo in @(Get-ChildItem -Path (Join-Path $raiz 'scripts') -Recurse -File -Filter '*.ps1')) {
            $achados += @(Select-String -LiteralPath $arquivo.FullName -SimpleMatch -Pattern '.Replace("''", "''''")' | ForEach-Object { '{0}:{1}' -f $arquivo.Name, $_.LineNumber })
        }
        $achados -join '; ' | Should -BeNullOrEmpty
    }
}

Describe 'Interface' {
    It 'as linhas fixas do plano cabem na tela' {
        # 78 colunas: 25 até o texto (18 do nome e os espaços) e 53 para ele. Texto que varia usa a Write-Plano
        $raiz = Split-Path -Parent $PSScriptRoot
        $achados = @()
        foreach ($nome in 'instalar.ps1', 'desinstalar.ps1', 'verificar.ps1') {
            $n = 0
            foreach ($linha in [System.IO.File]::ReadAllLines((Join-Path $raiz "scripts\$nome"))) {
                $n++
                foreach ($m in [regex]::Matches($linha, "Write-UiPlanRow '\w+' '([^']+)' \(?'([^']*)'")) {
                    if ($m.Groups[1].Value.Length -gt 18 -or $m.Groups[2].Value.Length -gt 53) { $achados += ('{0}:{1}' -f $nome, $n) }
                }
            }
        }
        $achados -join '; ' | Should -BeNullOrEmpty
    }
}

Describe 'Código' {
    It 'toda função da biblioteca é usada (sem código morto)' {
        $raiz = Split-Path -Parent $PSScriptRoot
        # ui.ps1 é a biblioteca padrão dos scripts de terminal e fica de fora
        $lib = [System.IO.File]::ReadAllText((Join-Path $raiz 'scripts\lib\terminimal.ps1')) + [System.IO.File]::ReadAllText((Join-Path $raiz 'scripts\lib\comandos.ps1'))
        $usos = $lib
        foreach ($arquivo in @(Get-ChildItem -Path (Join-Path $raiz 'scripts') -Filter '*.ps1' -File)) { $usos += [System.IO.File]::ReadAllText($arquivo.FullName) }
        $sobram = @()
        foreach ($m in [regex]::Matches($lib, '(?im)^function\s+([\w-]+)')) {
            $nome = $m.Groups[1].Value
            $vezes = [regex]::Matches($usos, '(?<![\w-])' + [regex]::Escape($nome) + '(?![\w-])').Count
            # a definição conta uma vez; precisa de pelo menos mais um uso
            if ($vezes -lt 2) { $sobram += $nome }
        }
        $sobram -join ', ' | Should -BeNullOrEmpty
    }
    It 'toda função de <_> é chamada' -ForEach @('instalar.ps1', 'desinstalar.ps1', 'verificar.ps1') {
        $raiz = Split-Path -Parent $PSScriptRoot
        $texto = [System.IO.File]::ReadAllText((Join-Path $raiz "scripts\$_"))
        $sobram = @()
        foreach ($m in [regex]::Matches($texto, '(?im)^function\s+([\w-]+)')) {
            $nome = $m.Groups[1].Value
            if ([regex]::Matches($texto, '(?<![\w-])' + [regex]::Escape($nome) + '(?![\w-])').Count -lt 2) { $sobram += $nome }
        }
        $sobram -join ', ' | Should -BeNullOrEmpty
    }
    It 'o settings.json novo é lido de volta antes de ser gravado' {
        $texto = [System.IO.File]::ReadAllText((Join-Path (Split-Path -Parent $PSScriptRoot) 'scripts\instalar.ps1'))
        $confere = $texto.IndexOf('ConvertFrom-TerminimalJson $json')
        $grava = $texto.IndexOf('WriteAllText($caminho, $json')
        $confere | Should -BeGreaterThan 0
        $grava | Should -BeGreaterThan $confere
    }
    It 'os scripts não dependem da pasta tests (a release não tem)' {
        $raiz = Split-Path -Parent $PSScriptRoot
        $achados = @()
        foreach ($arquivo in @(Get-ChildItem -Path (Join-Path $raiz 'scripts') -Recurse -File -Filter '*.ps1')) {
            $n = 0
            foreach ($linha in [System.IO.File]::ReadAllLines($arquivo.FullName)) {
                $n++
                if ($linha -notmatch '^\s*#' -and $linha -match '(?i)\btests[\\/]') { $achados += ('{0}:{1}' -f $arquivo.Name, $n) }
            }
        }
        $achados -join ', ' | Should -BeNullOrEmpty
    }
    It 'a versão é a mesma na biblioteca, no LEIA-ME e no CHANGELOG' {
        $raiz = Split-Path -Parent $PSScriptRoot
        . (Join-Path $raiz 'scripts\lib\terminimal.ps1')
        $versao = Get-TerminimalVersao
        $versao | Should -Match '^\d+\.\d+\.\d+$'
        ([System.IO.File]::ReadAllLines((Join-Path $raiz 'LEIA-ME.txt'))[0]) | Should -BeLike "Terminimal $versao *"
        [System.IO.File]::ReadAllText((Join-Path $raiz 'CHANGELOG.md')) | Should -Match ('(?m)^## \[' + [regex]::Escape($versao) + '\]')
    }
    It 'não sobrou o nome antigo do projeto' {
        $raiz = Split-Path -Parent $PSScriptRoot
        $achados = @()
        foreach ($arquivo in @(Get-ChildItem -Path $raiz -Recurse -File -Include '*.ps1', '*.bat', '*.md', '*.json', '*.yml' | Where-Object { $_.FullName -notmatch '\\(\.git|logs|relatorios)\\' -and $_.Name -ne 'CHANGELOG.md' })) {
            $n = 0
            foreach ($linha in [System.IO.File]::ReadAllLines($arquivo.FullName)) {
                $n++
                if ($linha -match 'Terminal Grafite|TERMINAL_GRAFITE|-Grafite[A-Z]' -and $linha -notmatch 'versão anterior|Até a 1\.0\.0|nome antigo|old name') { $achados += ('{0}:{1}' -f $arquivo.Name, $n) }
            }
        }
        $achados -join ', ' | Should -BeNullOrEmpty
    }
}

Describe 'Atalhos .bat' {
    It '<Nome> só tem caracteres ASCII' -ForEach $arquivosBat {
        @(Get-Bytes $Caminho | Where-Object { $_ -gt 127 }).Count | Should -Be 0
    }
    It '<Nome> usa CRLF' -ForEach $arquivosBat {
        Test-SoCrlf (Get-Bytes $Caminho) | Should -BeTrue
    }
    It '<Nome> não pausa no CI' -ForEach $arquivosBat {
        [System.IO.File]::ReadAllText($Caminho) | Should -Match 'if not defined CI pause'
    }
    It '<Nome> chama o PowerShell com -ExecutionPolicy Bypass' -ForEach $arquivosBat {
        [System.IO.File]::ReadAllText($Caminho) | Should -Match '-ExecutionPolicy Bypass'
    }
}

Describe 'Configuração' {
    It '<Nome> é JSON válido' -ForEach $arquivosJson {
        { [System.IO.File]::ReadAllText($Caminho) | ConvertFrom-Json } | Should -Not -Throw
    }
    It 'o tema do Oh My Posh é da versão 4' {
        $raiz = Split-Path -Parent $PSScriptRoot
        ([System.IO.File]::ReadAllText((Join-Path $raiz 'config\grafite.omp.json')) | ConvertFrom-Json).version | Should -Be 4
    }
    It 'o modelo do Terminal tem esquema, tema e os perfis com GUID' {
        $raiz = Split-Path -Parent $PSScriptRoot
        $m = [System.IO.File]::ReadAllText((Join-Path $raiz 'config\terminal.json')) | ConvertFrom-Json
        @($m.esquemas | Where-Object { $_.name -eq 'Grafite' }).Count | Should -Be 1
        @($m.temas | Where-Object { $_.name -eq 'Grafite' }).Count | Should -Be 1
        @($m.perfis | Where-Object { -not $_.guid }).Count | Should -Be 0
        @($m.atalhos | ForEach-Object { $_.id } | Where-Object { @($m.acoes | ForEach-Object { $_.id }) -notcontains $_ }).Count | Should -Be 0
    }
    It 'o modelo do Terminal tira os atalhos das versões anteriores sem tirar os atuais' {
        $raiz = Split-Path -Parent $PSScriptRoot
        $m = [System.IO.File]::ReadAllText((Join-Path $raiz 'config\terminal.json')) | ConvertFrom-Json
        $atuais = @($m.acoes | ForEach-Object { $_.id })
        @($m.acoesAntigas | Where-Object { $atuais -contains $_ }).Count | Should -Be 0
        @($m.acoesAntigas | Where-Object { $_ -like 'User.Grafite.*' }).Count | Should -BeGreaterThan 0
        @($atuais | Where-Object { $_ -notlike 'User.Terminimal.*' }).Count | Should -Be 0
    }
}
