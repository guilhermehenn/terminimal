#Requires -Version 5.1
# terminimal.ps1 · Funções do instalador do Terminimal.
# Nada aqui escreve na tela: a interface fica em ui.ps1 e em instalar.ps1. Os testes
# (tests\Terminimal.Tests.ps1) carregam este arquivo direto. Compatível com o PowerShell 5.1.
#
# Convenção: funções que devolvem listas usam "return , $lista" para o PowerShell não
# desmontar a lista no caminho (uma lista de um item continua sendo lista). Por isso, guarde
# o resultado numa variável antes de usar num pipeline ou num @(): "$x = Get-...; $x | ...".

# Versão do Terminimal (aparece no instalador e no desinstalador).
function Get-TerminimalVersao { return '1.2.0' }

# GUID que o Windows Terminal dá ao perfil gerado do PowerShell 7 (o mesmo em toda máquina).
function Get-TerminimalGuidPadrao { return '{574e775e-4f2a-5b96-ac1e-a2962a402336}' }

# Aberto a partir do PowerShell 7 (pelo .bat ou direto), o Windows PowerShell herda a pasta de
# módulos do 7 e não acha comandos como Get-FileHash, Expand-Archive e Get-ScheduledTask. Aqui ela
# volta a ser a do Windows PowerShell, mantendo as pastas extras da máquina. No 7, não faz nada.
function Repair-TerminimalPastaModulos {
    if ($PSVersionTable.PSEdition -eq 'Core') { return }
    $pastas = New-Object System.Collections.Generic.List[string]
    $vistas = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $candidatas = @(
        (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'WindowsPowerShell\Modules'),
        (Join-Path $env:ProgramFiles 'WindowsPowerShell\Modules'),
        (Join-Path $PSHOME 'Modules')
    ) + @(([string][Environment]::GetEnvironmentVariable('PSModulePath', 'Machine')) -split ';')
    foreach ($pasta in $candidatas) {
        if ($pasta -and $pasta -notmatch '\\PowerShell\\(7|Modules)' -and $vistas.Add($pasta)) { $pastas.Add($pasta) }
    }
    $env:PSModulePath = $pastas -join ';'
}

# ---------------------------------------------------------------- utilidades

# Lê uma propriedade de um objeto ou dicionário sem quebrar no Set-StrictMode.
function Get-TerminimalPropriedade {
    param($Objeto, [string]$Nome, $Padrao = $null)
    if ($null -eq $Objeto) { return , $Padrao }
    if ($Objeto -is [System.Collections.IDictionary]) {
        if ($Objeto.Contains($Nome)) { return , $Objeto[$Nome] }
        return , $Padrao
    }
    $p = $Objeto.PSObject.Properties[$Nome]
    if ($null -eq $p) { return , $Padrao }
    return , $p.Value
}

# Troca a pasta do usuário por ~ para caber na tela.
function Get-TerminimalCaminhoCurto {
    param([string]$Caminho)
    if (-not $Caminho) { return '' }
    $casa = [Environment]::GetFolderPath('UserProfile')
    if ($casa -and $Caminho.StartsWith($casa, [StringComparison]::OrdinalIgnoreCase)) {
        return '~' + $Caminho.Substring($casa.Length)
    }
    return $Caminho
}

# Um texto como literal do PowerShell, já com as aspas simples em volta. O PowerShell aceita como aspa
# simples também as curvas (U+2018, U+2019, U+201A e U+201B), que o celular e o Word põem sozinhos:
# todas são dobradas, senão um nome como o de Joana D’Arc fecharia o texto e o resto viraria código.
function ConvertTo-TerminimalLiteral {
    param([string]$Texto)
    return "'" + ($Texto -replace "['\u2018\u2019\u201A\u201B]", '$0$0') + "'"
}

# ---------------------------------------------------------------- caminhos e sistema

# Onde cada coisa fica. Com TERMINIMAL_SANDBOX, tudo vai para uma pasta de teste
# e nada do Windows é tocado (é o que os testes e o CI usam).
function Get-TerminimalCaminhos {
    $sandbox = $env:TERMINIMAL_SANDBOX
    if ($sandbox) {
        return @{
            Sandbox  = $sandbox
            Config   = Join-Path $sandbox 'config-terminal'
            Dados    = Join-Path $sandbox 'dados'
            DadosAntigos = Join-Path $sandbox 'dados-antigos'
            Backups  = Join-Path $sandbox 'backups'
            Perfil   = Join-Path $sandbox 'perfil\Microsoft.PowerShell_profile.ps1'
            Terminal = @(Join-Path $sandbox 'terminal\settings.json')
            Pastas   = @((Join-Path $sandbox 'Projetos'), (Join-Path $sandbox 'Trabalho'))
            Perfil51 = Join-Path $sandbox 'perfil51\Microsoft.PowerShell_profile.ps1'
            Modulos  = @((Join-Path $sandbox 'modulos7'), (Join-Path $sandbox 'modulos51'))
            Fontes   = Join-Path $sandbox 'fontes'
            DadosProgramas = @((Join-Path $sandbox 'programas\oh-my-posh'), (Join-Path $sandbox 'programas\zoxide'))
            Limpeza  = Join-Path $sandbox 'limpeza.ps1'
        }
    }
    $local = $env:LOCALAPPDATA
    $casa = [Environment]::GetFolderPath('UserProfile')
    $documentos = [Environment]::GetFolderPath('MyDocuments')
    return @{
        Sandbox  = ''
        Config   = Join-Path $casa '.config\terminal'
        Dados    = Join-Path $local 'Terminimal'
        DadosAntigos = Join-Path $local 'TerminalGrafite'
        Backups  = Join-Path $documentos 'Backups\Terminal'
        Perfil   = ''
        Terminal = @(
            (Join-Path $local 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'),
            (Join-Path $local 'Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json'),
            (Join-Path $local 'Microsoft\Windows Terminal\settings.json')
        )
        Pastas   = @((Join-Path $casa 'Projetos'), (Join-Path $casa 'Trabalho'))
        Perfil51 = Join-Path $documentos 'WindowsPowerShell\Microsoft.PowerShell_profile.ps1'
        Modulos  = @((Join-Path $documentos 'PowerShell\Modules'), (Join-Path $documentos 'WindowsPowerShell\Modules'))
        Fontes   = Join-Path $local 'Microsoft\Windows\Fonts'
        DadosProgramas = @((Join-Path $local 'oh-my-posh'), (Join-Path $local 'zoxide'))
        Limpeza  = Join-Path $local 'Terminimal-limpeza.ps1'
    }
}

# Perfil padrão do PowerShell 7 quando o próprio pwsh ainda não pode dizer onde fica.
function Get-TerminimalPerfilPadrao {
    return Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'PowerShell\Microsoft.PowerShell_profile.ps1'
}

# Nome, versão, build e arquitetura do Windows, e se está como administrador.
function Get-TerminimalSistema {
    $reg = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
    $build = 0
    [void][int]::TryParse([string](Get-TerminimalPropriedade $reg 'CurrentBuild' '0'), [ref]$build)
    $nome = [string](Get-TerminimalPropriedade $reg 'ProductName' 'Windows')
    if ($build -ge 22000) { $nome = $nome -replace 'Windows 10', 'Windows 11' }
    $arquitetura = [string]$env:PROCESSOR_ARCHITECTURE
    if ($arquitetura -eq 'AMD64') { $arquitetura = 'x64' }
    $admin = $false
    try {
        $id = [Security.Principal.WindowsIdentity]::GetCurrent()
        $admin = ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    }
    catch { }
    return @{
        Nome        = $nome
        Versao      = [string](Get-TerminimalPropriedade $reg 'DisplayVersion' '')
        Build       = $build
        Arquitetura = $arquitetura
        Windows11   = ($build -ge 22000)
        Admin       = $admin
    }
}

# Responde se há internet do jeito que o winget vê (respeita o proxy do Windows).
function Test-TerminimalInternet {
    param([string]$Url = 'https://github.com', [int]$Segundos = 6)
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    }
    catch { }
    try {
        $pedido = [System.Net.WebRequest]::Create($Url)
        $pedido.Method = 'HEAD'
        $pedido.Timeout = $Segundos * 1000
        $proxy = [System.Net.WebRequest]::DefaultWebProxy
        if ($null -ne $proxy) {
            $proxy.Credentials = [System.Net.CredentialCache]::DefaultCredentials
            $pedido.Proxy = $proxy
        }
        $resposta = $pedido.GetResponse()
        $resposta.Close()
        return $true
    }
    catch [System.Net.WebException] {
        return ($null -ne $_.Exception.Response)
    }
    catch {
        return $false
    }
}

# Caminho do pwsh.exe: PATH, Arquivos de Programas ou o atalho da Microsoft Store.
function Find-TerminimalPwsh {
    $comando = Get-Command pwsh -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($comando) { return $comando.Source }
    $candidatos = @(
        (Join-Path ([string]$env:ProgramFiles) 'PowerShell\7\pwsh.exe'),
        (Join-Path ([string]$env:LOCALAPPDATA) 'Microsoft\WindowsApps\pwsh.exe')
    )
    foreach ($c in $candidatos) {
        if (Test-Path -LiteralPath $c) { return $c }
    }
    return ''
}

# Depois de instalar com o winget, o PATH novo só vale em janelas novas. Isto traz o PATH
# do registro para esta sessão, sem perder o que já estava nela.
function Update-TerminimalPath {
    $maquina = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $usuario = [Environment]::GetEnvironmentVariable('Path', 'User')
    $partes = New-Object System.Collections.Generic.List[string]
    $vistos = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($p in (@($maquina, $usuario, $env:Path) -join ';').Split(';')) {
        $t = $p.Trim()
        if ($t -and $vistos.Add($t)) { $partes.Add($t) }
    }
    $env:Path = $partes -join ';'
}

# Depois de desinstalar com o winget, o PATH desta sessão ainda aponta para o que saiu. Isto o
# troca pelo PATH do registro.
function Reset-TerminimalPath {
    $partes = @([Environment]::GetEnvironmentVariable('Path', 'Machine'), [Environment]::GetEnvironmentVariable('Path', 'User')) | Where-Object { $_ }
    $env:Path = $partes -join ';'
}

# Consulta para o PowerShell 7: a política de scripts que vale numa janela nova. Ignora a do
# processo, que o .bat deixa em Bypass e o filho herda (variável PSExecutionPolicyPreference).
# Só aspas simples: vai como argumento para o pwsh.
function Get-TerminimalConsultaPolitica {
    return "(& { `$p = 'RemoteSigned'; foreach (`$e in 'MachinePolicy', 'UserPolicy', 'CurrentUser', 'LocalMachine') { `$v = (Get-ExecutionPolicy -Scope `$e).ToString(); if (`$v -ne 'Undefined') { `$p = `$v; break } }; `$p })"
}

# ---------------------------------------------------------------- pacotes

# Os programas instalados pelo winget: os essenciais e, com -ComExtras, as ferramentas.
function Get-TerminimalPacotes {
    param([switch]$ComExtras)
    $base = @(
        @{ Id = 'Microsoft.WindowsTerminal'; Nome = 'Windows Terminal'; Comando = 'wt'; Grupo = 'base' }
        @{ Id = 'Microsoft.PowerShell'; Nome = 'PowerShell 7'; Comando = 'pwsh'; Grupo = 'base' }
        @{ Id = 'JanDeDobbeleer.OhMyPosh'; Nome = 'Oh My Posh'; Comando = 'oh-my-posh'; Grupo = 'base' }
        @{ Id = 'Git.Git'; Nome = 'Git'; Comando = 'git'; Grupo = 'base' }
        @{ Id = 'ajeetdsouza.zoxide'; Nome = 'zoxide'; Comando = 'zoxide'; Grupo = 'base' }
        @{ Id = 'junegunn.fzf'; Nome = 'fzf'; Comando = 'fzf'; Grupo = 'base' }
    )
    $extras = @(
        @{ Id = 'GitHub.cli'; Nome = 'GitHub CLI'; Comando = 'gh'; Grupo = 'extra' }
        @{ Id = 'sharkdp.bat'; Nome = 'bat'; Comando = 'bat'; Grupo = 'extra' }
        @{ Id = 'BurntSushi.ripgrep.MSVC'; Nome = 'ripgrep'; Comando = 'rg'; Grupo = 'extra' }
        @{ Id = 'sharkdp.fd'; Nome = 'fd'; Comando = 'fd'; Grupo = 'extra' }
        @{ Id = 'eza-community.eza'; Nome = 'eza'; Comando = 'eza'; Grupo = 'extra' }
        @{ Id = 'dandavison.delta'; Nome = 'delta'; Comando = 'delta'; Grupo = 'extra' }
        @{ Id = 'JesseDuffield.lazygit'; Nome = 'lazygit'; Comando = 'lazygit'; Grupo = 'extra' }
        @{ Id = 'jqlang.jq'; Nome = 'jq'; Comando = 'jq'; Grupo = 'extra' }
        @{ Id = 'Fastfetch-cli.Fastfetch'; Nome = 'fastfetch'; Comando = 'fastfetch'; Grupo = 'extra' }
    )
    if ($ComExtras) { return , ($base + $extras) }
    return , $base
}

# O comando do programa existe nesta sessão?
function Test-TerminimalPacote {
    param([hashtable]$Pacote)
    return [bool](Get-Command $Pacote.Comando -ErrorAction SilentlyContinue)
}

# Os módulos do PowerShell 7 que o perfil usa.
function Get-TerminimalModulos {
    return , @('Terminal-Icons', 'PSFzf', 'CompletionPredictor')
}

# Código de saída do winget -> o que aconteceu (os códigos estão na documentação do winget).
function Get-TerminimalResultadoWinget {
    param([int]$Codigo)
    switch ($Codigo) {
        0 { return 'ok' }
        -1978335189 { return 'ja-instalado' }     # UPDATE_NOT_APPLICABLE
        -1978335135 { return 'ja-instalado' }     # PACKAGE_ALREADY_INSTALLED
        -1978334963 { return 'ja-instalado' }     # INSTALL_ALREADY_INSTALLED (outra versão)
        -1978334962 { return 'ja-instalado' }     # INSTALL_DOWNGRADE (a instalada é mais nova)
        -1978334967 { return 'reiniciar' }        # REBOOT_REQUIRED_TO_FINISH
        -1978334965 { return 'reiniciar' }        # REBOOT_INITIATED
        -1978334966 { return 'reiniciar-antes' }  # REBOOT_REQUIRED_FOR_INSTALL
        -1978334969 { return 'rede' }             # INSTALL_NO_NETWORK
        -1978335224 { return 'rede' }             # DOWNLOAD_FAILED
        -1978334961 { return 'politica' }         # INSTALL_BLOCKED_BY_POLICY
        -1978335174 { return 'politica' }         # BLOCKED_BY_POLICY (o winget todo, por Política de Grupo)
        -1978335212 { return 'nao-encontrado' }   # NO_APPLICATIONS_FOUND
        -1978335210 { return 'nao-encontrado' }   # MULTIPLE_APPLICATIONS_FOUND
        -1978334964 { return 'cancelado' }        # INSTALL_CANCELLED_BY_USER
        -1978334975 { return 'em-uso' }           # INSTALL_PACKAGE_IN_USE
        -1978334974 { return 'em-uso' }           # INSTALL_INSTALL_IN_PROGRESS
        -1978334973 { return 'em-uso' }           # INSTALL_FILE_IN_USE
        -1978334959 { return 'em-uso' }           # INSTALL_PACKAGE_IN_USE_BY_APPLICATION
        -1978335163 { return 'fonte' }            # SOURCE_OPEN_FAILED
        -1978335162 { return 'fonte' }            # SOURCE_AGREEMENTS_NOT_ACCEPTED
        -1978335167 { return 'fonte' }            # PACKAGE_AGREEMENTS_NOT_ACCEPTED
        -1978334971 { return 'disco' }            # INSTALL_DISK_FULL
        -1978335215 { return 'hash' }             # INSTALLER_HASH_MISMATCH
        -1978334957 { return 'sem-suporte' }      # INSTALL_SYSTEM_NOT_SUPPORTED
    }
    return 'erro'
}

# O resultado do winget conta como instalado?
function Test-TerminimalSucessoWinget {
    param([string]$Resultado)
    return (@('ok', 'ja-instalado', 'reiniciar') -contains $Resultado)
}

# O que fazer quando o winget não instalou.
function Get-TerminimalDicaWinget {
    param([string]$Resultado, [string]$Id)
    switch ($Resultado) {
        'rede' { return 'Sem conexão para baixar. Confira a internet ou o proxy e rode o instalador de novo.' }
        'politica' { return "A instalação foi bloqueada por uma política da empresa. Peça ao suporte de TI para instalar $Id." }
        'nao-encontrado' { return "O winget não achou $Id. Num Terminal de administrador, rode: winget source reset --force" }
        'cancelado' { return 'A instalação foi cancelada (provavelmente no aviso do Windows). Rode de novo e clique em Sim.' }
        'em-uso' { return 'O programa está aberto ou outra instalação está em andamento. Feche e rode o instalador de novo.' }
        'fonte' { return 'As fontes do winget estão com problema. Num Terminal de administrador, rode: winget source reset --force' }
        'disco' { return 'Falta espaço em disco. Libere espaço e rode o instalador de novo.' }
        'hash' { return 'O arquivo publicado não bate com o registro do winget, o que é comum logo depois de uma versão nova. Rode o instalador de novo amanhã.' }
        'sem-suporte' { return "Este Windows não é compatível com $Id. O que não depende dele continua funcionando." }
        'reiniciar-antes' { return 'O Windows precisa reiniciar antes desta instalação. Reinicie e rode o instalador de novo.' }
    }
    return "Para ver a mensagem completa, rode: winget install --id $Id --exact"
}

# ---------------------------------------------------------------- JSON

# Tira comentários (// e /* */) e vírgulas sobrando, sem mexer no que está dentro de textos.
# O settings.json do Windows Terminal aceita essas coisas; o ConvertFrom-Json do 5.1, não.
function Remove-TerminimalJsonComments {
    param([string]$Texto)
    if (-not $Texto) { return '' }
    $sb = New-Object System.Text.StringBuilder
    $n = $Texto.Length
    $i = 0
    $emTexto = $false
    while ($i -lt $n) {
        $c = $Texto[$i]
        if ($emTexto) {
            [void]$sb.Append($c)
            if ($c -eq [char]'\' -and ($i + 1) -lt $n) {
                [void]$sb.Append($Texto[$i + 1])
                $i += 2
                continue
            }
            if ($c -eq [char]'"') { $emTexto = $false }
            $i++
            continue
        }
        if ($c -eq [char]'"') {
            $emTexto = $true
            [void]$sb.Append($c)
            $i++
            continue
        }
        if ($c -eq [char]'/' -and ($i + 1) -lt $n) {
            $proximo = $Texto[$i + 1]
            if ($proximo -eq [char]'/') {
                while ($i -lt $n -and $Texto[$i] -ne [char]"`n") { $i++ }
                continue
            }
            if ($proximo -eq [char]'*') {
                $fim = $Texto.IndexOf('*/', $i + 2)
                if ($fim -lt 0) { $i = $n } else { $i = $fim + 2 }
                continue
            }
        }
        [void]$sb.Append($c)
        $i++
    }

    $limpo = $sb.ToString()
    $sb = New-Object System.Text.StringBuilder
    $n = $limpo.Length
    $emTexto = $false
    for ($i = 0; $i -lt $n; $i++) {
        $c = $limpo[$i]
        if ($emTexto) {
            [void]$sb.Append($c)
            if ($c -eq [char]'\' -and ($i + 1) -lt $n) {
                $i++
                [void]$sb.Append($limpo[$i])
                continue
            }
            if ($c -eq [char]'"') { $emTexto = $false }
            continue
        }
        if ($c -eq [char]'"') {
            $emTexto = $true
            [void]$sb.Append($c)
            continue
        }
        if ($c -eq [char]',') {
            $j = $i + 1
            while ($j -lt $n -and [char]::IsWhiteSpace($limpo[$j])) { $j++ }
            if ($j -lt $n -and ($limpo[$j] -eq [char]'}' -or $limpo[$j] -eq [char]']')) { continue }
        }
        [void]$sb.Append($c)
    }
    return $sb.ToString()
}

# Objetos do ConvertFrom-Json -> dicionários ordenados e listas (também serve de cópia funda).
# Atenção: em dicionários, use .get_Keys(), nunca .Keys. Num dicionário com a chave "keys" (os
# atalhos do Terminal têm), $d.Keys devolve o valor dessa chave, não a lista de chaves.
function ConvertTo-TerminimalMapa {
    param($Valor)
    if ($null -eq $Valor) { return $null }
    if ($Valor -is [System.Management.Automation.PSCustomObject]) {
        $mapa = [ordered]@{}
        foreach ($p in $Valor.PSObject.Properties) { $mapa[$p.Name] = ConvertTo-TerminimalMapa $p.Value }
        return $mapa
    }
    if ($Valor -is [System.Collections.IDictionary]) {
        $mapa = [ordered]@{}
        foreach ($k in @($Valor.get_Keys())) { $mapa[[string]$k] = ConvertTo-TerminimalMapa $Valor[$k] }
        return $mapa
    }
    if (($Valor -is [System.Collections.IEnumerable]) -and -not ($Valor -is [string])) {
        $lista = New-Object System.Collections.ArrayList
        foreach ($item in $Valor) { [void]$lista.Add((ConvertTo-TerminimalMapa $item)) }
        return , $lista
    }
    return $Valor
}

# Lê JSON (com comentários e vírgulas sobrando) para dicionários ordenados.
function ConvertFrom-TerminimalJson {
    param([string]$Texto)
    $limpo = Remove-TerminimalJsonComments $Texto
    if (-not $limpo.Trim()) { return $null }
    $objeto = ConvertFrom-Json -InputObject $limpo -ErrorAction Stop
    return , (ConvertTo-TerminimalMapa $objeto)
}

# Escreve JSON com recuo de 4 espaços, igual no PowerShell 5.1 e no 7 (o ConvertTo-Json do 5.1
# desalinha o texto e troca < > & ' por \u003c etc.). Listas curtas de valores simples ficam
# numa linha só, como o Windows Terminal faz.
function ConvertTo-TerminimalJson {
    param($Mapa)
    $sb = New-Object System.Text.StringBuilder
    Add-TerminimalJson $sb $Mapa 0
    return $sb.ToString()
}

# Texto JSON entre aspas, com os escapes necessários.
function ConvertTo-TerminimalJsonTexto {
    param([string]$Texto)
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('"')
    foreach ($c in $Texto.ToCharArray()) {
        $n = [int]$c
        if ($c -eq [char]'"') { [void]$sb.Append('\"') }
        elseif ($c -eq [char]'\') { [void]$sb.Append('\\') }
        elseif ($n -eq 10) { [void]$sb.Append('\n') }
        elseif ($n -eq 13) { [void]$sb.Append('\r') }
        elseif ($n -eq 9) { [void]$sb.Append('\t') }
        elseif ($n -lt 32) { [void]$sb.Append(('\u{0:x4}' -f $n)) }
        else { [void]$sb.Append($c) }
    }
    [void]$sb.Append('"')
    return $sb.ToString()
}

# O valor cabe numa lista de uma linha só (não é objeto nem lista)?
function Test-TerminimalJsonSimples {
    param($Valor)
    if ($null -eq $Valor) { return $true }
    if ($Valor -is [System.Collections.IDictionary]) { return $false }
    if (($Valor -is [System.Collections.IEnumerable]) -and -not ($Valor -is [string])) { return $false }
    return $true
}

# Escreve um valor no StringBuilder, com recuo (usado por ConvertTo-TerminimalJson).
function Add-TerminimalJson {
    param([System.Text.StringBuilder]$Sb, $Valor, [int]$Nivel)
    $recuo = ' ' * (4 * ($Nivel + 1))
    $fim = ' ' * (4 * $Nivel)
    $cultura = [System.Globalization.CultureInfo]::InvariantCulture
    if ($null -eq $Valor) { [void]$Sb.Append('null'); return }
    if ($Valor -is [bool]) {
        if ($Valor) { [void]$Sb.Append('true') } else { [void]$Sb.Append('false') }
        return
    }
    if ($Valor -is [string] -or $Valor -is [char] -or $Valor -is [guid] -or $Valor -is [enum]) {
        [void]$Sb.Append((ConvertTo-TerminimalJsonTexto ([string]$Valor)))
        return
    }
    if ($Valor -is [datetime]) {
        [void]$Sb.Append((ConvertTo-TerminimalJsonTexto ($Valor.ToString('s', $cultura))))
        return
    }
    # 11.0 e 11 viram "11" (o 5.1 lê números com casas como decimal, o 7 como double)
    if ($Valor -is [double] -or $Valor -is [single] -or $Valor -is [decimal]) {
        [void]$Sb.Append(([double]$Valor).ToString('R', $cultura))
        return
    }
    if ($Valor -is [int] -or $Valor -is [long] -or $Valor -is [int16] -or $Valor -is [byte] -or $Valor -is [uint32] -or $Valor -is [uint64]) {
        [void]$Sb.Append($Valor.ToString($cultura))
        return
    }
    if ($Valor -is [System.Collections.IDictionary]) {
        $chaves = @($Valor.get_Keys())
        if ($chaves.Count -eq 0) { [void]$Sb.Append('{}'); return }
        [void]$Sb.Append("{`n")
        for ($i = 0; $i -lt $chaves.Count; $i++) {
            [void]$Sb.Append($recuo)
            [void]$Sb.Append((ConvertTo-TerminimalJsonTexto ([string]$chaves[$i])))
            [void]$Sb.Append(': ')
            Add-TerminimalJson $Sb $Valor[$chaves[$i]] ($Nivel + 1)
            if ($i -lt $chaves.Count - 1) { [void]$Sb.Append(',') }
            [void]$Sb.Append("`n")
        }
        [void]$Sb.Append($fim + '}')
        return
    }
    if ($Valor -is [System.Collections.IEnumerable]) {
        $itens = @($Valor)
        if ($itens.Count -eq 0) { [void]$Sb.Append('[]'); return }
        $simples = $true
        foreach ($item in $itens) { if (-not (Test-TerminimalJsonSimples $item)) { $simples = $false; break } }
        if ($simples) {
            $partes = New-Object System.Collections.Generic.List[string]
            foreach ($item in $itens) {
                $pedaco = New-Object System.Text.StringBuilder
                Add-TerminimalJson $pedaco $item 0
                $partes.Add($pedaco.ToString())
            }
            $linha = '[ ' + ($partes -join ', ') + ' ]'
            if ($linha.Length -le 72) { [void]$Sb.Append($linha); return }
        }
        [void]$Sb.Append("[`n")
        for ($i = 0; $i -lt $itens.Count; $i++) {
            [void]$Sb.Append($recuo)
            Add-TerminimalJson $Sb $itens[$i] ($Nivel + 1)
            if ($i -lt $itens.Count - 1) { [void]$Sb.Append(',') }
            [void]$Sb.Append("`n")
        }
        [void]$Sb.Append($fim + ']')
        return
    }
    if ($Valor -is [System.Management.Automation.PSCustomObject]) {
        Add-TerminimalJson $Sb (ConvertTo-TerminimalMapa $Valor) $Nivel
        return
    }
    [void]$Sb.Append((ConvertTo-TerminimalJsonTexto ([string]$Valor)))
}

# Troca {POWERSHELL} pelo GUID do perfil do PowerShell 7 em qualquer texto do valor.
function Resolve-TerminimalMarcadores {
    param($Valor, [string]$Guid)
    if ($null -eq $Valor) { return $null }
    if ($Valor -is [string]) { return $Valor.Replace('{POWERSHELL}', $Guid) }
    if ($Valor -is [System.Collections.IDictionary]) {
        $mapa = [ordered]@{}
        foreach ($k in @($Valor.get_Keys())) { $mapa[[string]$k] = Resolve-TerminimalMarcadores $Valor[$k] $Guid }
        return $mapa
    }
    if ($Valor -is [System.Collections.IList]) {
        $lista = New-Object System.Collections.ArrayList
        foreach ($item in $Valor) { [void]$lista.Add((Resolve-TerminimalMarcadores $item $Guid)) }
        return , $lista
    }
    return $Valor
}

# ---------------------------------------------------------------- settings.json do Terminal

# Compara dois valores lidos de JSON pelo conteúdo: a ordem das chaves e as chaves com null não
# contam, e 11 é igual a 11.0. O Windows Terminal regrava o settings.json do jeito dele (ordem
# alfabética, "icon": null), e isso não deve parecer uma configuração diferente.
function Test-TerminimalIgual {
    param($A, $B)
    if ($A -is [System.Collections.IDictionary] -or $B -is [System.Collections.IDictionary]) {
        if (-not ($A -is [System.Collections.IDictionary] -and $B -is [System.Collections.IDictionary])) { return $false }
        $chavesA = @($A.get_Keys() | Where-Object { $null -ne $A[$_] })
        $chavesB = @($B.get_Keys() | Where-Object { $null -ne $B[$_] })
        if ($chavesA.Count -ne $chavesB.Count) { return $false }
        foreach ($k in $chavesA) {
            if (-not $B.Contains($k)) { return $false }
            if (-not (Test-TerminimalIgual $A[$k] $B[$k])) { return $false }
        }
        return $true
    }
    $listaA = ($A -is [System.Collections.IEnumerable]) -and -not ($A -is [string])
    $listaB = ($B -is [System.Collections.IEnumerable]) -and -not ($B -is [string])
    if ($listaA -or $listaB) {
        if (-not ($listaA -and $listaB)) { return $false }
        $itensA = @($A)
        $itensB = @($B)
        if ($itensA.Count -ne $itensB.Count) { return $false }
        for ($i = 0; $i -lt $itensA.Count; $i++) {
            if (-not (Test-TerminimalIgual $itensA[$i] $itensB[$i])) { return $false }
        }
        return $true
    }
    if ($null -eq $A -or $null -eq $B) { return ($null -eq $A -and $null -eq $B) }
    if ($A -is [bool] -or $B -is [bool]) { return (($A -is [bool]) -and ($B -is [bool]) -and ($A -eq $B)) }
    $numeros = @([int], [long], [double], [decimal], [single], [int16], [byte])
    $numA = $false
    $numB = $false
    foreach ($tipo in $numeros) { if ($A -is $tipo) { $numA = $true }; if ($B -is $tipo) { $numB = $true } }
    if ($numA -and $numB) { return ([double]$A -eq [double]$B) }
    return ([string]$A -ceq [string]$B)
}

# A lista de perfis do settings.json, no formato novo ou no antigo.
function Get-TerminimalListaPerfis {
    param($Mapa)
    $perfis = Get-TerminimalPropriedade $Mapa 'profiles'
    if ($perfis -is [System.Collections.IList]) { return , $perfis }
    $lista = Get-TerminimalPropriedade $perfis 'list'
    if ($lista -is [System.Collections.IList]) { return , $lista }
    return , (New-Object System.Collections.ArrayList)
}

# O GUID do perfil do PowerShell 7 que o Terminal gerou nesta máquina (ou o padrão).
function Get-TerminimalGuidPowerShell {
    param($Mapa)
    $lista = Get-TerminimalListaPerfis $Mapa
    $candidatos = @($lista | Where-Object {
            ($_ -is [System.Collections.IDictionary]) -and
            ((Get-TerminimalPropriedade $_ 'source') -eq 'Windows.Terminal.PowershellCore') -and
            (Get-TerminimalPropriedade $_ 'guid')
        })
    $preferido = @($candidatos | Where-Object { (Get-TerminimalPropriedade $_ 'name') -eq 'PowerShell' })
    if ($preferido.Count -gt 0) { return [string]$preferido[0]['guid'] }
    if ($candidatos.Count -gt 0) { return [string]$candidatos[0]['guid'] }
    return (Get-TerminimalGuidPadrao)
}

# Junta $Novo por cima de $Existente e devolve uma cópia. Em dicionários, as chaves de $Novo
# mandam e as outras de $Existente ficam: o Windows Terminal acrescenta valores padrão quando
# regrava o arquivo (por exemplo "iconStyle" no tema), e isso não pode virar uma diferença. Listas
# do mesmo tamanho são juntadas item a item; no resto, vale $Novo.
function Merge-TerminimalProfundo {
    param($Existente, $Novo)
    if (($Existente -is [System.Collections.IDictionary]) -and ($Novo -is [System.Collections.IDictionary])) {
        $r = ConvertTo-TerminimalMapa $Existente
        foreach ($k in @($Novo.get_Keys())) {
            $antes = $null
            if ($r.Contains($k)) { $antes = $r[$k] }
            $r[$k] = Merge-TerminimalProfundo $antes $Novo[$k]
        }
        return $r
    }
    if (($Existente -is [System.Collections.IList]) -and ($Novo -is [System.Collections.IList]) -and ($Existente.Count -eq $Novo.Count)) {
        $lista = New-Object System.Collections.ArrayList
        for ($i = 0; $i -lt $Novo.Count; $i++) { [void]$lista.Add((Merge-TerminimalProfundo $Existente[$i] $Novo[$i])) }
        return , $lista
    }
    return , (ConvertTo-TerminimalMapa $Novo)
}

# Junta duas listas de objetos: o que tem a mesma chave (name, id) é atualizado no lugar; o resto
# entra no fim.
function Merge-TerminimalListaPorChave {
    param($Atual, $Novos, [string]$Chave)
    $resultado = New-Object System.Collections.ArrayList
    if ($Atual -is [System.Collections.IList]) {
        foreach ($item in $Atual) { [void]$resultado.Add($item) }
    }
    foreach ($novo in $Novos) {
        $valorChave = [string](Get-TerminimalPropriedade $novo $Chave)
        $posicao = -1
        for ($i = 0; $i -lt $resultado.Count; $i++) {
            $existente = $resultado[$i]
            if (($existente -is [System.Collections.IDictionary]) -and ([string](Get-TerminimalPropriedade $existente $Chave) -eq $valorChave)) {
                $posicao = $i
                break
            }
        }
        if ($posicao -ge 0) { $resultado[$posicao] = Merge-TerminimalProfundo $resultado[$posicao] $novo }
        else { [void]$resultado.Add((ConvertTo-TerminimalMapa $novo)) }
    }
    return , $resultado
}

# As teclas de um atalho, em minúsculas, como lista.
function Get-TerminimalTeclas {
    param($Valor)
    $teclas = New-Object System.Collections.Generic.List[string]
    if ($null -eq $Valor) { return , $teclas }
    if ($Valor -is [string]) { $teclas.Add($Valor.ToLowerInvariant()); return , $teclas }
    foreach ($t in $Valor) { if ($t -is [string]) { $teclas.Add($t.ToLowerInvariant()) } }
    return , $teclas
}

# Aplica o modelo do Terminimal (config\terminal.json) num settings.json, mantendo o
# que é do usuário: outros perfis, outros atalhos, chaves desconhecidas. Não altera $Atual.
function Merge-TerminimalSettings {
    param($Atual, $Modelo)
    if ($null -eq $Modelo) { throw 'Modelo do Terminal não informado.' }
    if ($null -eq $Atual) { $Atual = [ordered]@{ '$schema' = 'https://aka.ms/terminal-profiles-schema' } }
    $r = ConvertTo-TerminimalMapa $Atual
    $guidPs = Get-TerminimalGuidPowerShell $r

    # Configurações gerais
    $globais = Get-TerminimalPropriedade $Modelo 'globais'
    if ($globais) { foreach ($k in @($globais.get_Keys())) { $r[$k] = Merge-TerminimalProfundo (Get-TerminimalPropriedade $r $k) $globais[$k] } }
    $seAusente = Get-TerminimalPropriedade $Modelo 'globaisSeAusente'
    if ($seAusente) { foreach ($k in @($seAusente.get_Keys())) { if (-not $r.Contains($k)) { $r[$k] = ConvertTo-TerminimalMapa $seAusente[$k] } } }
    $r['defaultProfile'] = $guidPs

    # Perfis (aceita o formato antigo, em que "profiles" era uma lista)
    $perfis = Get-TerminimalPropriedade $r 'profiles'
    if ($perfis -is [System.Collections.IList]) { $perfis = [ordered]@{ defaults = [ordered]@{}; list = $perfis } }
    if (-not ($perfis -is [System.Collections.IDictionary])) { $perfis = [ordered]@{} }
    if (-not ((Get-TerminimalPropriedade $perfis 'defaults') -is [System.Collections.IDictionary])) { $perfis['defaults'] = [ordered]@{} }
    if (-not ((Get-TerminimalPropriedade $perfis 'list') -is [System.Collections.IList])) { $perfis['list'] = New-Object System.Collections.ArrayList }

    $padroes = Get-TerminimalPropriedade $Modelo 'padroes'
    if ($padroes) { foreach ($k in @($padroes.get_Keys())) { $perfis['defaults'][$k] = Merge-TerminimalProfundo (Get-TerminimalPropriedade $perfis['defaults'] $k) $padroes[$k] } }

    $perfisModelo = Get-TerminimalPropriedade $Modelo 'perfis' @()
    foreach ($modeloPerfil in $perfisModelo) {
        $novo = Resolve-TerminimalMarcadores (ConvertTo-TerminimalMapa $modeloPerfil) $guidPs
        $guid = ([string]$novo['guid']).ToLowerInvariant()
        $existente = $null
        foreach ($p in $perfis['list']) {
            if (($p -is [System.Collections.IDictionary]) -and ([string](Get-TerminimalPropriedade $p 'guid')).ToLowerInvariant() -eq $guid) {
                $existente = $p
                break
            }
        }
        if ($existente) {
            foreach ($k in @($novo.get_Keys())) { if ($k -ne 'seNovo') { $existente[$k] = Merge-TerminimalProfundo (Get-TerminimalPropriedade $existente $k) $novo[$k] } }
        }
        else {
            $entrada = [ordered]@{}
            foreach ($k in @($novo.get_Keys())) { if ($k -ne 'seNovo') { $entrada[$k] = $novo[$k] } }
            $extra = Get-TerminimalPropriedade $novo 'seNovo'
            if ($extra) { foreach ($k in @($extra.get_Keys())) { $entrada[$k] = $extra[$k] } }
            [void]$perfis['list'].Add($entrada)
        }
    }
    $r['profiles'] = $perfis

    # Esquema de cores e tema da janela
    $r['schemes'] = Merge-TerminimalListaPorChave (Get-TerminimalPropriedade $r 'schemes') (Get-TerminimalPropriedade $Modelo 'esquemas' @()) 'name'
    $r['themes'] = Merge-TerminimalListaPorChave (Get-TerminimalPropriedade $r 'themes') (Get-TerminimalPropriedade $Modelo 'temas' @()) 'name'

    # Ações e atalhos: tira os ids antigos e as teclas que vão ser usadas, depois acrescenta os nossos
    $atalhosModelo = Get-TerminimalPropriedade $Modelo 'atalhos' @()
    $teclasNossas = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $idsNossos = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($a in $atalhosModelo) {
        foreach ($t in (Get-TerminimalTeclas (Get-TerminimalPropriedade $a 'keys'))) { [void]$teclasNossas.Add($t) }
        [void]$idsNossos.Add([string](Get-TerminimalPropriedade $a 'id'))
    }
    $antigos = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $idsAntigos = Get-TerminimalPropriedade $Modelo 'acoesAntigas' @()
    foreach ($id in $idsAntigos) { [void]$antigos.Add([string]$id) }

    $acoes = New-Object System.Collections.ArrayList
    $acoesAtuais = Get-TerminimalPropriedade $r 'actions' @()
    foreach ($acao in $acoesAtuais) {
        if (-not ($acao -is [System.Collections.IDictionary])) { [void]$acoes.Add($acao); continue }
        if ($antigos.Contains([string](Get-TerminimalPropriedade $acao 'id'))) { continue }
        if ($acao.Contains('keys')) {
            $teclasAcao = Get-TerminimalTeclas $acao['keys']
            $restantes = @($teclasAcao | Where-Object { -not $teclasNossas.Contains($_) })
            if ($restantes.Count -eq 0) { $acao.Remove('keys') }
            elseif ($restantes.Count -eq 1) { $acao['keys'] = $restantes[0] }
            else { $acao['keys'] = New-Object System.Collections.ArrayList (, $restantes) }
        }
        [void]$acoes.Add($acao)
    }
    $r['actions'] = Merge-TerminimalListaPorChave $acoes (Get-TerminimalPropriedade $Modelo 'acoes' @()) 'id'

    # Os nossos atalhos ficam onde já estavam: o Terminal reordena a lista quando regrava o arquivo
    $nossosPorId = @{}
    foreach ($a in $atalhosModelo) { $nossosPorId[[string](Get-TerminimalPropriedade $a 'id')] = $a }
    $postos = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $atalhos = New-Object System.Collections.ArrayList
    $atalhosAtuais = Get-TerminimalPropriedade $r 'keybindings' @()
    foreach ($b in $atalhosAtuais) {
        if ($b -is [System.Collections.IDictionary]) {
            $id = [string](Get-TerminimalPropriedade $b 'id')
            if ($antigos.Contains($id)) { continue }
            if ($idsNossos.Contains($id)) {
                if ($postos.Add($id)) { [void]$atalhos.Add((Merge-TerminimalProfundo $b $nossosPorId[$id])) }
                continue
            }
            $colide = $false
            foreach ($t in (Get-TerminimalTeclas (Get-TerminimalPropriedade $b 'keys'))) { if ($teclasNossas.Contains($t)) { $colide = $true } }
            if ($colide) { continue }
        }
        [void]$atalhos.Add($b)
    }
    foreach ($a in $atalhosModelo) {
        if ($postos.Add([string](Get-TerminimalPropriedade $a 'id'))) { [void]$atalhos.Add((ConvertTo-TerminimalMapa $a)) }
    }
    $r['keybindings'] = $atalhos

    # Menu de nova aba e fontes de perfis desligadas
    $menu = Get-TerminimalPropriedade $Modelo 'menuNovaAba'
    if ($menu) { $r['newTabMenu'] = Merge-TerminimalProfundo (Get-TerminimalPropriedade $r 'newTabMenu') (Resolve-TerminimalMarcadores (ConvertTo-TerminimalMapa $menu) $guidPs) }
    $desligadas = New-Object System.Collections.ArrayList
    $fontesAtuais = Get-TerminimalPropriedade $r 'disabledProfileSources' @()
    $fontesModelo = Get-TerminimalPropriedade $Modelo 'fontesDesativadas' @()
    foreach ($f in $fontesAtuais) { if (-not $desligadas.Contains($f)) { [void]$desligadas.Add($f) } }
    foreach ($f in $fontesModelo) { if (-not $desligadas.Contains($f)) { [void]$desligadas.Add($f) } }
    $r['disabledProfileSources'] = $desligadas

    return $r
}

# As pastas iniciais (Projetos, Trabalho) que algum perfil do Terminal ainda usa. Quem trocou a pasta
# do perfil não precisa que o instalador crie a antiga de novo.
function Get-TerminimalPastasUsadas {
    param([string[]]$Pastas, $Settings)
    $usadas = New-Object System.Collections.Generic.List[string]
    foreach ($pasta in $Pastas) {
        $padrao = '%USERPROFILE%\' + (Split-Path -Leaf $pasta)
        foreach ($mapa in $Settings) {
            $lista = Get-TerminimalPropriedade (Get-TerminimalPropriedade $mapa 'profiles') 'list' @()
            $inicio = @($lista | ForEach-Object { [string](Get-TerminimalPropriedade $_ 'startingDirectory') })
            if ($inicio -contains $padrao -or $inicio -contains $pasta) { $usadas.Add($pasta); break }
        }
    }
    return , $usadas
}

# Os arquivos em que o Windows Terminal guarda, em texto puro, o conteúdo das abas para restaurar na
# próxima abertura (buffer_{guid}.txt e elevated_{guid}.txt, ao lado do settings.json).
function Get-TerminimalConteudoSalvo {
    param([string[]]$Terminais)
    $achados = New-Object System.Collections.Generic.List[string]
    foreach ($caminho in $Terminais) {
        $pasta = Split-Path -Parent $caminho
        if (-not (Test-Path -LiteralPath $pasta)) { continue }
        foreach ($arquivo in @(Get-ChildItem -LiteralPath $pasta -File -Filter '*.txt' -ErrorAction SilentlyContinue)) {
            if ($arquivo.Name -match '^(buffer|elevated)_\{?[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\}?\.txt$') { $achados.Add($arquivo.FullName) }
        }
    }
    return , $achados
}

# ---------------------------------------------------------------- perfil do PowerShell

# Os arquivos que vão para a pasta de configuração (~\.config\terminal).
function Get-TerminimalArquivosConfig {
    return , @('perfil.ps1', 'perfil-visual.ps1', 'perfil-comandos.ps1', 'perfil-rede.ps1', 'perfil-dados.ps1', 'grafite.omp.json', 'backup.ps1')
}

# O comando que carrega o perfil num PowerShell 7 novo e conta como ficou cada parte dele: linhas
# "PARTE arquivo=ok|falta|antivirus|erro: ..." e PERFIL_OK se o perfil.ps1 rodou. Sem try em volta: ele
# faria um erro sem importância parar o perfil no meio, o que não acontece no uso normal. Numa linha
# só e sem aspas duplas, por causa do Invoke-Pwsh.
function Get-TerminimalComandoPerfil {
    param([string]$PastaConfig)
    $perfil = ConvertTo-TerminimalLiteral ([System.IO.Path]::Combine($PastaConfig, 'perfil.ps1'))
    $modelo = @'
$TerminimalPartes = $null; $Error.Clear(); . CAMINHO;
if ($TerminimalPartes) { foreach ($p in $TerminimalPartes.GetEnumerator()) { 'PARTE ' + $p.Key + '=' + $p.Value }; 'PERFIL_OK' }
elseif (Get-Command Write-UiLinha -ErrorAction Ignore) { 'PARTE perfil.ps1=erro: é de outra versão do Terminimal. Rode instalar.bat -Modo config' }
elseif ($Error.Count -gt 0) {
$f = $Error[0]; if ($f.ErrorRecord) { $f = $f.ErrorRecord };
if ($f.FullyQualifiedErrorId -match '^(ScriptContainedMaliciousContent|ScriptHasAdminBlockedContent)') { 'PARTE perfil.ps1=antivirus' }
else { 'PARTE perfil.ps1=erro: ' + $f.Exception.Message } }
'@
    return ($modelo -replace "`r?`n", ' ').Replace('CAMINHO', $perfil)
}

# Lê a saída do comando acima.
function ConvertFrom-TerminimalPartes {
    param([string[]]$Linhas)
    $r = @{ Carregou = $false; Antivirus = @(); Faltam = @(); Erros = @() }
    foreach ($linha in $Linhas) {
        $texto = ([string]$linha).Trim()
        if ($texto -eq 'PERFIL_OK') { $r.Carregou = $true; continue }
        if ($texto -notmatch '^PARTE ([^=]+)=(.*)$') { continue }
        $arquivo = $Matches[1]
        $estado = $Matches[2]
        if ($estado -eq 'antivirus') { $r.Antivirus += $arquivo }
        elseif ($estado -eq 'falta') { $r.Faltam += $arquivo }
        elseif ($estado -ne 'ok') { $r.Erros += ('{0}: {1}' -f $arquivo, ($estado -replace '^erro: ', '')) }
    }
    return $r
}

# O que fazer quando o antivírus bloqueia o perfil. O caminho é a liberação por quem cuida dele.
function Get-TerminimalDicaAntivirus {
    return 'O bloqueio é um alarme falso do antivírus, e reinstalar não resolve. Não desligue a proteção: peça ao TI (ou ao fabricante) para analisar os arquivos. O passo a passo está em https://github.com/guilhermehenn/terminimal/blob/main/docs/antivirus.md'
}

# A linha que o $PROFILE ganha. Dentro da pasta do usuário fica com $HOME, para funcionar
# mesmo se o perfil for copiado para outra máquina.
function New-TerminimalPonteiro {
    param([string]$PastaConfig)
    # Path.Combine em vez de Join-Path: o Join-Path recusa unidades que não existem nesta máquina
    $alvo = [System.IO.Path]::Combine($PastaConfig, 'perfil.ps1')
    $casa = [Environment]::GetFolderPath('UserProfile')
    if ($casa -and $alvo.StartsWith($casa + '\', [StringComparison]::OrdinalIgnoreCase)) {
        $resto = $alvo.Substring($casa.Length)
        # Entre aspas duplas, $ e crase teriam outro sentido
        if ($resto -notmatch '[$`\u201C\u201D\u201E]') { return '. "$HOME' + $resto + '"' }
    }
    return '. ' + (ConvertTo-TerminimalLiteral $alvo)
}

# A linha que carrega o perfil.ps1: o caminho entre aspas duplas (pode ter apóstrofo), entre
# aspas simples ('' dentro) ou sem aspas.
function Get-TerminimalPadraoPonteiro {
    return '^\s*\.\s+(?:"[^"\r\n]*[\\/]perfil\.ps1"|''(?:[^''\r\n]|'''')*[\\/]perfil\.ps1''|[^\s"'']*[\\/]perfil\.ps1)\s*$'
}

# O perfil já carrega o perfil.ps1 do Terminimal?
function Test-TerminimalPonteiro {
    param([string]$Conteudo)
    if (-not $Conteudo) { return $false }
    return [bool]($Conteudo -match ('(?im)' + (Get-TerminimalPadraoPonteiro)))
}

# Tira de um perfil as linhas que carregam o perfil.ps1. Devolve o texto que sobra (vazio se só
# havia isso) e quantas linhas saíram.
function Remove-TerminimalPonteiro {
    param([string]$Conteudo)
    $padrao = '(?i)' + (Get-TerminimalPadraoPonteiro)
    $ficam = New-Object System.Collections.Generic.List[string]
    $removidas = 0
    foreach ($linha in ([string]$Conteudo -split "`r?`n")) {
        if ($linha -match $padrao) { $removidas++ } else { $ficam.Add($linha) }
    }
    $texto = ($ficam -join "`r`n").TrimEnd()
    if (-not $texto.Trim()) { $texto = '' }
    return @{ Texto = $texto; Removidas = $removidas }
}

# ---------------------------------------------------------------- fonte

# A GeistMono Nerd Font está registrada (usuário ou máquina)?
function Test-TerminimalFonte {
    param([string]$Familia = 'GeistMono')
    $chaves = @(
        'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts',
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts'
    )
    foreach ($chave in $chaves) {
        $valores = Get-ItemProperty -Path $chave -ErrorAction SilentlyContinue
        if ($null -eq $valores) { continue }
        foreach ($p in $valores.PSObject.Properties) {
            if ($p.Name -like "$Familia*Nerd*") { return $true }
            if (([string]$p.Value) -like "*$Familia*NerdFont*") { return $true }
        }
    }
    return $false
}

# "GeistMonoNerdFontMono-BoldItalic" -> "GeistMono Nerd Font Mono Bold Italic"
function Get-TerminimalNomeFonte {
    param([string]$Base)
    $partes = $Base -split '-', 2
    $familia = ($partes[0] -replace 'NerdFont', ' Nerd Font ')
    $estilo = ''
    if ($partes.Count -gt 1) { $estilo = $partes[1] -creplace '([a-z])([A-Z])', '$1 $2' }
    return (("$familia $estilo") -replace '\s+', ' ').Trim()
}

# Instala, só para o usuário atual, as fontes .otf e .ttf de uma pasta. Devolve quantas.
function Install-TerminimalFonteUsuario {
    param([string]$Pasta)
    $destino = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
    New-Item -ItemType Directory -Path $destino -Force | Out-Null
    $chave = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
    if (-not (Test-Path -Path $chave)) { New-Item -Path $chave -Force | Out-Null }
    $quantas = 0
    foreach ($arquivo in @(Get-ChildItem -LiteralPath $Pasta -Recurse -File | Where-Object { @('.otf', '.ttf') -contains $_.Extension.ToLowerInvariant() })) {
        if ($arquivo.Name -like '*Propo*') { continue }
        $alvo = Join-Path $destino $arquivo.Name
        Copy-Item -LiteralPath $arquivo.FullName -Destination $alvo -Force
        $tipo = 'TrueType'
        if ($arquivo.Extension -ieq '.otf') { $tipo = 'OpenType' }
        $nome = '{0} ({1})' -f (Get-TerminimalNomeFonte $arquivo.BaseName), $tipo
        New-ItemProperty -Path $chave -Name $nome -Value $alvo -PropertyType String -Force | Out-Null
        $quantas++
    }
    return $quantas
}

# ---------------------------------------------------------------- backup e desfazer

# Copia os arquivos que vão mudar e grava um manifesto. Arquivos que não existiam também
# entram no manifesto: o desfazer apaga o que o instalador criou.
function New-TerminimalBackup {
    param(
        [Parameter(Mandatory = $true)][string]$Raiz,
        [Parameter(Mandatory = $true)]$Itens,
        [string]$Tipo = 'instalacao',
        [System.Collections.IDictionary]$Extra = @{}
    )
    $nome = Get-Date -Format 'yyyy-MM-dd_HHmmss'
    $pasta = Join-Path $Raiz $nome
    $n = 1
    while (Test-Path -LiteralPath $pasta) {
        $n++
        $pasta = Join-Path $Raiz ('{0}_{1}' -f $nome, $n)
    }
    New-Item -ItemType Directory -Path $pasta -Force | Out-Null

    $registros = New-Object System.Collections.ArrayList
    $i = 0
    foreach ($item in $Itens) {
        $i++
        $origem = [string](Get-TerminimalPropriedade $item 'Origem')
        $existia = Test-Path -LiteralPath $origem -PathType Leaf
        $arquivo = '{0:D2}-{1}' -f $i, (Split-Path -Leaf $origem)
        if ($existia) { Copy-Item -LiteralPath $origem -Destination (Join-Path $pasta $arquivo) -Force }
        [void]$registros.Add([ordered]@{
                nome    = [string](Get-TerminimalPropriedade $item 'Nome')
                origem  = $origem
                existia = $existia
                arquivo = $arquivo
            })
    }
    $extraMapa = [ordered]@{}
    foreach ($k in @($Extra.get_Keys())) { $extraMapa[[string]$k] = $Extra[$k] }
    $manifesto = [ordered]@{
        versao = 1
        tipo   = $Tipo
        criado = (Get-Date).ToString('s')
        itens  = $registros
        extra  = $extraMapa
    }
    $json = ConvertTo-TerminimalJson $manifesto
    [System.IO.File]::WriteAllText((Join-Path $pasta 'manifesto.json'), $json, (New-Object System.Text.UTF8Encoding($false)))
    return $pasta
}

# Anota no backup desta instalação um programa que o winget acabou de instalar. O que já estava no
# computador não entra: não é do Terminimal, e o desinstalador não pode tirá-lo.
function Add-TerminimalProgramaInstalado {
    param([string]$PastaBackup, [string]$Id)
    $arquivo = Join-Path $PastaBackup 'manifesto.json'
    $manifesto = ConvertFrom-TerminimalJson ([System.IO.File]::ReadAllText($arquivo))
    $programas = New-Object System.Collections.ArrayList
    foreach ($p in $manifesto['extra']['programas']) { if ($p) { [void]$programas.Add([string]$p) } }
    if ($programas -notcontains $Id) { [void]$programas.Add($Id) }
    $manifesto['extra']['programas'] = $programas
    [System.IO.File]::WriteAllText($arquivo, (ConvertTo-TerminimalJson $manifesto), (New-Object System.Text.UTF8Encoding($false)))
}

# Backups com manifesto, do mais novo para o mais antigo.
function Get-TerminimalBackups {
    param([string]$Raiz)
    $lista = New-Object System.Collections.ArrayList
    if (-not $Raiz -or -not (Test-Path -LiteralPath $Raiz)) { return , $lista }
    foreach ($pasta in @(Get-ChildItem -LiteralPath $Raiz -Directory | Sort-Object Name -Descending)) {
        $arquivo = Join-Path $pasta.FullName 'manifesto.json'
        if (-not (Test-Path -LiteralPath $arquivo)) { continue }
        try {
            $m = ConvertFrom-TerminimalJson ([System.IO.File]::ReadAllText($arquivo))
            $itens = Get-TerminimalPropriedade $m 'itens' @()
            $extra = Get-TerminimalPropriedade $m 'extra' ([ordered]@{})
            [void]$lista.Add(@{
                    Pasta  = $pasta.FullName
                    Nome   = $pasta.Name
                    Tipo   = [string](Get-TerminimalPropriedade $m 'tipo' 'instalacao')
                    Criado = [string](Get-TerminimalPropriedade $m 'criado' '')
                    Itens  = $itens
                    Extra  = $extra
                })
        }
        catch { }
    }
    return , $lista
}

# Quais backups o desfazer usa. A partir do mais novo, junta os de instalação até achar um
# desfazer: o mais antigo da sequência guarda como tudo estava antes do Terminimal.
# Devolve a lista do mais antigo para o mais novo (vazia se não há o que desfazer).
function Get-TerminimalCadeiaDesfazer {
    param($Backups)
    $cadeia = New-Object System.Collections.ArrayList
    foreach ($b in $Backups) {
        if ($b.Tipo -eq 'desfazer') { break }
        if ($b.Tipo -eq 'instalacao') { [void]$cadeia.Insert(0, $b) }
    }
    return , $cadeia
}

# Para cada arquivo, o registro mais antigo da sequência (é como ele estava no começo).
function Get-TerminimalItensOriginais {
    param($Cadeia)
    $vistos = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $itens = New-Object System.Collections.ArrayList
    foreach ($b in $Cadeia) {
        foreach ($item in $b.Itens) {
            $origem = [string](Get-TerminimalPropriedade $item 'origem')
            if (-not $vistos.Add($origem)) { continue }
            [void]$itens.Add(@{
                    Nome    = [string](Get-TerminimalPropriedade $item 'nome')
                    Origem  = $origem
                    Existia = [bool](Get-TerminimalPropriedade $item 'existia')
                    Arquivo = (Join-Path $b.Pasta ([string](Get-TerminimalPropriedade $item 'arquivo')))
                })
        }
    }
    return , $itens
}

# O primeiro valor guardado para uma chave do "extra" ao longo da sequência.
function Get-TerminimalExtraOriginal {
    param($Cadeia, [string]$Chave, $Padrao = $null)
    foreach ($b in $Cadeia) {
        if (($b.Extra -is [System.Collections.IDictionary]) -and $b.Extra.Contains($Chave)) { return , $b.Extra[$Chave] }
    }
    return , $Padrao
}

# Volta os arquivos: restaura o que existia e apaga o que o instalador criou.
function Restore-TerminimalArquivos {
    param($Itens)
    $acoes = New-Object System.Collections.ArrayList
    foreach ($item in $Itens) {
        $acao = 'sem mudança'
        if ($item.Existia) {
            $pai = Split-Path -Parent $item.Origem
            if ($pai) { New-Item -ItemType Directory -Path $pai -Force | Out-Null }
            Copy-Item -LiteralPath $item.Arquivo -Destination $item.Origem -Force
            $acao = 'restaurado'
        }
        elseif (Test-Path -LiteralPath $item.Origem) {
            Remove-Item -LiteralPath $item.Origem -Force
            $acao = 'removido'
        }
        [void]$acoes.Add(@{ Nome = $item.Nome; Origem = $item.Origem; Acao = $acao })
    }
    return , $acoes
}

# Até a 1.0.0 o projeto se chamava Terminal Grafite e guardava os backups em outra pasta.
# Move esses backups para a pasta nova; se a nova já existe, junta só as pastas que faltam.
# Devolve quantas pastas de backup foram movidas.
function Move-TerminimalDadosAntigos {
    param([hashtable]$C)
    $antiga = [string]$C.DadosAntigos
    if (-not $antiga -or -not (Test-Path -LiteralPath $antiga)) { return 0 }
    $velhos = Join-Path $antiga 'backups'
    $quantos = 0
    if (Test-Path -LiteralPath $velhos) { $quantos = @(Get-ChildItem -LiteralPath $velhos -Directory).Count }
    if (-not (Test-Path -LiteralPath $C.Dados)) {
        $pai = Split-Path -Parent $C.Dados
        if ($pai) { New-Item -ItemType Directory -Path $pai -Force | Out-Null }
        Move-Item -LiteralPath $antiga -Destination $C.Dados
        return $quantos
    }
    $quantos = 0
    $novos = Join-Path $C.Dados 'backups'
    New-Item -ItemType Directory -Path $novos -Force | Out-Null
    if (Test-Path -LiteralPath $velhos) {
        foreach ($pasta in @(Get-ChildItem -LiteralPath $velhos -Directory)) {
            $destino = Join-Path $novos $pasta.Name
            if (-not (Test-Path -LiteralPath $destino)) {
                Move-Item -LiteralPath $pasta.FullName -Destination $destino
                $quantos++
            }
        }
    }
    if (@(Get-ChildItem -LiteralPath $antiga -Recurse -File -Force).Count -eq 0) { Remove-Item -LiteralPath $antiga -Recurse -Force }
    return $quantos
}

# ---------------------------------------------------------------- Git

# As chaves do Git que deixam os diffs e os conflitos com o delta.
function Get-TerminimalGitConfig {
    return [ordered]@{
        'core.pager'             = 'delta'
        'interactive.diffFilter' = 'delta --color-only'
        'delta.navigate'         = 'true'
        'delta.line-numbers'     = 'true'
        'delta.syntax-theme'     = 'ansi'
        'merge.conflictStyle'    = 'zdiff3'
    }
}

# O estilo zdiff3 (o conflito mostra também a versão original) existe desde o Git 2.35. Num Git mais
# antigo, esse valor faz o merge parar com erro.
function Test-TerminimalGitZdiff3 {
    param([string]$TextoVersao)
    if ($TextoVersao -notmatch '(\d+)\.(\d+)') { return $false }
    $maior = [int]$Matches[1]
    $menor = [int]$Matches[2]
    return (($maior -gt 2) -or ($maior -eq 2 -and $menor -ge 35))
}

# O Git já tem nome e e-mail? Só responde sim ou não: os valores são dados pessoais e não passam pelo
# log, que as pessoas mandam para pedir ajuda.
function Test-TerminimalIdentidadeGit {
    $anterior = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        foreach ($chave in 'user.name', 'user.email') {
            $valor = & git config --global --get $chave 2>$null
            if (-not $valor) { return $false }
        }
        return $true
    }
    finally { $ErrorActionPreference = $anterior }
}

# ---------------------------------------------------------------- desinstalação

# O settings.json tem algo do Terminimal (ou do guia que veio antes dele)? Tema ou esquema
# Grafite, ou ações User.Terminimal.* e User.Grafite.*.
function Test-TerminimalSettingsDoTerminimal {
    param($Settings)
    if (-not ($Settings -is [System.Collections.IDictionary])) { return $false }
    if ([string](Get-TerminimalPropriedade $Settings 'theme') -eq 'Grafite') { return $true }
    $esquemas = Get-TerminimalPropriedade $Settings 'schemes' @()
    foreach ($e in $esquemas) {
        if (($e -is [System.Collections.IDictionary]) -and [string](Get-TerminimalPropriedade $e 'name') -eq 'Grafite') { return $true }
    }
    $acoes = Get-TerminimalPropriedade $Settings 'actions' @()
    foreach ($a in $acoes) {
        if (($a -is [System.Collections.IDictionary]) -and [string](Get-TerminimalPropriedade $a 'id') -match '^User\.(Terminimal|Grafite)\.') { return $true }
    }
    return $false
}

# O que fazer com cada chave do Git que o Terminimal usa. Devolve só as que mudam, com o valor a
# gravar ($null = apagar a chave). Com o valor de antes guardado no backup, volta a ele; sem ele,
# apaga a chave só se ela ainda tiver o valor do Terminimal.
function Get-TerminimalGitDesfazer {
    param([System.Collections.IDictionary]$Atual, $Original)
    $nossos = Get-TerminimalGitConfig
    $mudancas = [ordered]@{}
    foreach ($k in @($nossos.get_Keys())) {
        $agora = $null
        if ($null -ne $Atual -and $Atual.Contains($k)) { $agora = $Atual[$k] }
        if (($Original -is [System.Collections.IDictionary]) -and $Original.Contains($k)) {
            $antes = $Original[$k]
            if (([string]$antes -ne [string]$agora) -or (($null -eq $antes) -ne ($null -eq $agora))) { $mudancas[$k] = $antes }
        }
        elseif (($null -ne $agora) -and ([string]$agora -eq [string]$nossos[$k])) { $mudancas[$k] = $null }
    }
    return $mudancas
}

# As pastas dos módulos do Terminimal que existem nas pastas de módulos do usuário.
function Get-TerminimalModulosInstalados {
    param([string[]]$Pastas)
    $achados = New-Object System.Collections.ArrayList
    $modulos = Get-TerminimalModulos
    foreach ($pasta in $Pastas) {
        if (-not $pasta) { continue }
        foreach ($m in $modulos) {
            $caminho = Join-Path $pasta $m
            if (Test-Path -LiteralPath $caminho) { [void]$achados.Add($caminho) }
        }
    }
    return , $achados
}

# Os arquivos da GeistMono Nerd Font numa pasta de fontes (as outras fontes ficam).
function Get-TerminimalArquivosFonte {
    param([string]$Pasta)
    $lista = New-Object System.Collections.ArrayList
    if (-not $Pasta -or -not (Test-Path -LiteralPath $Pasta)) { return , $lista }
    foreach ($a in @(Get-ChildItem -LiteralPath $Pasta -File)) {
        if ($a.Name -like 'GeistMono*NerdFont*' -and @('.otf', '.ttf') -contains $a.Extension.ToLowerInvariant()) { [void]$lista.Add($a.FullName) }
    }
    return , $lista
}

# O caminho é um link (junção ou link simbólico) para outro lugar?
function Test-TerminimalLink {
    param($Item)
    return (@('Junction', 'SymbolicLink') -contains [string](Get-TerminimalPropriedade $Item 'LinkType'))
}

# Apaga um arquivo ou uma pasta inteira sem entrar em links: de um link sai só ele, nunca o que está
# do outro lado. Não depende de como cada versão do Remove-Item -Recurse trata os links.
function Remove-TerminimalArvore {
    param([Parameter(Mandatory = $true)][string]$Caminho)
    $item = Get-Item -LiteralPath $Caminho -Force -ErrorAction Stop
    if ($item -is [System.IO.DirectoryInfo]) {
        if (Test-TerminimalLink $item) { [System.IO.Directory]::Delete($item.FullName, $false); return }
        foreach ($filho in @(Get-ChildItem -LiteralPath $item.FullName -Force -ErrorAction Stop)) { Remove-TerminimalArvore $filho.FullName }
    }
    Remove-Item -LiteralPath $item.FullName -Force -ErrorAction Stop
}

# Os programas que o Terminimal instalou, pelo que cada instalação anotou no backup dela. Os outros já
# estavam no computador e não são dele. Conhecido é $false se alguma instalação não anotou (feita
# antes da 1.2.0) ou se não há registro: aí não dá para saber.
function Get-TerminimalProgramasInstalados {
    param($Backups)
    $ids = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $instalacoes = @($Backups | Where-Object { $_.Tipo -eq 'instalacao' })
    $conhecido = $instalacoes.Count -gt 0
    foreach ($b in $instalacoes) {
        if (-not ($b.Extra -is [System.Collections.IDictionary]) -or -not $b.Extra.Contains('programas')) { $conhecido = $false; continue }
        foreach ($id in $b.Extra['programas']) { [void]$ids.Add([string]$id) }
    }
    return @{ Conhecido = $conhecido; Ids = @($ids) }
}

# Arquivos em uso (uma fonte aberta pelo Terminal, um módulo carregado) saem no próximo login:
# grava um script que apaga a lista e depois se apaga, e o registra no RunOnce do usuário. Se o
# Terminimal for instalado de novo antes disso, o script não apaga nada.
function Register-TerminimalLimpeza {
    param([hashtable]$C, [string[]]$Caminhos)
    $linhas = New-Object System.Collections.Generic.List[string]
    $linhas.Add('# Terminimal: termina a desinstalação no próximo login (arquivos que estavam em uso).')
    $linhas.Add('# Se o Terminimal foi instalado de novo, não apaga nada. No fim, este arquivo se apaga.')
    # Toda instalação começa gravando um backup em Dados\backups: se a pasta voltou, o Terminimal também
    $marca = ConvertTo-TerminimalLiteral (Join-Path $C.Dados 'backups')
    $linhas.Add("if (-not (Test-Path -LiteralPath $marca)) {")
    foreach ($alvo in $Caminhos) {
        $linhas.Add(('    Remove-Item -LiteralPath {0} -Recurse -Force -ErrorAction SilentlyContinue' -f (ConvertTo-TerminimalLiteral $alvo)))
    }
    $linhas.Add('}')
    $linhas.Add('Remove-Item -LiteralPath $PSCommandPath -Force -ErrorAction SilentlyContinue')
    $pai = Split-Path -Parent $C.Limpeza
    if ($pai) { New-Item -ItemType Directory -Path $pai -Force | Out-Null }
    [System.IO.File]::WriteAllText($C.Limpeza, (($linhas -join "`r`n") + "`r`n"), (New-Object System.Text.UTF8Encoding($true)))
    if (-not $C.Sandbox) {
        $ps51 = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        # RemoteSigned basta: o script é criado aqui, não vem da internet
        $comando = '"{0}" -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -WindowStyle Hidden -File "{1}"' -f $ps51, $C.Limpeza
        $chave = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce'
        if (-not (Test-Path -Path $chave)) { New-Item -Path $chave -Force | Out-Null }
        New-ItemProperty -Path $chave -Name 'TerminimalLimpeza' -Value $comando -PropertyType String -Force | Out-Null
    }
}

# Cancela a limpeza que uma desinstalação deixou para o próximo login (o Terminimal está sendo
# instalado de novo). Devolve $true se havia uma.
function Stop-TerminimalLimpeza {
    param([hashtable]$C)
    $havia = $false
    if ($C.Limpeza -and (Test-Path -LiteralPath $C.Limpeza)) {
        Remove-Item -LiteralPath $C.Limpeza -Force -ErrorAction SilentlyContinue
        $havia = $true
    }
    if (-not $C.Sandbox) {
        $chave = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce'
        if (Get-ItemProperty -Path $chave -Name 'TerminimalLimpeza' -ErrorAction SilentlyContinue) {
            Remove-ItemProperty -Path $chave -Name 'TerminimalLimpeza' -ErrorAction SilentlyContinue
            $havia = $true
        }
    }
    return $havia
}
