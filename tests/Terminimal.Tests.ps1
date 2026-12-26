#Requires -Version 5.1
# Testes das funções do instalador (scripts\lib\terminimal.ps1). Não mexem no Windows: o que
# grava arquivos usa a pasta temporária do Pester ($TestDrive).

BeforeAll {
    $script:Raiz = Split-Path -Parent $PSScriptRoot
    . (Join-Path $script:Raiz 'scripts\lib\terminimal.ps1')
    $script:Modelo = ConvertFrom-TerminimalJson ([System.IO.File]::ReadAllText((Join-Path $script:Raiz 'config\terminal.json')))
    $script:Dados = Join-Path $PSScriptRoot 'dados'
    function Read-Dado([string]$Nome) { return [System.IO.File]::ReadAllText((Join-Path $script:Dados $Nome)) }
    function Get-Perfil($Mapa, [string]$Guid) {
        foreach ($p in $Mapa['profiles']['list']) { if ([string]$p['guid'] -eq $Guid) { return $p } }
        return $null
    }
}

Describe 'Remove-TerminimalJsonComments' {
    It 'tira comentários de linha e de bloco' {
        $texto = "// topo`n{ /* bloco */ `"a`": 1 // fim`n}"
        (Remove-TerminimalJsonComments $texto | ConvertFrom-Json).a | Should -Be 1
    }
    It 'mantém // dentro de textos (endereços)' {
        $texto = '{ "url": "https://exemplo.com/a//b" }'
        (Remove-TerminimalJsonComments $texto | ConvertFrom-Json).url | Should -Be 'https://exemplo.com/a//b'
    }
    It 'respeita aspas escapadas' {
        $texto = '{ "a": "x \"// não é comentário\" y" }'
        (Remove-TerminimalJsonComments $texto | ConvertFrom-Json).a | Should -Be 'x "// não é comentário" y'
    }
    It 'tira vírgulas sobrando em objetos e listas' {
        $texto = "{ `"a`": [1, 2, ], `"b`": { `"c`": 3, },`n}"
        $o = Remove-TerminimalJsonComments $texto | ConvertFrom-Json
        @($o.a).Count | Should -Be 2
        $o.b.c | Should -Be 3
    }
    It 'não mexe em vírgula dentro de texto' {
        $texto = '{ "a": "x, }", }'
        (Remove-TerminimalJsonComments $texto | ConvertFrom-Json).a | Should -Be 'x, }'
    }
    It 'lê o settings.json de exemplo com comentários' {
        $m = ConvertFrom-TerminimalJson (Read-Dado 'settings-comentarios.json')
        $m['profiles']['list'].Count | Should -Be 2
        $m['profiles']['list'][0]['icon'] | Should -Be 'https://exemplo.com.br/icone.png'
    }
}

Describe 'ConvertFrom-TerminimalJson e ConvertTo-TerminimalJson' {
    It 'mantém listas de um item e listas vazias como listas' {
        $m = ConvertFrom-TerminimalJson '{ "um": [1], "vazia": [], "obj": [ { "a": 1 } ] }'
        ($m['um'] -is [System.Collections.IList]) | Should -BeTrue
        $m['um'].Count | Should -Be 1
        $m['vazia'].Count | Should -Be 0
        $json = ConvertTo-TerminimalJson $m
        $json | Should -Match '"um": \[ 1 \]'
        $json | Should -Match '"vazia": \[\]'
        (ConvertFrom-TerminimalJson $json)['obj'][0]['a'] | Should -Be 1
    }
    It 'não confunde a chave "keys" com a lista de chaves' {
        $json = ConvertTo-TerminimalJson (ConvertFrom-TerminimalJson '{ "id": "User.copy", "keys": "ctrl+c" }')
        $volta = ConvertFrom-TerminimalJson $json
        $volta['id'] | Should -Be 'User.copy'
        $volta['keys'] | Should -Be 'ctrl+c'
        $json | Should -Not -Match '"ctrl\+c": null'
    }
    It 'devolve dicionários na ordem do arquivo' {
        $m = ConvertFrom-TerminimalJson '{ "z": 1, "a": 2, "m": 3 }'
        @($m.get_Keys()) -join ',' | Should -Be 'z,a,m'
    }
    It 'conserva acentos, emoji e caracteres especiais' {
        $m = [ordered]@{ texto = 'Sustentação · 🚀 <tag> & "aspas" \ barra'; quebra = "a`nb" }
        $json = ConvertTo-TerminimalJson $m
        $json | Should -Not -Match '\\u003c'
        $volta = ConvertFrom-TerminimalJson $json
        $volta['texto'] | Should -Be $m.texto
        $volta['quebra'] | Should -Be "a`nb"
    }
    It 'escreve números com ponto, mesmo em português' {
        $antes = [Threading.Thread]::CurrentThread.CurrentCulture
        try {
            [Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]'pt-BR'
            ConvertTo-TerminimalJson ([ordered]@{ a = 1.25; b = 11; c = [decimal]0.35 }) | Should -Match '"a": 1\.25,\s+"b": 11,\s+"c": 0\.35'
        }
        finally { [Threading.Thread]::CurrentThread.CurrentCulture = $antes }
    }
    It 'escreve true, false e null' {
        $json = ConvertTo-TerminimalJson ([ordered]@{ s = $true; n = $false; v = $null })
        $json | Should -Match '"s": true'
        $json | Should -Match '"n": false'
        $json | Should -Match '"v": null'
    }
    It 'dá o mesmo texto para o número lido como inteiro ou decimal' {
        (ConvertTo-TerminimalJson (ConvertFrom-TerminimalJson '{ "a": 11.0 }')) | Should -Be (ConvertTo-TerminimalJson (ConvertFrom-TerminimalJson '{ "a": 11 }'))
    }
}

Describe 'Merge-TerminimalSettings' {
    It 'cria uma configuração completa do zero' {
        $r = Merge-TerminimalSettings $null $script:Modelo
        $r['theme'] | Should -Be 'Grafite'
        $r['defaultProfile'] | Should -Be '{574e775e-4f2a-5b96-ac1e-a2962a402336}'
        @($r['schemes'] | Where-Object { $_['name'] -eq 'Grafite' }).Count | Should -Be 1
        $ps = Get-Perfil $r '{574e775e-4f2a-5b96-ac1e-a2962a402336}'
        $ps['name'] | Should -Be 'PowerShell'
        $ps['source'] | Should -Be 'Windows.Terminal.PowershellCore'
        $ps.Contains('seNovo') | Should -BeFalse
        $r['profiles']['defaults']['font']['face'] | Should -Match 'GeistMono Nerd Font'
        $r['newTabMenu'][0]['profile'] | Should -Be '{574e775e-4f2a-5b96-ac1e-a2962a402336}'
        (ConvertTo-TerminimalJson $r) | Should -Not -Match '\{POWERSHELL\}'
    }
    It 'mantém o que é do usuário' {
        $atual = ConvertFrom-TerminimalJson (Read-Dado 'settings-comentarios.json')
        $r = Merge-TerminimalSettings $atual $script:Modelo
        (Get-Perfil $r '{2c4de342-38b7-51cf-b940-2309a097f518}')['name'] | Should -Be 'Ubuntu'
        $r['wordDelimiters'] | Should -Be $atual['wordDelimiters']
        @($r['schemes'] | Where-Object { $_['name'] -eq 'Meu Esquema' }).Count | Should -Be 1
        @($r['actions'] | Where-Object { $_['id'] -eq 'User.copy.644BA8F2' }).Count | Should -Be 1
        @($r['keybindings'] | Where-Object { $_['keys'] -eq 'ctrl+c' }).Count | Should -Be 1
    }
    It 'completa o perfil do PowerShell sem perder as chaves do usuário' {
        $atual = ConvertFrom-TerminimalJson (Read-Dado 'settings-comentarios.json')
        $ps = Get-Perfil (Merge-TerminimalSettings $atual $script:Modelo) '{574e775e-4f2a-5b96-ac1e-a2962a402336}'
        $ps['icon'] | Should -Be 'https://exemplo.com.br/icone.png'
        $ps['commandline'] | Should -Be 'pwsh.exe -NoLogo'
        $ps.Contains('seNovo') | Should -BeFalse
    }
    It 'usa o GUID do PowerShell 7 que o Terminal gerou nesta máquina' {
        $atual = ConvertFrom-TerminimalJson '{ "profiles": { "list": [ { "guid": "{11111111-2222-3333-4444-555555555555}", "name": "PowerShell", "source": "Windows.Terminal.PowershellCore" } ] } }'
        $r = Merge-TerminimalSettings $atual $script:Modelo
        $r['defaultProfile'] | Should -Be '{11111111-2222-3333-4444-555555555555}'
        $r['newTabMenu'][0]['profile'] | Should -Be '{11111111-2222-3333-4444-555555555555}'
        Get-Perfil $r '{574e775e-4f2a-5b96-ac1e-a2962a402336}' | Should -BeNullOrEmpty
    }
    It 'troca o esquema Grafite antigo em vez de duplicar' {
        $atual = ConvertFrom-TerminimalJson (Read-Dado 'settings-comentarios.json')
        $r = Merge-TerminimalSettings $atual $script:Modelo
        $grafite = @($r['schemes'] | Where-Object { $_['name'] -eq 'Grafite' })
        $grafite.Count | Should -Be 1
        $grafite[0]['background'] | Should -Not -Be '#123456'
    }
    It 'tira atalhos do usuário que usam as mesmas teclas' {
        $atual = ConvertFrom-TerminimalJson (Read-Dado 'settings-comentarios.json')
        $r = Merge-TerminimalSettings $atual $script:Modelo
        $z = @($r['keybindings'] | Where-Object { $_['keys'] -eq 'ctrl+shift+z' })
        $z.Count | Should -Be 1
        $z[0]['id'] | Should -Be 'User.Terminimal.ZoomPainel'
        $foco = @($r['actions'] | Where-Object { $_['command'] -eq 'toggleFocusMode' })
        $foco.Count | Should -Be 1
        $foco[0]['keys'] | Should -Be 'f11'
    }
    It 'tira as ações antigas do guia' {
        $atual = ConvertFrom-TerminimalJson (Read-Dado 'settings-comentarios.json')
        $json = ConvertTo-TerminimalJson (Merge-TerminimalSettings $atual $script:Modelo)
        $json | Should -Not -Match '"User\.ZoomPainel"'
    }
    It 'é idempotente' {
        foreach ($nome in 'settings-comentarios.json', 'settings-antigo.json') {
            $uma = Merge-TerminimalSettings (ConvertFrom-TerminimalJson (Read-Dado $nome)) $script:Modelo
            $duas = Merge-TerminimalSettings $uma $script:Modelo
            ConvertTo-TerminimalJson $duas | Should -Be (ConvertTo-TerminimalJson $uma)
        }
        $zero = Merge-TerminimalSettings $null $script:Modelo
        ConvertTo-TerminimalJson (Merge-TerminimalSettings $zero $script:Modelo) | Should -Be (ConvertTo-TerminimalJson $zero)
    }
    It 'aceita o formato antigo, com profiles como lista' {
        $r = Merge-TerminimalSettings (ConvertFrom-TerminimalJson (Read-Dado 'settings-antigo.json')) $script:Modelo
        ($r['profiles'] -is [System.Collections.IDictionary]) | Should -BeTrue
        (Get-Perfil $r '{0caa0dad-35be-5f56-a8ff-afceeeaa6101}')['name'] | Should -Be 'Prompt de Comando'
        (Get-Perfil $r '{61c54bbd-c2c6-5271-96e7-009a87ff44bf}')['name'] | Should -Be 'Windows PowerShell'
    }
    It 'abre sempre do zero, qualquer que seja o valor de antes (<_>)' -ForEach @('persistedWindowLayout', 'persistedLayoutAndContent', 'persistedLayout', 'defaultProfile') {
        $atual = ConvertFrom-TerminimalJson ('{ "firstWindowPreference": "' + $_ + '" }')
        (Merge-TerminimalSettings $atual $script:Modelo)['firstWindowPreference'] | Should -Be 'defaultProfile'
        (Merge-TerminimalSettings $null $script:Modelo)['firstWindowPreference'] | Should -Be 'defaultProfile'
    }
    It 'deixa a barra de rolagem sempre visível' {
        $atual = ConvertFrom-TerminimalJson '{ "profiles": { "defaults": { "scrollbarState": "hidden" }, "list": [] } }'
        (Merge-TerminimalSettings $atual $script:Modelo)['profiles']['defaults']['scrollbarState'] | Should -Be 'always'
        (Merge-TerminimalSettings $null $script:Modelo)['profiles']['defaults']['scrollbarState'] | Should -Be 'always'
    }
    It 'só define a pasta inicial de Projetos e Trabalho em perfis novos' {
        $novo = Merge-TerminimalSettings $null $script:Modelo
        (Get-Perfil $novo '{fcfa3686-6a35-4c97-aa3d-85520e834973}')['startingDirectory'] | Should -Be '%USERPROFILE%\Projetos'
        $atual = ConvertFrom-TerminimalJson '{ "profiles": { "list": [ { "guid": "{fcfa3686-6a35-4c97-aa3d-85520e834973}", "name": "Projetos", "startingDirectory": "C:\\Projects" } ] } }'
        $r = Merge-TerminimalSettings $atual $script:Modelo
        (Get-Perfil $r '{fcfa3686-6a35-4c97-aa3d-85520e834973}')['startingDirectory'] | Should -Be 'C:\Projects'
        (Get-Perfil $r '{24e68644-9a30-4516-96b9-2a97c37df636}')['startingDirectory'] | Should -Be '%USERPROFILE%\Trabalho'
        $pastas = Get-TerminimalPastasUsadas @('C:\Users\Ana\Projetos', 'C:\Users\Ana\Trabalho') @($r)
        @($pastas) -join ',' | Should -Be 'C:\Users\Ana\Trabalho'
        $pastas = Get-TerminimalPastasUsadas @('C:\Users\Ana\Projetos', 'C:\Users\Ana\Trabalho') @($novo)
        @($pastas).Count | Should -Be 2
    }
    It 'não repete fontes de perfis desligadas' {
        $r = Merge-TerminimalSettings (ConvertFrom-TerminimalJson (Read-Dado 'settings-comentarios.json')) $script:Modelo
        @($r['disabledProfileSources'] | Where-Object { $_ -eq 'Windows.Terminal.Azure' }).Count | Should -Be 1
    }
    It 'não altera o objeto recebido' {
        $atual = ConvertFrom-TerminimalJson (Read-Dado 'settings-comentarios.json')
        $antes = ConvertTo-TerminimalJson $atual
        $null = Merge-TerminimalSettings $atual $script:Modelo
        ConvertTo-TerminimalJson $atual | Should -Be $antes
    }
}

Describe 'Atualização a partir da 1.0.0' {
    It 'troca os atalhos User.Grafite.* pelos User.Terminimal.*' {
        $atual = ConvertFrom-TerminimalJson '{ "actions": [ { "command": "togglePaneZoom", "id": "User.Grafite.ZoomPainel" } ], "keybindings": [ { "id": "User.Grafite.ZoomPainel", "keys": "ctrl+shift+z" } ] }'
        $r = Merge-TerminimalSettings $atual $script:Modelo
        $json = ConvertTo-TerminimalJson $r
        $json | Should -Not -Match 'User\.Grafite\.'
        @($r['keybindings'] | Where-Object { $_['keys'] -eq 'ctrl+shift+z' }).Count | Should -Be 1
        @($r['actions'] | Where-Object { $_['id'] -eq 'User.Terminimal.ZoomPainel' }).Count | Should -Be 1
    }
    It 'aceita profiles sem lista' {
        $r = Merge-TerminimalSettings (ConvertFrom-TerminimalJson '{ "profiles": {} }') $script:Modelo
        ($r['profiles']['list'] -is [System.Collections.IList]) | Should -BeTrue
        $r['profiles']['list'].Count | Should -BeGreaterThan 0
    }
}

Describe 'Move-TerminimalDadosAntigos' {
    BeforeEach {
        $script:Caixa = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $script:C = @{ Dados = (Join-Path $script:Caixa 'novos'); DadosAntigos = (Join-Path $script:Caixa 'antigos') }
    }
    It 'não faz nada sem a pasta antiga' {
        Move-TerminimalDadosAntigos $script:C | Should -Be 0
        $script:C.Dados | Should -Not -Exist
    }
    It 'move a pasta inteira quando a nova não existe' {
        New-Item -ItemType Directory -Path (Join-Path $script:C.DadosAntigos 'backups\2026-01-01_000000') -Force | Out-Null
        Move-TerminimalDadosAntigos $script:C | Should -Be 1
        Join-Path $script:C.Dados 'backups\2026-01-01_000000' | Should -Exist
        $script:C.DadosAntigos | Should -Not -Exist
    }
    It 'junta só os backups que faltam quando as duas existem' {
        New-Item -ItemType Directory -Path (Join-Path $script:C.DadosAntigos 'backups\a') -Force | Out-Null
        New-Item -ItemType Directory -Path (Join-Path $script:C.DadosAntigos 'backups\b') -Force | Out-Null
        New-Item -ItemType Directory -Path (Join-Path $script:C.Dados 'backups\b') -Force | Out-Null
        Move-TerminimalDadosAntigos $script:C | Should -Be 1
        Join-Path $script:C.Dados 'backups\a' | Should -Exist
    }
}

Describe 'Test-TerminimalIgual' {
    It 'ignora a ordem das chaves e as chaves com null' {
        $a = ConvertFrom-TerminimalJson '{ "type": "profile", "profile": "{x}" }'
        $b = ConvertFrom-TerminimalJson '{ "icon": null, "profile": "{x}", "type": "profile" }'
        Test-TerminimalIgual $a $b | Should -BeTrue
    }
    It 'compara números pelo valor' {
        Test-TerminimalIgual (ConvertFrom-TerminimalJson '{ "a": 11 }') (ConvertFrom-TerminimalJson '{ "a": 11.0 }') | Should -BeTrue
    }
    It 'acha diferenças em valores, listas e tipos' {
        Test-TerminimalIgual (ConvertFrom-TerminimalJson '{ "a": "x" }') (ConvertFrom-TerminimalJson '{ "a": "X" }') | Should -BeFalse
        Test-TerminimalIgual (ConvertFrom-TerminimalJson '{ "a": [1, 2] }') (ConvertFrom-TerminimalJson '{ "a": [2, 1] }') | Should -BeFalse
        Test-TerminimalIgual (ConvertFrom-TerminimalJson '{ "a": [1] }') (ConvertFrom-TerminimalJson '{ "a": 1 }') | Should -BeFalse
        Test-TerminimalIgual (ConvertFrom-TerminimalJson '{ "a": true }') (ConvertFrom-TerminimalJson '{ "a": "true" }') | Should -BeFalse
        Test-TerminimalIgual (ConvertFrom-TerminimalJson '{ "a": 1 }') (ConvertFrom-TerminimalJson '{ "a": 1, "b": 2 }') | Should -BeFalse
    }
    It 'atualiza o settings.json da 1.1.0, já regravado pelo Terminal, mudando só a barra e a abertura' {
        # O arquivo real de um PC com a 1.1.0: o Terminal reordenou tudo e trocou o nome do valor que
        # ligava a restauração (persistedWindowLayout virou persistedLayoutAndContent)
        $regravado = ConvertFrom-TerminimalJson (Read-Dado 'settings-regravado.json')
        $regravado['firstWindowPreference'] | Should -Be 'persistedLayoutAndContent'
        $regravado['profiles']['defaults']['scrollbarState'] | Should -Be 'hidden'
        $r = Merge-TerminimalSettings $regravado $script:Modelo
        Test-TerminimalIgual $r $regravado | Should -BeFalse
        $regravado['firstWindowPreference'] = 'defaultProfile'
        $regravado['profiles']['defaults']['scrollbarState'] = 'always'
        Test-TerminimalIgual $r $regravado | Should -BeTrue
    }
    It 'reconhece como em dia o settings.json que o Terminal regravou (atalhos em outra ordem, valores padrão a mais)' {
        # O mesmo arquivo, com os valores da 1.2.0
        $regravado = ConvertFrom-TerminimalJson (Read-Dado 'settings-regravado.json')
        $regravado['firstWindowPreference'] = 'defaultProfile'
        $regravado['profiles']['defaults']['scrollbarState'] = 'always'
        Test-TerminimalIgual (Merge-TerminimalSettings $regravado $script:Modelo) $regravado | Should -BeTrue
        $uma = Merge-TerminimalSettings $regravado $script:Modelo
        ConvertTo-TerminimalJson (Merge-TerminimalSettings $uma $script:Modelo) | Should -Be (ConvertTo-TerminimalJson $uma)
    }
    It 'junta por cima sem perder o que só o arquivo tem' {
        $existente = ConvertFrom-TerminimalJson '{ "tab": { "a": 1, "b": 2 }, "lista": [ { "x": 1, "y": 2 } ], "curta": [ 1, 2 ] }'
        $novo = ConvertFrom-TerminimalJson '{ "tab": { "a": 9 }, "lista": [ { "x": 5 } ], "curta": [ 3 ] }'
        $r = Merge-TerminimalProfundo $existente $novo
        $r['tab']['a'] | Should -Be 9
        $r['tab']['b'] | Should -Be 2
        $r['lista'][0]['x'] | Should -Be 5
        $r['lista'][0]['y'] | Should -Be 2
        @($r['curta']).Count | Should -Be 1
        $existente['tab']['a'] | Should -Be 1
    }
    It 'reconhece como igual o settings.json reescrito em outra ordem' {
        $uma = Merge-TerminimalSettings (ConvertFrom-TerminimalJson (Read-Dado 'settings-comentarios.json')) $script:Modelo
        $menu = $uma['newTabMenu'][0]
        $reordenado = [ordered]@{ icon = $null; profile = $menu['profile']; type = $menu['type'] }
        $copia = ConvertTo-TerminimalMapa $uma
        $copia['newTabMenu'][0] = $reordenado
        Test-TerminimalIgual (Merge-TerminimalSettings $copia $script:Modelo) $copia | Should -BeTrue
    }
}

Describe 'Códigos do winget' {
    It '<Codigo> vira <Esperado>' -ForEach @(
        @{ Codigo = 0; Esperado = 'ok' }
        @{ Codigo = -1978335189; Esperado = 'ja-instalado' }
        @{ Codigo = -1978335135; Esperado = 'ja-instalado' }
        @{ Codigo = -1978334967; Esperado = 'reiniciar' }
        @{ Codigo = -1978334969; Esperado = 'rede' }
        @{ Codigo = -1978334961; Esperado = 'politica' }
        @{ Codigo = -1978334975; Esperado = 'em-uso' }
        @{ Codigo = -1978334973; Esperado = 'em-uso' }
        @{ Codigo = -1978334959; Esperado = 'em-uso' }
        @{ Codigo = -1978334963; Esperado = 'ja-instalado' }
        @{ Codigo = -1978334962; Esperado = 'ja-instalado' }
        @{ Codigo = -1978334965; Esperado = 'reiniciar' }
        @{ Codigo = -1978335174; Esperado = 'politica' }
        @{ Codigo = -1978335215; Esperado = 'hash' }
        @{ Codigo = -1978334957; Esperado = 'sem-suporte' }
        @{ Codigo = -1978335163; Esperado = 'fonte' }
        @{ Codigo = 1; Esperado = 'erro' }
    ) {
        Get-TerminimalResultadoWinget $Codigo | Should -Be $Esperado
    }
    It 'considera sucesso só ok, já instalado e reiniciar' {
        Test-TerminimalSucessoWinget 'ok' | Should -BeTrue
        Test-TerminimalSucessoWinget 'ja-instalado' | Should -BeTrue
        Test-TerminimalSucessoWinget 'reiniciar' | Should -BeTrue
        Test-TerminimalSucessoWinget 'rede' | Should -BeFalse
        Test-TerminimalSucessoWinget 'erro' | Should -BeFalse
    }
    It 'sempre diz o que fazer (<_>)' -ForEach @('rede', 'politica', 'nao-encontrado', 'cancelado', 'em-uso', 'fonte', 'disco', 'reiniciar-antes', 'hash', 'sem-suporte', 'erro') {
        Get-TerminimalDicaWinget $_ 'Git.Git' | Should -Not -BeNullOrEmpty
    }
}

Describe 'Perfil do PowerShell' {
    It 'reconhece a linha que carrega o perfil.ps1' {
        Test-TerminimalPonteiro '. "$HOME\.config\terminal\perfil.ps1"' | Should -BeTrue
        Test-TerminimalPonteiro "Set-Alias x y`r`n  . 'C:\x\perfil.ps1'  `r`n" | Should -BeTrue
    }
    It 'aceita caminhos com apóstrofo, espaço e &' {
        Test-TerminimalPonteiro '. "C:\Users\Ana D''Ávila & cia\.config\terminal\perfil.ps1"' | Should -BeTrue
        Test-TerminimalPonteiro ". 'C:\Users\Ana D''Ávila\perfil.ps1'" | Should -BeTrue
        Test-TerminimalPonteiro (New-TerminimalPonteiro "D:\Ana D'Ávila & cia") | Should -BeTrue
    }
    It 'não confunde com outras linhas' {
        Test-TerminimalPonteiro '# . "$HOME\.config\terminal\perfil.ps1"' | Should -BeFalse
        Test-TerminimalPonteiro 'Import-Module posh-git' | Should -BeFalse
        Test-TerminimalPonteiro '' | Should -BeFalse
    }
    It 'gera uma linha que ele mesmo reconhece' {
        $casa = [Environment]::GetFolderPath('UserProfile')
        $linha = New-TerminimalPonteiro (Join-Path $casa '.config\terminal')
        $linha | Should -Be '. "$HOME\.config\terminal\perfil.ps1"'
        Test-TerminimalPonteiro $linha | Should -BeTrue
        Test-TerminimalPonteiro (New-TerminimalPonteiro 'D:\Config') | Should -BeTrue
    }
    It 'um caminho com $ não vira variável nem comando' {
        New-TerminimalPonteiro 'D:\Config $(calc)' | Should -Be ". 'D:\Config `$(calc)\perfil.ps1'"
        $casa = [Environment]::GetFolderPath('UserProfile')
        New-TerminimalPonteiro (Join-Path $casa '$(calc)') | Should -BeLike ". '*'"
    }
}

Describe 'Git antigo' {
    It '<Versao>: zdiff3 <Aceita>' -ForEach @(
        @{ Versao = 'git version 2.52.0.windows.1'; Aceita = $true }
        @{ Versao = 'git version 2.35.0'; Aceita = $true }
        @{ Versao = 'git version 2.34.1.windows.1'; Aceita = $false }
        @{ Versao = 'git version 3.0.0'; Aceita = $true }
        @{ Versao = ''; Aceita = $false }
    ) {
        Test-TerminimalGitZdiff3 $Versao | Should -Be $Aceita
    }
}

Describe 'ConvertTo-TerminimalLiteral' {
    It 'devolve um texto só, com o mesmo conteúdo: <Caso>' -ForEach @(
        @{ Caso = 'simples'; Texto = 'Ana' }
        @{ Caso = 'apóstrofo reto'; Texto = "D'Ávila" }
        @{ Caso = 'aspa curva direita'; Texto = 'D' + [char]0x2019 + 'Ávila' }
        @{ Caso = 'aspa curva com comando'; Texto = 'x' + [char]0x2019 + '; Start-Process calc; ' + [char]0x2018 }
        @{ Caso = 'as outras aspas'; Texto = 'a' + [char]0x201A + 'b' + [char]0x201B + 'c' }
        @{ Caso = 'cifrão e crase'; Texto = '$(calc) `n "x"' }
        @{ Caso = 'vazio'; Texto = '' }
    ) {
        $tokens = $null
        $erros = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseInput((ConvertTo-TerminimalLiteral $Texto), [ref]$tokens, [ref]$erros)
        @($erros).Count | Should -Be 0
        $textos = @($ast.FindAll({ param($no) $no -is [System.Management.Automation.Language.StringConstantExpressionAst] }, $true))
        $textos.Count | Should -Be 1
        $textos[0].Value | Should -BeExactly $Texto
        @($ast.FindAll({ param($no) $no -is [System.Management.Automation.Language.CommandAst] }, $true)).Count | Should -Be 0
    }
}

Describe 'Desinstalação' {
    It 'tira só a linha que carrega o perfil.ps1' {
        $texto = "Set-Alias ll Get-ChildItem`r`n. `"`$HOME\.config\terminal\perfil.ps1`"`r`n`$x = 1`r`n"
        $r = Remove-TerminimalPonteiro $texto
        $r.Removidas | Should -Be 1
        $r.Texto | Should -Be "Set-Alias ll Get-ChildItem`r`n`$x = 1"
    }
    It 'devolve vazio quando o perfil só carregava o Terminimal' {
        $r = Remove-TerminimalPonteiro ((New-TerminimalPonteiro "D:\Ana D'Ávila & cia") + "`r`n`r`n")
        $r.Removidas | Should -Be 1
        $r.Texto | Should -Be ''
    }
    It 'reconhece o settings.json com o Terminimal' {
        $junto = Merge-TerminimalSettings $null $script:Modelo
        Test-TerminimalSettingsDoTerminimal $junto | Should -BeTrue
        $antigo = ConvertFrom-TerminimalJson '{ "actions": [ { "command": "find", "id": "User.Grafite.Busca" } ] }'
        Test-TerminimalSettingsDoTerminimal $antigo | Should -BeTrue
    }
    It 'deixa em paz o settings.json sem o Terminimal' {
        $padrao = ConvertFrom-TerminimalJson '{ "theme": "dark", "schemes": [ { "name": "Campbell" } ], "actions": [ { "command": "find", "id": "User.find" } ] }'
        Test-TerminimalSettingsDoTerminimal $padrao | Should -BeFalse
        Test-TerminimalSettingsDoTerminimal $null | Should -BeFalse
    }
    It 'volta as chaves do Git para o valor guardado no backup' {
        $atual = [ordered]@{ 'core.pager' = 'delta'; 'merge.conflictStyle' = 'zdiff3' }
        $original = [ordered]@{ 'core.pager' = 'less'; 'merge.conflictStyle' = $null; 'delta.navigate' = $null }
        $m = Get-TerminimalGitDesfazer $atual $original
        $m['core.pager'] | Should -Be 'less'
        $m.Contains('merge.conflictStyle') | Should -BeTrue
        $m['merge.conflictStyle'] | Should -BeNullOrEmpty
        $m.Contains('delta.navigate') | Should -BeFalse
    }
    It 'sem backup, apaga só as chaves do Git que ainda têm o valor do Terminimal' {
        $atual = [ordered]@{ 'core.pager' = 'delta'; 'delta.syntax-theme' = 'Dracula' }
        $m = Get-TerminimalGitDesfazer $atual $null
        $m.Contains('core.pager') | Should -BeTrue
        $m.Contains('delta.syntax-theme') | Should -BeFalse
        $m.Count | Should -Be 1
    }
    It 'acha os módulos e só os arquivos da GeistMono' {
        $modulos = Join-Path $TestDrive 'mods'
        New-Item -ItemType Directory -Path (Join-Path $modulos 'PSFzf\2.7.12'), (Join-Path $modulos 'Outro') -Force | Out-Null
        $achados = Get-TerminimalModulosInstalados @($modulos, (Join-Path $TestDrive 'nao-existe'))
        @($achados).Count | Should -Be 1
        (Split-Path -Leaf $achados[0]) | Should -Be 'PSFzf'
        $fontes = Join-Path $TestDrive 'fontes'
        New-Item -ItemType Directory -Path $fontes -Force | Out-Null
        foreach ($n in 'GeistMonoNerdFont-Regular.otf', 'GeistMonoNerdFontMono-Bold.ttf', 'JetBrainsMono-Regular.ttf', 'GeistMonoNerdFont.txt') { Set-Content -LiteralPath (Join-Path $fontes $n) -Value 'x' }
        $arquivos = Get-TerminimalArquivosFonte $fontes
        $nomes = @($arquivos | ForEach-Object { Split-Path -Leaf $_ })
        $nomes.Count | Should -Be 2
        $nomes | Should -Contain 'GeistMonoNerdFont-Regular.otf'
        $nomes | Should -Contain 'GeistMonoNerdFontMono-Bold.ttf'
        $nenhum = Get-TerminimalArquivosFonte (Join-Path $TestDrive 'nao-existe')
        $nenhum.Count | Should -Be 0
    }
    It 'apaga uma pasta sem seguir os links que estão nela' {
        $fora = Join-Path $TestDrive 'de-fora'
        $pasta = Join-Path $TestDrive 'para-apagar'
        New-Item -ItemType Directory -Path $fora, (Join-Path $pasta 'sub') -Force | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $fora 'meu.txt'), 'x')
        [System.IO.File]::WriteAllText((Join-Path $pasta 'sub\a.txt'), 'x')
        $null = New-Item -ItemType Junction -Path (Join-Path $pasta 'sub\atalho') -Target $fora
        Remove-TerminimalArvore $pasta
        $pasta | Should -Not -Exist
        Join-Path $fora 'meu.txt' | Should -Exist
        # A própria pasta sendo um link: sai só o link
        $link = Join-Path $TestDrive 'link'
        $null = New-Item -ItemType Junction -Path $link -Target $fora
        Remove-TerminimalArvore $link
        $link | Should -Not -Exist
        Join-Path $fora 'meu.txt' | Should -Exist
    }
    It 'sabe quais programas o Terminimal instalou' {
        $raiz = Join-Path $TestDrive ('programas-' + [guid]::NewGuid().ToString('N'))
        $itens = @(@{ Nome = 'A'; Origem = (Join-Path $TestDrive 'nao-existe') })
        $null = New-TerminimalBackup -Raiz $raiz -Itens $itens -Extra ([ordered]@{ programas = @('ajeetdsouza.zoxide') })
        $null = New-TerminimalBackup -Raiz $raiz -Itens $itens -Extra ([ordered]@{ programas = @() })
        $null = New-TerminimalBackup -Raiz $raiz -Itens $itens -Extra ([ordered]@{ programas = @('jqlang.jq', 'Git.Git') })
        $lidos = Get-TerminimalBackups $raiz
        $r = Get-TerminimalProgramasInstalados $lidos
        $r.Conhecido | Should -BeTrue
        (@($r.Ids) | Sort-Object) -join ',' | Should -Be 'ajeetdsouza.zoxide,Git.Git,jqlang.jq'
        # Uma instalação de antes da 1.2.0 não anotou: não dá para saber
        $null = New-TerminimalBackup -Raiz $raiz -Itens $itens -Extra @{ tarefaExistia = $true }
        $lidos = Get-TerminimalBackups $raiz
        (Get-TerminimalProgramasInstalados $lidos).Conhecido | Should -BeFalse
        (Get-TerminimalProgramasInstalados @()).Conhecido | Should -BeFalse
    }
    It 'anota um programa por vez, sem repetir e sem mudar o resto do manifesto' {
        $raiz = Join-Path $TestDrive ('anota-' + [guid]::NewGuid().ToString('N'))
        $itens = @(@{ Nome = 'A'; Origem = (Join-Path $TestDrive 'nao-existe') })
        $pasta = New-TerminimalBackup -Raiz $raiz -Itens $itens -Extra ([ordered]@{ tarefaExistia = $true; programas = @() })
        $lidos = Get-TerminimalBackups $raiz
        $criado = $lidos[0].Criado
        (Get-TerminimalProgramasInstalados $lidos).Conhecido | Should -BeTrue
        foreach ($id in @('jqlang.jq', 'Git.Git', 'jqlang.jq')) { Add-TerminimalProgramaInstalado $pasta $id }
        $lidos = Get-TerminimalBackups $raiz
        $r = Get-TerminimalProgramasInstalados $lidos
        (@($r.Ids) | Sort-Object) -join ',' | Should -Be 'Git.Git,jqlang.jq'
        $lidos[0].Criado | Should -Be $criado
        @($lidos[0].Itens).Count | Should -Be 1
        $lidos[0].Extra['tarefaExistia'] | Should -BeTrue
    }
    It 'agenda e cancela a limpeza do próximo login (pasta de teste)' {
        $antes = $env:TERMINIMAL_SANDBOX
        try {
            $env:TERMINIMAL_SANDBOX = Join-Path $TestDrive "limpeza D'Ávila"
            $c = Get-TerminimalCaminhos
            Register-TerminimalLimpeza $c @((Join-Path $c.Fontes "GeistMonoNerdFont-Regular.otf"), (Join-Path $c.Sandbox "módulo D'Ávila"))
            Test-Path -LiteralPath $c.Limpeza | Should -BeTrue
            $texto = [System.IO.File]::ReadAllText($c.Limpeza)
            $texto | Should -Match 'GeistMonoNerdFont-Regular\.otf'
            $texto | Should -Match "módulo D''Ávila"
            $tokens = $null
            $erros = $null
            $null = [System.Management.Automation.Language.Parser]::ParseInput($texto, [ref]$tokens, [ref]$erros)
            @($erros).Count | Should -Be 0
            Stop-TerminimalLimpeza $c | Should -BeTrue
            Test-Path -LiteralPath $c.Limpeza | Should -BeFalse
            Stop-TerminimalLimpeza $c | Should -BeFalse
        }
        finally { $env:TERMINIMAL_SANDBOX = $antes }
    }
    It 'consulta a política de scripts só com aspas simples' {
        (Get-TerminimalConsultaPolitica).Contains('"') | Should -BeFalse
        $tokens = $null
        $erros = $null
        $null = [System.Management.Automation.Language.Parser]::ParseInput((Get-TerminimalConsultaPolitica), [ref]$tokens, [ref]$erros)
        @($erros).Count | Should -Be 0
    }
}

Describe 'Backup e desfazer' {
    BeforeEach {
        $script:Pasta = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $script:Pasta | Out-Null
        $script:A = Join-Path $script:Pasta 'a.json'
        $script:B = Join-Path $script:Pasta 'sub\b.ps1'
        [System.IO.File]::WriteAllText($script:A, 'original ç')
        $script:RaizBackups = Join-Path $script:Pasta 'backups'
    }
    It 'guarda o que existe e lembra o que não existia' {
        $pasta = New-TerminimalBackup -Raiz $script:RaizBackups -Itens @(@{ Nome = 'A'; Origem = $script:A }, @{ Nome = 'B'; Origem = $script:B }) -Extra @{ tarefaExistia = $false }
        Test-Path (Join-Path $pasta 'manifesto.json') | Should -BeTrue
        $lista = Get-TerminimalBackups $script:RaizBackups
        $lista.Count | Should -Be 1
        $lista[0].Tipo | Should -Be 'instalacao'
        $lista[0].Itens[0]['existia'] | Should -BeTrue
        $lista[0].Itens[1]['existia'] | Should -BeFalse
        $lista[0].Extra['tarefaExistia'] | Should -BeFalse
    }
    It 'volta os arquivos como estavam' {
        $null = New-TerminimalBackup -Raiz $script:RaizBackups -Itens @(@{ Nome = 'A'; Origem = $script:A }, @{ Nome = 'B'; Origem = $script:B })
        [System.IO.File]::WriteAllText($script:A, 'mudado')
        New-Item -ItemType Directory -Path (Split-Path $script:B) -Force | Out-Null
        [System.IO.File]::WriteAllText($script:B, 'novo')
        $cadeia = Get-TerminimalCadeiaDesfazer (Get-TerminimalBackups $script:RaizBackups)
        $acoes = Restore-TerminimalArquivos (Get-TerminimalItensOriginais $cadeia)
        [System.IO.File]::ReadAllText($script:A) | Should -Be 'original ç'
        Test-Path $script:B | Should -BeFalse
        @($acoes | ForEach-Object { $_.Acao }) -join ',' | Should -Be 'restaurado,removido'
    }
    It 'volta ao estado de antes da primeira instalação' {
        $itens = @(@{ Nome = 'A'; Origem = $script:A })
        $null = New-TerminimalBackup -Raiz $script:RaizBackups -Itens $itens
        [System.IO.File]::WriteAllText($script:A, 'primeira')
        Start-Sleep -Milliseconds 1100
        $null = New-TerminimalBackup -Raiz $script:RaizBackups -Itens $itens
        [System.IO.File]::WriteAllText($script:A, 'segunda')
        $cadeia = Get-TerminimalCadeiaDesfazer (Get-TerminimalBackups $script:RaizBackups)
        $cadeia.Count | Should -Be 2
        $null = Restore-TerminimalArquivos (Get-TerminimalItensOriginais $cadeia)
        [System.IO.File]::ReadAllText($script:A) | Should -Be 'original ç'
    }
    It 'para a sequência no último desfazer' {
        $lista = @(
            @{ Nome = '4'; Tipo = 'instalacao' }, @{ Nome = '3'; Tipo = 'instalacao' },
            @{ Nome = '2'; Tipo = 'desfazer' }, @{ Nome = '1'; Tipo = 'instalacao' }
        )
        $cadeia = Get-TerminimalCadeiaDesfazer $lista
        @($cadeia | ForEach-Object { $_.Nome }) -join ',' | Should -Be '3,4'
        (Get-TerminimalCadeiaDesfazer @(@{ Nome = '1'; Tipo = 'desfazer' })).Count | Should -Be 0
    }
    It 'pega o primeiro valor guardado do extra' {
        $cadeia = @(@{ Extra = [ordered]@{ tarefaExistia = $false } }, @{ Extra = [ordered]@{ tarefaExistia = $true; git = [ordered]@{ 'core.pager' = $null } } })
        Get-TerminimalExtraOriginal $cadeia 'tarefaExistia' $true | Should -BeFalse
        (Get-TerminimalExtraOriginal $cadeia 'git' $null)['core.pager'] | Should -BeNullOrEmpty
        Get-TerminimalExtraOriginal $cadeia 'outra' 'padrão' | Should -Be 'padrão'
    }
}

Describe 'Utilidades' {
    It 'monta o nome da fonte: <Base>' -ForEach @(
        @{ Base = 'GeistMonoNerdFontMono-BoldItalic'; Nome = 'GeistMono Nerd Font Mono Bold Italic' }
        @{ Base = 'GeistMonoNerdFont-Regular'; Nome = 'GeistMono Nerd Font Regular' }
        @{ Base = 'GeistMonoNerdFontPropo-SemiBold'; Nome = 'GeistMono Nerd Font Propo Semi Bold' }
    ) {
        Get-TerminimalNomeFonte $Base | Should -Be $Nome
    }
    It 'lista pacotes sem repetir e com o comando de cada um' {
        $todos = Get-TerminimalPacotes -ComExtras
        $base = Get-TerminimalPacotes
        @($todos | ForEach-Object { $_.Id } | Sort-Object -Unique).Count | Should -Be $todos.Count
        $base.Count | Should -BeLessThan $todos.Count
        @($todos | Where-Object { -not $_.Comando }).Count | Should -Be 0
    }
    It 'usa só a pasta de teste quando TERMINIMAL_SANDBOX está definida' {
        $antes = $env:TERMINIMAL_SANDBOX
        try {
            $env:TERMINIMAL_SANDBOX = Join-Path $TestDrive 'caixa'
            $c = Get-TerminimalCaminhos
            foreach ($caminho in @($c.Config, $c.Dados, $c.Backups, $c.Perfil, $c.Perfil51, $c.Fontes, $c.Limpeza) + $c.Terminal + $c.Pastas + $c.Modulos + $c.DadosProgramas) {
                $caminho | Should -BeLike "$($env:TERMINIMAL_SANDBOX)*"
            }
        }
        finally { $env:TERMINIMAL_SANDBOX = $antes }
    }
    It 'configura o Git para o delta' {
        (Get-TerminimalGitConfig)['core.pager'] | Should -Be 'delta'
    }
    It 'encurta caminhos da pasta do usuário' {
        $casa = [Environment]::GetFolderPath('UserProfile')
        Get-TerminimalCaminhoCurto (Join-Path $casa '.config\terminal') | Should -Be '~\.config\terminal'
        Get-TerminimalCaminhoCurto 'D:\x' | Should -Be 'D:\x'
    }
}

Describe 'Get-TerminimalConteudoSalvo' {
    It 'acha só os arquivos em que o Terminal guarda o conteúdo das abas' {
        $pasta = Join-Path $TestDrive 'LocalState'
        New-Item -ItemType Directory -Path $pasta -Force | Out-Null
        foreach ($nome in 'buffer_FD40D746-163E-444C-B9B2-6A3EA2B26722.txt', 'elevated_07e68e39-5edf-44ae-8026-4de9f0da1661.txt', 'buffer_notas.txt', 'minhas-notas.txt', 'settings.json', 'state.json') {
            [System.IO.File]::WriteAllText((Join-Path $pasta $nome), 'x')
        }
        $achados = Get-TerminimalConteudoSalvo @((Join-Path $pasta 'settings.json'), (Join-Path $TestDrive 'nao-existe\settings.json'))
        (@($achados | ForEach-Object { Split-Path -Leaf $_ } | Sort-Object) -join ',') | Should -Be 'buffer_FD40D746-163E-444C-B9B2-6A3EA2B26722.txt,elevated_07e68e39-5edf-44ae-8026-4de9f0da1661.txt'
    }
    It 'não falha sem nenhum settings.json' {
        $achados = Get-TerminimalConteudoSalvo @()
        $achados.Count | Should -Be 0
    }
}

Describe 'ConvertFrom-TerminimalPartes' {
    It 'separa antivírus, erro, falta e ok' {
        $r = ConvertFrom-TerminimalPartes @('uma linha qualquer', 'PARTE perfil-visual.ps1=ok', 'PARTE perfil-rede.ps1=antivirus', 'PARTE perfil-dados.ps1=falta', 'PARTE perfil-comandos.ps1=erro: a = b', $null, 'PERFIL_OK')
        $r.Carregou | Should -BeTrue
        $r.Antivirus -join ',' | Should -Be 'perfil-rede.ps1'
        $r.Faltam -join ',' | Should -Be 'perfil-dados.ps1'
        $r.Erros -join ',' | Should -Be 'perfil-comandos.ps1: a = b'
    }
    It 'entende o bloqueio do próprio perfil.ps1' {
        $r = ConvertFrom-TerminimalPartes @('PARTE perfil.ps1=antivirus')
        $r.Carregou | Should -BeFalse
        $r.Antivirus -join ',' | Should -Be 'perfil.ps1'
    }
}

Describe 'Get-TerminimalComandoPerfil' {
    It 'cabe numa linha, sem aspas duplas, e aceita apóstrofo no caminho' {
        $c = Get-TerminimalComandoPerfil "C:\Users\Ana D'Ávila\.config\terminal"
        $c | Should -Not -Match '[\r\n"]'
        $c | Should -Match ([regex]::Escape(". 'C:\Users\Ana D''Ávila\.config\terminal\perfil.ps1'"))
    }
}
