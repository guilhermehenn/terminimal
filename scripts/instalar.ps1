#Requires -Version 5.1
# Terminimal · instala e configura o Windows Terminal, o PowerShell 7, o prompt, a
# fonte, os módulos e o backup automático. Pergunta tudo no começo e depois roda sozinho.
#
# Uso:  instalar.bat [-Modo <modo>] [-Sim] [-Detalhes] [-SemCor] [-SemGit]
#                    [-SemBackupAutomatico] [-Nome <nome>] [-Ajuda]
#
# Modos:
#   completa      instala o que faltar, configura e confere (recomendado)
#   essencial     o mesmo, sem as ferramentas extras (bat, ripgrep, fd, eza, delta...)
#   config        só aplica tema, perfil e Terminal; não instala programas
#   diagnostico   só confere o que há; não muda nada
#   desfazer      volta o Terminal e o perfil para antes da primeira instalação
#
# Para tirar tudo o que o Terminimal instala e configura, use o desinstalar.bat.
#
# Opções:
#   -Sim                  responde "sim" a tudo e não mostra o menu (modo completa)
#   -Detalhes             mostra a saída completa dos comandos (também vai para o log)
#   -SemCor               sem cores
#   -SemGit               não mexe na configuração do Git
#   -SemBackupAutomatico  não cria a tarefa de backup semanal
#   -Nome <nome>          nome no cartão de boas-vindas (padrão: seu usuário do Windows)
#   -Ajuda                mostra esta ajuda
#
# Códigos de saída: 0 deu certo · 1 não deu certo · 2 opção desconhecida
param(
    [string]$Modo = '',
    [string]$Nome = '',
    [switch]$Sim,
    [switch]$Detalhes,
    [switch]$SemCor,
    [switch]$SemGit,
    [switch]$SemBackupAutomatico,
    [switch]$Ajuda
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false) } catch { }

$EsteScript = $PSCommandPath
$NomeTarefa = 'Backup do Terminal'
# Versão e SHA-256 fixos: um arquivo diferente do publicado é descartado. Para trocar a versão, copie o
# hash da linha GeistMono.zip do SHA-256.txt da release.
$UrlFonte = 'https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1/GeistMono.zip'
$HashFonte = '4799A6C340F3993CEA7F59C256C723AFB3E70233471EA9042D92F153B87EF83E'
$Modos = @('completa', 'essencial', 'config', 'diagnostico', 'desfazer')

# Mostra o cabeçalho de comentários deste arquivo.
function Show-Ajuda {
    $linhas = Get-Content -LiteralPath $EsteScript -Encoding UTF8
    foreach ($linha in ($linhas | Select-Object -Skip 1)) {
        if (-not $linha.StartsWith('#')) { break }
        Write-Host ($linha -replace '^# ?', '')
    }
}

if ($Ajuda) {
    Show-Ajuda
    exit 0
}
$desconhecidas = @($args)
if ($Modo) {
    $Modo = $Modo.ToLowerInvariant().Replace('ó', 'o').Replace('ç', 'c').Replace('ã', 'a')
    if ($Modo -eq 'configuracao') { $Modo = 'config' }
    if ($Modos -notcontains $Modo) { $desconhecidas += "-Modo $Modo" }
}
if ($desconhecidas.Count -gt 0) {
    Write-Host ('Opção desconhecida: {0}' -f ($desconhecidas -join ' '))
    Write-Host ''
    Show-Ajuda
    exit 2
}

# Com AppLocker ou WDAC, o PowerShell roda em modo restrito e boa parte do instalador não funciona.
if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') {
    Write-Host ''
    Write-Host '  [x] O PowerShell está em modo restrito nesta máquina (AppLocker ou WDAC).'
    Write-Host '      O Terminimal não consegue rodar assim. Peça ao suporte de TI para liberar o script.'
    exit 1
}

# A biblioteca vem antes de tudo: aberto a partir do PowerShell 7, o Windows PowerShell herda a
# pasta de módulos do 7, e a correção precisa vir antes do primeiro comando que dependa dela.
. ($PSScriptRoot + '\lib\terminimal.ps1')
Repair-TerminimalPastaModulos

$Raiz = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$script:CachePwsh = $null
$script:UiAssumeYes = [bool]$Sim
$script:UiVerbose = [bool]$Detalhes
$script:UiNoColor = [bool]$SemCor
. (Join-Path $PSScriptRoot 'lib\ui.ps1')
. (Join-Path $PSScriptRoot 'lib\comandos.ps1')

# ---------------------------------------------------------------- situação atual

# Levanta o estado da máquina: programas, fonte, módulos, perfil, Terminal, Git, tarefa.
function Get-Situacao {
    param([hashtable]$C, [string]$ModoAtual, [switch]$Rapido)
    $s = @{}
    $s.Sandbox = [bool]$C.Sandbox
    $s.Winget = (-not $s.Sandbox) -and (Test-UiCommand 'winget')
    $s.Internet = $false
    $s.Pacotes = @()
    $s.Fonte = $true
    $s.ModulosFaltando = @()
    $s.Politica = ''
    $s.PoliticaTravada = $false
    $s.PoliticaUsuario = ''
    $s.Perfil = $C.Perfil

    $instala = @('completa', 'essencial', 'diagnostico') -contains $ModoAtual
    if (-not $s.Sandbox) {
        if ($instala) {
            if (-not $Rapido) { $s.Internet = Test-TerminimalInternet }
            $lista = Get-TerminimalPacotes -ComExtras:($ModoAtual -ne 'essencial')
            $s.Pacotes = @($lista | ForEach-Object { @{ Pacote = $_; Instalado = (Test-TerminimalPacote $_) } })
        }
        $s.Fonte = Test-TerminimalFonte
    }
    $script:Pwsh = Find-TerminimalPwsh
    $s.Pwsh = $script:Pwsh

    # O PowerShell 7 diz onde fica o perfil dele (Documentos pode estar no OneDrive), a
    # política de execução e quais módulos já tem.
    if ($s.Pwsh -and -not $s.Sandbox) {
        $modulos = Get-TerminimalModulos
        $consulta = '$PROFILE; ' + (Get-TerminimalConsultaPolitica) + '; (Get-ExecutionPolicy -Scope MachinePolicy).ToString(); (Get-ExecutionPolicy -Scope UserPolicy).ToString(); (Get-ExecutionPolicy -Scope CurrentUser).ToString(); (Get-Module -ListAvailable ' + ($modulos -join ',') + ' | ForEach-Object Name | Sort-Object -Unique) -join '','''
        # A consulta leva meio segundo; no resumo final ela só é refeita se algo foi instalado
        if ($Rapido -and $script:CachePwsh) { $r = $script:CachePwsh }
        else {
            $r = Invoke-Pwsh $consulta
            $script:CachePwsh = $r
        }
        $linhas = @($r.Saida | Where-Object { $_ -ne $null })
        if ($r.Codigo -eq 0 -and $linhas.Count -ge 5) {
            if (-not $s.Perfil) { $s.Perfil = $linhas[0].Trim() }
            $s.Politica = $linhas[1].Trim()
            $s.PoliticaTravada = ($linhas[2].Trim() -ne 'Undefined') -or ($linhas[3].Trim() -ne 'Undefined')
            $s.PoliticaUsuario = $linhas[4].Trim()
            $presentes = @()
            if ($linhas.Count -ge 6) { $presentes = @($linhas[5].Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
            $s.ModulosFaltando = @($modulos | Where-Object { $presentes -notcontains $_ })
        }
        else {
            $s.ModulosFaltando = $modulos
        }
    }
    elseif (-not $s.Sandbox) {
        $s.ModulosFaltando = Get-TerminimalModulos
    }
    if (-not $s.Perfil) { $s.Perfil = Get-TerminimalPerfilPadrao }

    $conteudo = ''
    if (Test-Path -LiteralPath $s.Perfil) { $conteudo = [string](Get-Content -LiteralPath $s.Perfil -Raw -Encoding UTF8) }
    $s.PerfilOk = Test-TerminimalPonteiro $conteudo
    $s.PerfilTemOutraCoisa = ($conteudo.Trim().Length -gt 0) -and -not $s.PerfilOk

    # Arquivos de configuração iguais aos do projeto?
    $diferentes = New-Object System.Collections.Generic.List[string]
    $arquivosConfig = Get-TerminimalArquivosConfig
    foreach ($arquivoConfig in $arquivosConfig) {
        $destino = Join-Path $C.Config $arquivoConfig
        if (-not (Test-Path -LiteralPath $destino)) { $diferentes.Add("$arquivoConfig (falta)"); continue }
        $a = (Get-FileHash -LiteralPath (Join-Path $Raiz "config\$arquivoConfig") -Algorithm SHA256).Hash
        $b = (Get-FileHash -LiteralPath $destino -Algorithm SHA256).Hash
        if ($a -ne $b) { $diferentes.Add($arquivoConfig) }
    }
    $s.ArquivosDiferentes = $diferentes.ToArray()
    $s.ArquivosOk = ($diferentes.Count -eq 0)

    # settings.json do Terminal: quais existem e se já estão com o Terminimal
    $s.Terminais = @($C.Terminal | Where-Object { Test-Path -LiteralPath $_ })
    $s.TerminalOk = $s.Terminais.Count -gt 0
    $juntos = New-Object System.Collections.ArrayList
    foreach ($caminho in $s.Terminais) {
        try {
            $atual = ConvertFrom-TerminimalJson ([System.IO.File]::ReadAllText($caminho))
            $junto = Merge-TerminimalSettings $atual $script:Modelo
            [void]$juntos.Add($junto)
            if (-not (Test-TerminimalIgual $junto $atual)) { $s.TerminalOk = $false }
        }
        catch { $s.TerminalOk = $false }
    }
    # Sem settings.json, ou só com arquivos que não dá para ler, vale o modelo
    if ($juntos.Count -eq 0) { [void]$juntos.Add((Merge-TerminimalSettings $null $script:Modelo)) }
    $s.Pastas = Get-TerminimalPastasUsadas $C.Pastas $juntos
    $s.ConteudoSalvo = Get-TerminimalConteudoSalvo $s.Terminais

    # Git, backup automático e sudo
    $s.Git = (-not $s.Sandbox) -and (Test-UiCommand 'git')
    $s.GitDeltaOk = $false
    if ($s.Git) {
        $pager = Invoke-UiCapture 'git' @('config', '--global', '--get', 'core.pager')
        $s.GitDeltaOk = ($pager.Text.Trim() -eq 'delta')
    }
    $s.Tarefa = $false
    $s.TarefaExiste = $false
    $s.TarefaBypass = $false
    if (-not $s.Sandbox) {
        $tarefa = Get-ScheduledTask -TaskName $NomeTarefa -ErrorAction SilentlyContinue
        if ($tarefa) {
            $s.TarefaExiste = $true
            $acoes = @($tarefa.Actions | ForEach-Object { [string]$_.Arguments })
            $s.Tarefa = [bool](@($acoes | Where-Object { $_ -like '*backup.ps1*' }).Count)
            $s.TarefaBypass = $s.Tarefa -and [bool](@($acoes | Where-Object { $_ -match '-ExecutionPolicy\s+Bypass' }).Count)
        }
    }
    $s.Sudo = $true
    if (-not $s.Sandbox -and (Test-Path -LiteralPath (Join-Path $env:SystemRoot 'System32\sudo.exe'))) {
        $chave = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Sudo' -ErrorAction SilentlyContinue
        $s.Sudo = [bool](Get-TerminimalPropriedade $chave 'Enabled' 0)
    }
    return $s
}

# Os pacotes de um grupo que ainda não estão instalados.
function Get-Faltando {
    param($Situacao, [string]$Grupo)
    return @($Situacao.Pacotes | Where-Object { -not $_.Instalado -and $_.Pacote.Grupo -eq $Grupo } | ForEach-Object { $_.Pacote })
}

# ---------------------------------------------------------------- etapas

# Instala pelo winget, com nova tentativa e dica para cada erro.
function Install-Pacotes {
    param([object[]]$Pacotes, [string]$PastaBackup)
    $script:CachePwsh = $null
    foreach ($p in $Pacotes) {
        $argumentos = @('install', '--id', $p.Id, '--exact', '--source', 'winget',
            '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity', '--silent')
        $resultado = 'erro'
        $r = $null
        for ($tentativa = 1; $tentativa -le 2; $tentativa++) {
            $r = Invoke-ComIndicador ('{0} ({1})' -f $p.Nome, $p.Id) 'winget' $argumentos
            $resultado = Get-TerminimalResultadoWinget $r.Codigo
            if (Test-TerminimalSucessoWinget $resultado) { break }
            if ($tentativa -eq 2) { break }
            if ($resultado -eq 'fonte') {
                Write-UiInfo 'Atualizando as fontes do winget para tentar de novo'
                [void](Invoke-UiCapture 'winget' @('source', 'update'))
            }
            elseif ($resultado -eq 'em-uso') {
                Write-UiInfo 'O programa está em uso ou há outra instalação em andamento; espero 15 s e tento de novo'
                Start-Sleep -Seconds 15
            }
            elseif (@('erro', 'rede') -contains $resultado) {
                Start-Sleep -Seconds 3
            }
            else { break }
        }
        if (Test-TerminimalSucessoWinget $resultado) {
            Write-UiDone $p.Nome $r.Segundos
            if ($resultado -ne 'ja-instalado') {
                # Sem a anotação, o desinstalador só deixa o programa no lugar
                try { Add-TerminimalProgramaInstalado $PastaBackup $p.Id }
                catch { Write-UiLog "Registro de $($p.Id): $($_.Exception.Message)" }
            }
            if ($resultado -eq 'reiniciar') { Write-UiWarn "$($p.Nome) pede que o Windows reinicie para terminar a instalação." }
        }
        else {
            Write-UiError "$($p.Nome): não foi instalado (código $($r.Codigo))"
            Write-UltimasLinhas $r.Saida
            Write-UiWarn ("{0}: {1}" -f $p.Nome, (Get-TerminimalDicaWinget $resultado $p.Id))
        }
    }
    Update-TerminimalPath
}

# Tenta registrar de novo o Instalador de Aplicativo quando o winget some.
function Repair-Winget {
    Write-UiInfo 'Tentando registrar de novo o Instalador de Aplicativo (winget)'
    try {
        Add-AppxPackage -RegisterByFamilyName -MainPackage 'Microsoft.DesktopAppInstaller_8wekyb3d8bbwe' -ErrorAction Stop
    }
    catch { Write-UiLog "Add-AppxPackage: $($_.Exception.Message)" }
    Update-TerminimalPath
    $alias = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps'
    if ((Test-Path -LiteralPath (Join-Path $alias 'winget.exe')) -and ($env:Path -notlike "*$alias*")) { $env:Path = "$env:Path;$alias" }
    return (Test-UiCommand 'winget')
}

# Baixa a GeistMono do Nerd Fonts e instala só para o usuário.
function Install-FonteDireta {
    $temp = Join-Path $env:TEMP ('terminimal-fonte-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $temp -Force | Out-Null
    $zip = Join-Path $temp 'GeistMono.zip'
    try {
        try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }
        $progresso = $ProgressPreference
        $ProgressPreference = 'SilentlyContinue'
        $inicio = Get-Date
        Start-UiSpinner 'GeistMono.zip (github.com/ryanoasis/nerd-fonts)'
        try { Invoke-WebRequest -Uri $UrlFonte -OutFile $zip -UseBasicParsing -TimeoutSec 180 }
        finally {
            Stop-UiSpinner
            $ProgressPreference = $progresso
        }
        Write-UiDone 'GeistMono.zip baixado' ((Get-Date) - $inicio).TotalSeconds
        $hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
        if ($hash -ne $HashFonte) {
            Write-UiLog "SHA-256 da fonte: $hash (esperado $HashFonte)"
            Write-UiError 'O arquivo da fonte não é igual ao publicado pelo Nerd Fonts e foi descartado'
            return $false
        }
        $pasta = Join-Path $temp 'fontes'
        Expand-Archive -LiteralPath $zip -DestinationPath $pasta -Force
        $quantas = Install-TerminimalFonteUsuario $pasta
        Write-UiLog "fontes instaladas: $quantas"
        return (($quantas -gt 0) -and (Test-TerminimalFonte))
    }
    catch {
        Write-UiLog "fonte direta: $($_.Exception.Message)"
        return $false
    }
    finally {
        Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# Instala a fonte pelo Oh My Posh e, se falhar, direto do Nerd Fonts.
function Install-Fonte {
    if (Test-TerminimalFonte) { Write-UiOk 'GeistMono Nerd Font já instalada'; return }
    $ok = $false
    if (Test-UiCommand 'oh-my-posh') {
        $r = Invoke-ComIndicador 'GeistMono Nerd Font (Oh My Posh)' 'oh-my-posh' @('font', 'install', 'GeistMono')
        $ok = ($r.Codigo -eq 0) -and (Test-TerminimalFonte)
        if ($ok) { Write-UiDone 'GeistMono Nerd Font' $r.Segundos }
        else { Write-UiInfo 'O Oh My Posh não instalou a fonte; vou baixar direto do Nerd Fonts' }
    }
    if (-not $ok) {
        $ok = Install-FonteDireta
        if ($ok) { Write-UiOk 'GeistMono Nerd Font instalada para o seu usuário' }
    }
    if (-not $ok) {
        Write-UiWarn 'A fonte não foi instalada. Baixe a GeistMono em https://www.nerdfonts.com/font-downloads, abra os arquivos .otf e clique em Instalar. Até lá o Terminal usa a Cascadia Mono.'
    }
}

# Instala os módulos no PowerShell 7 (Install-Module e, na falha, PSResourceGet).
function Install-Modulos {
    param([string[]]$Faltando)
    $script:CachePwsh = $null
    if (-not $script:Pwsh) {
        Write-UiWarn 'Os módulos ficaram de fora porque o PowerShell 7 não foi encontrado. Instale o PowerShell 7 e rode o instalador de novo.'
        return
    }
    foreach ($m in $Faltando) {
        $r = Invoke-Pwsh "Install-Module -Name $m -Repository PSGallery -Scope CurrentUser -Force -AllowClobber -ErrorAction Stop" "Módulo $m"
        if ($r.Codigo -ne 0) {
            Write-UiLog "Install-Module falhou; tentando Install-PSResource"
            $r = Invoke-Pwsh "Install-PSResource -Name $m -Scope CurrentUser -TrustRepository -Reinstall -ErrorAction Stop" "Módulo $m (PSResourceGet)"
        }
        if ($r.Codigo -eq 0) { Write-UiDone "Módulo $m" $r.Segundos }
        else {
            Write-UiError "Módulo $m não foi instalado"
            Write-UltimasLinhas $r.Saida
            Write-UiWarn "Módulo ${m}: numa aba do PowerShell 7, rode Install-Module $m -Scope CurrentUser"
        }
    }
}

# Copia a configuração, liga o $PROFILE, grava o local.ps1 e cria as pastas.
function Set-Arquivos {
    param([hashtable]$C, $Situacao)
    New-Item -ItemType Directory -Path $C.Config -Force | Out-Null
    # (não use $nome aqui: o PowerShell não diferencia maiúsculas e ele apagaria o -Nome)
    $arquivosConfig = Get-TerminimalArquivosConfig
    foreach ($arquivoConfig in $arquivosConfig) {
        $destino = Join-Path $C.Config $arquivoConfig
        Copy-Item -LiteralPath (Join-Path $Raiz "config\$arquivoConfig") -Destination $destino -Force
        Unblock-File -LiteralPath $destino -ErrorAction SilentlyContinue
    }
    Write-UiOk ('perfil, tema e backup em {0}' -f (Get-TerminimalCaminhoCurto $C.Config))

    $local = Join-Path $C.Config 'local.ps1'
    if ($Nome) {
        if (Test-Path -LiteralPath $local) {
            Write-UiWarn "O local.ps1 já existe e não foi alterado. Para mudar o nome do cartão, edite a linha `$NomeExibicao nele."
        }
        else {
            $texto = "# local.ps1 · Ajustes só desta máquina (carregado pelo perfil.ps1)`r`n`$NomeExibicao = {0}`r`n" -f (ConvertTo-TerminimalLiteral $Nome)
            [System.IO.File]::WriteAllText($local, $texto, (New-Object System.Text.UTF8Encoding($true)))
            Write-UiOk "Nome no cartão de boas-vindas: $Nome"
        }
    }

    foreach ($pasta in $Situacao.Pastas) {
        if (-not (Test-Path -LiteralPath $pasta)) {
            New-Item -ItemType Directory -Path $pasta -Force | Out-Null
            Write-UiOk ('Pasta criada: {0}' -f (Get-TerminimalCaminhoCurto $pasta))
        }
    }

    # $PROFILE do PowerShell 7 aponta para o perfil.ps1
    if ($Situacao.PerfilOk) {
        Write-UiOk ('O perfil do PowerShell 7 já carrega o Terminimal ({0})' -f (Get-TerminimalCaminhoCurto $Situacao.Perfil))
    }
    else {
        $pai = Split-Path -Parent $Situacao.Perfil
        New-Item -ItemType Directory -Path $pai -Force | Out-Null
        if ($Situacao.PerfilTemOutraCoisa) {
            $guardado = Join-Path $C.Config 'perfil-anterior.ps1'
            Copy-Item -LiteralPath $Situacao.Perfil -Destination $guardado -Force
            Write-UiWarn 'Seu perfil anterior do PowerShell foi guardado em perfil-anterior.ps1, na pasta de configuração. Se quiser algo dele, copie para o local.ps1.'
        }
        $linha = (New-TerminimalPonteiro $C.Config) + "`r`n"
        [System.IO.File]::WriteAllText($Situacao.Perfil, $linha, (New-Object System.Text.UTF8Encoding($true)))
        Write-UiOk ('Perfil do PowerShell 7 ligado ({0})' -f (Get-TerminimalCaminhoCurto $Situacao.Perfil))
    }

    if ($script:Escolhas.Politica) {
        $script:CachePwsh = $null
        $r = Invoke-Pwsh 'Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force'
        if ($r.Codigo -eq 0) { Write-UiOk 'Scripts locais liberados no PowerShell 7 (RemoteSigned, só para você)' }
        else { Write-UiWarn 'Não consegui mudar a política de execução. Numa aba do PowerShell 7, rode: Set-ExecutionPolicy -Scope CurrentUser RemoteSigned' }
    }
}

# Junta o modelo ao settings.json (ou cria um novo) e confere o arquivo gravado.
function Set-Terminal {
    param([string[]]$Alvos, $Situacao)
    if (@($Situacao.Terminais).Count -eq 0) {
        Write-UiInfo 'O Terminal ainda não criou o settings.json; vou criar um novo'
    }
    foreach ($caminho in $Alvos) {
        $atual = $null
        if (Test-Path -LiteralPath $caminho) {
            try {
                $atual = ConvertFrom-TerminimalJson ([System.IO.File]::ReadAllText($caminho))
            }
            catch {
                $quebrado = '{0}.invalido-{1}' -f $caminho, (Get-Date -Format 'yyyyMMdd-HHmmss')
                Move-Item -LiteralPath $caminho -Destination $quebrado -Force
                Write-UiWarn ('O settings.json tinha um erro e não dava para ler. Ele foi guardado como {0} e um novo foi criado.' -f (Split-Path -Leaf $quebrado))
                $atual = $null
            }
        }
        $novo = Merge-TerminimalSettings $atual $script:Modelo
        if (($null -ne $atual) -and (Test-TerminimalIgual $novo $atual)) {
            # Nada a mudar: não regrava, para o Terminal não recarregar à toa
            Write-UiOk ('O Terminal já estava com o Terminimal ({0})' -f (Get-TerminimalCaminhoCurto $caminho))
            continue
        }
        $json = ConvertTo-TerminimalJson $novo
        # Confere antes de gravar: um texto que não dá para ler de volta não entra no lugar do seu
        try { $null = ConvertFrom-TerminimalJson $json }
        catch {
            Write-UiLog "settings.json novo ilegível: $($_.Exception.Message)"
            Write-UiError 'O settings.json novo saiu com erro e não foi gravado'
            Write-UiWarn 'O visual do Terminal não foi aplicado. Mande o log numa issue: https://github.com/guilhermehenn/terminimal/issues'
            continue
        }
        $pai = Split-Path -Parent $caminho
        New-Item -ItemType Directory -Path $pai -Force | Out-Null
        [System.IO.File]::WriteAllText($caminho, $json, (New-Object System.Text.UTF8Encoding($false)))

        # Confere se o arquivo gravado é lido de volta
        try {
            $null = ConvertFrom-TerminimalJson ([System.IO.File]::ReadAllText($caminho))
            Write-UiOk ('Esquema Grafite, fonte, barra de rolagem, perfis e atalhos em {0}' -f (Get-TerminimalCaminhoCurto $caminho))
        }
        catch {
            Write-UiError "O settings.json gravado não ficou legível: $($_.Exception.Message)"
            Write-UiWarn 'O Terminal pode ter ficado com a configuração errada. Rode instalar.bat -Modo desfazer para voltar ao backup.'
        }
    }
}

# Configura o delta no Git e avisa se faltar nome ou e-mail.
function Set-Git {
    if (-not (Test-UiCommand 'git')) { Write-UiWarn 'O Git não foi encontrado; a configuração dele ficou de fora.'; return }
    if (Test-UiCommand 'delta') {
        $valores = Get-TerminimalGitConfig
        $comZdiff3 = Test-TerminimalGitZdiff3 (Invoke-UiCapture 'git' @('--version')).Text
        $falhas = 0
        foreach ($k in $valores.get_Keys()) {
            if ($k -eq 'merge.conflictStyle' -and -not $comZdiff3) {
                Write-UiLog 'merge.conflictStyle ficou de fora: zdiff3 pede o Git 2.35 ou mais novo'
                continue
            }
            $r = Invoke-UiCapture 'git' @('config', '--global', $k, $valores[$k])
            if ($r.Code -ne 0) { $falhas++ }
        }
        if ($falhas -eq 0) { Write-UiOk 'Git mostra diffs e conflitos com o delta, nas cores do Terminal' }
        else { Write-UiWarn 'Parte da configuração do Git não foi gravada. Veja o log.' }
    }
    else {
        Write-UiInfo 'O delta não está instalado; os diffs do Git ficam como estão'
    }
    if (-not (Test-TerminimalIdentidadeGit)) {
        Write-UiWarn 'O Git ainda não sabe seu nome e e-mail. Rode: git config --global user.name "Seu Nome" e git config --global user.email voce@exemplo.com'
    }
}

# O que a tarefa semanal roda: o Windows PowerShell com o backup.ps1. RemoteSigned basta, porque o
# arquivo é local; com Bypass, a tarefa teria uma permissão de que não precisa.
function Get-ComandoBackup {
    param([hashtable]$C)
    return @{
        Programa   = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        Argumentos = '-NoLogo -NoProfile -ExecutionPolicy RemoteSigned -WindowStyle Hidden -File "{0}"' -f (Join-Path $C.Config 'backup.ps1')
    }
}

# Até a 1.1.0 a tarefa rodava com Bypass. Troca só o comando: o dia e a hora ficam como estão.
function Update-TarefaBackup {
    param([hashtable]$C)
    $comando = Get-ComandoBackup $C
    try {
        $acao = New-ScheduledTaskAction -Execute $comando.Programa -Argument $comando.Argumentos
        Set-ScheduledTask -TaskName $NomeTarefa -Action $acao -ErrorAction Stop | Out-Null
        Write-UiOk 'A tarefa de backup não usa mais o modo Bypass do PowerShell'
    }
    catch {
        Write-UiLog "Set-ScheduledTask: $($_.Exception.Message)"
        Write-UiInfo 'Não consegui ajustar a tarefa de backup. Ela continua funcionando como antes.'
    }
}

# Cria a tarefa semanal de backup e roda o primeiro backup.
function Set-TarefaBackup {
    param([hashtable]$C)
    $comando = Get-ComandoBackup $C
    $criada = $false
    try {
        $acao = New-ScheduledTaskAction -Execute $comando.Programa -Argument $comando.Argumentos
        $quando = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Monday -At '09:00'
        $config = New-ScheduledTaskSettingsSet -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 10)
        Register-ScheduledTask -TaskName $NomeTarefa -Action $acao -Trigger $quando -Settings $config -Description 'Terminimal: ZIP da configuração em Documentos\Backups\Terminal' -Force -ErrorAction Stop | Out-Null
        $criada = $true
    }
    catch {
        Write-UiLog "Register-ScheduledTask: $($_.Exception.Message)"
        $linha = '/Create /F /SC WEEKLY /D MON /ST 09:00 /TN "{0}" /TR "\"{1}\" {2}"' -f $NomeTarefa, $comando.Programa, ($comando.Argumentos -replace '"', '\"')
        try {
            $p = Start-Process -FilePath 'schtasks.exe' -ArgumentList $linha -Wait -PassThru -WindowStyle Hidden
            $criada = ($p.ExitCode -eq 0)
        }
        catch { Write-UiLog "schtasks: $($_.Exception.Message)" }
    }
    if (-not $criada) {
        Write-UiWarn 'Não consegui criar a tarefa de backup. Rode o instalador numa aba PowerShell · admin, ou use backup-terminal quando quiser.'
        return $false
    }

    # Roda uma vez agora e espera o registro no backup.log
    $log = Join-Path $C.Backups 'backup.log'
    $antes = [datetime]::MinValue
    if (Test-Path -LiteralPath $log) { $antes = (Get-Item -LiteralPath $log).LastWriteTime }
    try { Start-ScheduledTask -TaskName $NomeTarefa -ErrorAction Stop }
    catch { [void](Invoke-UiCapture 'schtasks.exe' @('/Run', '/TN', $NomeTarefa)) }
    $inicio = Get-Date
    Start-UiSpinner 'Primeiro backup'
    $ok = $false
    try {
        while (((Get-Date) - $inicio).TotalSeconds -lt 90) {
            Start-Sleep -Seconds 2
            if ((Test-Path -LiteralPath $log) -and (Get-Item -LiteralPath $log).LastWriteTime -gt $antes) {
                $ultima = @(Get-Content -LiteralPath $log -Encoding UTF8 -Tail 1)
                $ok = ($ultima.Count -gt 0) -and ($ultima[0] -match '\sok:\s')
                break
            }
        }
    }
    finally { Stop-UiSpinner }
    if ($ok) {
        Write-UiDone 'Backup automático toda segunda às 9h; o primeiro já foi feito' ((Get-Date) - $inicio).TotalSeconds
    }
    else {
        Write-UiWarn ('A tarefa de backup foi criada, mas o primeiro backup não apareceu no log. Veja {0}.' -f (Get-TerminimalCaminhoCurto $log))
    }
    return $true
}

# Carrega o perfil num PowerShell 7 novo, mede o tempo e separa bloqueio do antivírus de erro.
function Test-Instalacao {
    param([hashtable]$C)
    $resultado = @{ PerfilOk = $null; Milissegundos = 0; Antivirus = @(); Erros = @() }
    if (-not $script:Pwsh) { return $resultado }
    if (-not (Test-Path -LiteralPath (Join-Path $C.Config 'perfil.ps1'))) { return $resultado }
    $anterior = $env:TERMINIMAL_SEM_CARTAO
    $env:TERMINIMAL_SEM_CARTAO = '1'
    try {
        $inicio = Get-Date
        $r = Invoke-Pwsh (Get-TerminimalComandoPerfil $C.Config)
        $resultado.Milissegundos = [int]((Get-Date) - $inicio).TotalMilliseconds
        $partes = ConvertFrom-TerminimalPartes $r.Saida
        $resultado.Antivirus = @($partes.Antivirus)
        $resultado.Erros = @($partes.Erros) + @($partes.Faltam | ForEach-Object { '{0}: não está na pasta' -f $_ })
        $resultado.PerfilOk = ($r.Codigo -eq 0) -and $partes.Carregou -and ($resultado.Antivirus.Count -eq 0) -and ($resultado.Erros.Count -eq 0)
        if (-not $resultado.PerfilOk -and $resultado.Antivirus.Count -eq 0 -and $resultado.Erros.Count -eq 0) {
            $resultado.Erros = @($r.Saida | Where-Object { $_ -and $_.Trim() -and $_ -notlike 'PARTE *' -and $_ -ne 'PERFIL_OK' })
        }
    }
    finally { $env:TERMINIMAL_SEM_CARTAO = $anterior }
    return $resultado
}

# Mostra como o perfil carregou e, se algo falhou, o que fazer.
function Write-TestePerfil {
    param([hashtable]$Teste)
    if ($Teste.PerfilOk) { Write-UiOk ('O perfil carrega sem erros ({0} ms)' -f $Teste.Milissegundos); return }
    if ($Teste.Antivirus.Count -gt 0) {
        Write-UiError ('O antivírus bloqueou: {0}' -f ($Teste.Antivirus -join ', '))
        if ($Teste.Antivirus -notcontains 'perfil.ps1') { Write-UiInfo 'O resto do perfil funciona; só os comandos desses arquivos ficam de fora.' }
        Write-UiWarn (Get-TerminimalDicaAntivirus)
    }
    if ($Teste.Erros.Count -gt 0 -or $Teste.Antivirus.Count -eq 0) {
        Write-UiError 'O perfil deu erro ao carregar'
        Write-UltimasLinhas $Teste.Erros
        Write-UiWarn 'O perfil deu erro ao carregar num PowerShell novo. Veja as linhas acima e o log.'
    }
}

# Traz os backups da 1.0.0 (Terminal Grafite, o nome antigo) para a pasta do Terminimal.
function Move-BackupsAntigos {
    param([hashtable]$C)
    $movidos = Move-TerminimalDadosAntigos $C
    if ($movidos -gt 0) { Write-UiInfo ('Backups da versão anterior (Terminal Grafite) movidos para {0}' -f (Get-TerminimalCaminhoCurto $C.Dados)) }
}

# Como estavam as chaves do Git que o instalador muda (null = não existia).
function Get-GitAntes {
    $antes = [ordered]@{}
    if (-not (Test-UiCommand 'git')) { return $antes }
    foreach ($k in (Get-TerminimalGitConfig).get_Keys()) {
        $r = Invoke-UiCapture 'git' @('config', '--global', '--get', $k)
        if ($r.Code -eq 0 -and $r.Text) { $antes[$k] = $r.Text.Trim() } else { $antes[$k] = $null }
    }
    return $antes
}

# ---------------------------------------------------------------- desfazer

# Volta arquivos, tarefa e Git para antes da primeira instalação.
function Invoke-Desfazer {
    param([hashtable]$C)
    $raizBackups = Join-Path $C.Dados 'backups'
    $todos = Get-TerminimalBackups $raizBackups
    $cadeia = Get-TerminimalCadeiaDesfazer $todos
    if ($cadeia.Count -eq 0) {
        Show-UiResult 'warn' 'Nada para desfazer' @('Não achei instalação feita por este instalador depois do último desfazer.', ('Backups: {0}' -f (Get-TerminimalCaminhoCurto $raizBackups)))
        return
    }
    $itens = Get-TerminimalItensOriginais $cadeia
    $tarefaExistia = [bool](Get-TerminimalExtraOriginal $cadeia 'tarefaExistia' $true)
    $gitAntes = Get-TerminimalExtraOriginal $cadeia 'git' $null
    $tarefaAgora = (-not $C.Sandbox) -and [bool](Get-ScheduledTask -TaskName $NomeTarefa -ErrorAction SilentlyContinue)

    Write-UiTitle ('O que vai acontecer (volta para {0})' -f $cadeia[0].Nome)
    $grupos = @(
        @{ Nome = 'Windows Terminal'; Itens = @($itens | Where-Object { $_.Nome -eq 'settings.json' }) },
        @{ Nome = 'Perfil'; Itens = @($itens | Where-Object { $_.Nome -eq 'Perfil (pwsh)' }) },
        @{ Nome = 'Arquivos'; Itens = @($itens | Where-Object { @('settings.json', 'Perfil (pwsh)') -notcontains $_.Nome }) }
    )
    foreach ($grupo in $grupos) {
        $voltam = @($grupo.Itens | Where-Object { $_.Existia } | ForEach-Object { $_.Nome } | Select-Object -Unique)
        $saem = @($grupo.Itens | Where-Object { -not $_.Existia -and (Test-Path -LiteralPath $_.Origem) } | ForEach-Object { $_.Nome } | Select-Object -Unique)
        if ($grupo.Nome -eq 'Arquivos') {
            if ($voltam.Count -gt 0) { Write-Plano 'update' 'Arquivos' ('voltam como estavam: {0}' -f (Join-Nomes $voltam)) }
            if ($saem.Count -gt 0) { Write-Plano 'run' 'Arquivos' ('saem, porque não existiam antes: {0}' -f (Join-Nomes $saem)) }
            continue
        }
        if ($voltam.Count -gt 0) { Write-UiPlanRow 'update' $grupo.Nome 'volta como estava antes da instalação' }
        if ($saem.Count -gt 0) { Write-UiPlanRow 'run' $grupo.Nome 'sai, porque não existia antes da instalação' }
    }
    if (-not $tarefaExistia -and $tarefaAgora) { Write-UiPlanRow 'run' 'Backup automático' 'a tarefa semanal é removida' }
    if ($gitAntes -is [System.Collections.IDictionary]) { Write-UiPlanRow 'update' 'Git' 'as opções do delta voltam como estavam' }
    if (Get-TerminimalExtraOriginal $cadeia 'politicaUsuario' '') { Write-UiPlanRow 'skip' 'Scripts locais' 'continuam liberados (RemoteSigned, só para você)' }
    Write-UiPlanRow 'skip' 'Programas e fonte' 'ficam instalados; para tirar, use o desinstalar.bat'
    Write-UiPlanRow 'ok' 'Estado atual' 'vira outro backup antes de qualquer mudança'
    Write-Host ''
    if ($script:UiInteractive -and -not (Read-UiConfirm 'Começar?' 's')) { Write-UiInfo 'Nada foi mudado.'; return }

    Set-UiSteps 3
    Write-UiStep 'Backup do estado atual'
    $itensAtuais = @($itens | ForEach-Object { @{ Nome = $_.Nome; Origem = $_.Origem } })
    $extra = [ordered]@{ tarefaExistia = $tarefaAgora }
    $pasta = New-TerminimalBackup -Raiz $raizBackups -Itens $itensAtuais -Tipo 'desfazer' -Extra $extra
    Write-UiOk ('Backup em {0}' -f (Get-TerminimalCaminhoCurto $pasta))

    Write-UiStep 'Arquivos'
    $acoes = Restore-TerminimalArquivos $itens
    $mudou = 0
    foreach ($a in $acoes) {
        $curto = Get-TerminimalCaminhoCurto $a.Origem
        if ($a.Acao -eq 'restaurado') { Write-UiOk ('{0} restaurado ({1})' -f $a.Nome, $curto); $mudou++ }
        elseif ($a.Acao -eq 'removido') { Write-UiOk ('{0} removido ({1})' -f $a.Nome, $curto); $mudou++ }
    }
    if ($mudou -eq 0) { Write-UiOk 'Nada a mudar' }

    Write-UiStep 'Backup automático e Git'
    if (-not $tarefaExistia -and $tarefaAgora) {
        Unregister-ScheduledTask -TaskName $NomeTarefa -Confirm:$false
        Write-UiOk 'Tarefa semanal removida'
    }
    if (($gitAntes -is [System.Collections.IDictionary]) -and (Test-UiCommand 'git')) {
        foreach ($k in @($gitAntes.get_Keys())) {
            if ($null -eq $gitAntes[$k]) { [void](Invoke-UiCapture 'git' @('config', '--global', '--unset', $k)) }
            else { [void](Invoke-UiCapture 'git' @('config', '--global', $k, [string]$gitAntes[$k])) }
        }
        Write-UiOk 'Opções do Git como estavam'
    }
    if (($tarefaExistia -or -not $tarefaAgora) -and -not ($gitAntes -is [System.Collections.IDictionary])) { Write-UiOk 'Nada a mudar' }

    Show-UiResult 'ok' 'Desfeito' @(
        'Feche todas as janelas do Terminal e abra de novo.',
        ('O estado de antes do desfazer está em {0}.' -f (Get-TerminimalCaminhoCurto $pasta)),
        "Tempo: $(Get-UiElapsed)."
    )
}

# ---------------------------------------------------------------- principal

Initialize-Ui -Name 'instalar' -LogDir (Join-Path $Raiz 'scripts\logs')
$exitCode = Invoke-UiMain {
    $C = Get-TerminimalCaminhos
    $so = Get-TerminimalSistema
    $script:Modelo = ConvertFrom-TerminimalJson ([System.IO.File]::ReadAllText((Join-Path $Raiz 'config\terminal.json')))

    $sub = 'versão {0} · {1}' -f (Get-TerminimalVersao), $so.Nome
    if ($so.Versao) { $sub += " $($so.Versao)" }
    if ($so.Arquitetura) { $sub += " ($($so.Arquitetura))" }
    Show-UiBanner 'Terminimal · instalação' $sub
    Write-UiKeyValue 'Pasta' $Raiz
    Write-UiKeyValue 'Log' $script:UiLogFile
    if ($C.Sandbox) { Write-UiKeyValue 'Teste' $C.Sandbox }

    if (-not $Modo) {
        $escolha = Read-UiMenu 'O que você quer fazer?' '1' @(
            '1|Completa|instala o que faltar, configura e confere',
            '2|Essencial|o mesmo, sem as ferramentas extras',
            '3|Configuração|só tema, perfil e Terminal; não instala programas',
            '4|Diagnóstico|só confere; não muda nada',
            '5|Desfazer|volta para antes da primeira instalação',
            '0|Sair|')
        if ($escolha -eq '0') { return }
        $Modo = @{ '1' = 'completa'; '2' = 'essencial'; '3' = 'config'; '4' = 'diagnostico'; '5' = 'desfazer' }[$escolha]
    }
    $nomesModo = @{ completa = 'Completa'; essencial = 'Essencial'; config = 'Só configuração'; diagnostico = 'Diagnóstico'; desfazer = 'Desfazer' }
    Write-Host ''
    Write-UiKeyValue 'Modo' $nomesModo[$Modo]

    if ($Modo -eq 'desfazer') {
        # Os backups da versão anterior precisam estar no lugar: é deles que sai o plano
        Move-BackupsAntigos $C
        Invoke-Desfazer $C
        return
    }

    if (-not $so.Windows11 -and -not $C.Sandbox) {
        Write-UiWarn 'Este Windows não é o 11. Quase tudo funciona, mas o sudo e alguns recursos do Terminal podem faltar.'
    }
    if ($so.Admin -and -not $C.Sandbox) {
        Write-UiInfo ('Rodando como administrador: tudo vai para a conta {0}. Se não é a sua conta do dia a dia, rode sem "Executar como administrador".' -f $env:USERNAME)
    }

    $s = Get-Situacao $C $Modo
    $instalaProgramas = @('completa', 'essencial') -contains $Modo
    $diagnostico = $Modo -eq 'diagnostico'
    $base = @(Get-Faltando $s 'base')
    $extras = @(Get-Faltando $s 'extra')
    $alvosTerminal = @($s.Terminais)
    if ($alvosTerminal.Count -eq 0) { $alvosTerminal = @($C.Terminal[0]) }

    # ── Plano ─────────────────────────────────────────────────────────
    if ($diagnostico) { Write-UiTitle 'Situação' } else { Write-UiTitle 'O que vai acontecer' }
    if ($C.Sandbox) {
        Write-UiPlanRow 'skip' 'Programas' 'ficam de fora no modo de teste'
    }
    elseif ($instalaProgramas -or $diagnostico) {
        if (-not $s.Winget) {
            if ($diagnostico) { Write-Plano 'warn' 'winget' 'não encontrado: o instalador não consegue baixar programas' }
            else { Write-Plano 'warn' 'winget' 'não encontrado: tento registrar de novo o Instalador de Aplicativo' }
        }
        elseif (-not $s.Internet) {
            if ($diagnostico) { Write-Plano 'warn' 'Internet' 'sem acesso ao github.com: só importa para instalar' }
            else { Write-Plano 'warn' 'Internet' 'sem acesso ao github.com: o que precisa baixar fica para depois' }
        }
        # Com tudo instalado, uma linha basta; o que falta aparece um por um
        $basePlano = @($s.Pacotes | Where-Object { $_.Pacote.Grupo -eq 'base' })
        $basePronta = @($basePlano | Where-Object { $_.Instalado } | ForEach-Object { $_.Pacote.Nome })
        if ($basePronta.Count -gt 0) {
            $textoBase = 'já instalados: {0}' -f ($basePronta -join ', ')
            if ($basePronta.Count -eq $basePlano.Count) {
                # Texto curto para caber numa linha: "Terminal, PowerShell 7, ... e fzf"
                $textoBase = Join-Nomes @($basePronta | ForEach-Object { $_ -replace '^Windows ', '' })
            }
            Write-Plano 'ok' 'Programas' $textoBase
        }
        foreach ($item in @($basePlano | Where-Object { -not $_.Instalado })) {
            if ($diagnostico) { Write-UiPlanRow 'warn' $item.Pacote.Nome 'falta' }
            else { Write-UiPlanRow 'install' $item.Pacote.Nome ('pelo winget ({0})' -f $item.Pacote.Id) }
        }
        if ($Modo -ne 'essencial') {
            $nomesExtras = ($extras | ForEach-Object { $_.Nome }) -join ', '
            if ($extras.Count -eq 0) { Write-UiPlanRow 'ok' 'Ferramentas' 'bat, ripgrep, fd, eza, delta, lazygit, jq e mais' }
            elseif ($diagnostico) { Write-Plano 'warn' 'Ferramentas' ('faltam: {0}' -f $nomesExtras) }
            else { Write-Plano 'install' 'Ferramentas' $nomesExtras }
        }
    }
    if (-not $C.Sandbox) {
        if ($s.Fonte) { Write-UiPlanRow 'ok' 'Fonte' 'GeistMono Nerd Font' }
        elseif ($instalaProgramas) { Write-UiPlanRow 'install' 'Fonte' 'GeistMono Nerd Font, só para o seu usuário' }
        else { Write-UiPlanRow 'warn' 'Fonte' 'GeistMono Nerd Font falta (o modo Completa instala)' }
        if ($s.ModulosFaltando.Count -eq 0) { Write-UiPlanRow 'ok' 'Módulos' 'Terminal-Icons, PSFzf e CompletionPredictor' }
        elseif ($instalaProgramas) { Write-Plano 'install' 'Módulos' ('no PowerShell 7: {0}' -f (Join-Nomes $s.ModulosFaltando)) }
        else { Write-Plano 'warn' 'Módulos' ('faltam no PowerShell 7: {0}' -f (Join-Nomes $s.ModulosFaltando)) }
    }

    if ($s.ArquivosOk) { Write-Plano 'ok' 'Arquivos' ('perfil, tema e backup em {0}' -f (Get-TerminimalCaminhoCurto $C.Config)) }
    elseif ($diagnostico) { Write-Plano 'warn' 'Arquivos' ('diferentes desta versão: {0}' -f ($s.ArquivosDiferentes -join ', ')) }
    else { Write-Plano 'update' 'Arquivos' ('perfil, tema e backup em {0}' -f (Get-TerminimalCaminhoCurto $C.Config)) }

    if ($s.PerfilOk) { Write-UiPlanRow 'ok' 'Perfil' 'o PowerShell 7 já carrega o Terminimal' }
    elseif ($diagnostico) { Write-UiPlanRow 'warn' 'Perfil' 'o $PROFILE do PowerShell 7 não carrega o perfil.ps1' }
    elseif ($s.PerfilTemOutraCoisa) { Write-Plano 'update' 'Perfil' 'o PowerShell 7 passa a carregar o Terminimal; o seu perfil atual é guardado em perfil-anterior.ps1' }
    else { Write-UiPlanRow 'install' 'Perfil' 'o PowerShell 7 passa a carregar o Terminimal' }

    if ($s.TerminalOk) { Write-UiPlanRow 'ok' 'Windows Terminal' 'esquema Grafite, fonte, perfis e atalhos' }
    elseif ($diagnostico) { Write-UiPlanRow 'warn' 'Windows Terminal' 'settings.json sem o Terminimal (ou desatualizado)' }
    else { Write-UiPlanRow 'update' 'Windows Terminal' 'esquema Grafite, fonte, rolagem, perfis e atalhos' }
    if ($s.ConteudoSalvo.Count -gt 0 -and -not $diagnostico) { Write-UiPlanRow 'run' 'Abas antigas' ('texto de sessões antigas sai do disco (arquivos: {0})' -f $s.ConteudoSalvo.Count) }

    $perguntarGit = (-not $diagnostico) -and (-not $SemGit) -and (-not $C.Sandbox) -and (-not $s.GitDeltaOk) -and ($s.Git -or ($base | Where-Object { $_.Id -eq 'Git.Git' }))
    if ($C.Sandbox -or $SemGit) { Write-UiPlanRow 'skip' 'Git' 'fica de fora nesta execução' }
    elseif ($s.GitDeltaOk) { Write-UiPlanRow 'ok' 'Git' 'diffs e conflitos com o delta' }
    elseif ($diagnostico) { Write-UiPlanRow 'skip' 'Git' 'diffs sem o delta' }
    elseif ($perguntarGit) { Write-UiPlanRow 'ask' 'Git' 'diffs e conflitos com o delta: pergunto agora' }

    $perguntarTarefa = (-not $diagnostico) -and (-not $SemBackupAutomatico) -and (-not $C.Sandbox) -and (-not $s.Tarefa)
    if ($C.Sandbox -or $SemBackupAutomatico) { Write-UiPlanRow 'skip' 'Backup automático' 'fica de fora nesta execução' }
    elseif ($s.TarefaBypass -and -not $diagnostico) { Write-UiPlanRow 'update' 'Backup automático' 'a tarefa deixa de usar o modo Bypass' }
    elseif ($s.Tarefa) { Write-UiPlanRow 'ok' 'Backup automático' 'tarefa semanal ligada' }
    elseif ($diagnostico) { Write-UiPlanRow 'skip' 'Backup automático' 'desligado' }
    else { Write-UiPlanRow 'ask' 'Backup automático' 'toda segunda às 9h: pergunto agora' }

    $precisaPolitica = $s.Pwsh -and (@('Restricted', 'AllSigned') -contains $s.Politica)
    if ($precisaPolitica) {
        if ($s.PoliticaTravada) { Write-UiPlanRow 'warn' 'Scripts locais' 'regra da empresa; o perfil pode não carregar' }
        elseif (-not $diagnostico) { Write-UiPlanRow 'ask' 'Scripts locais' 'liberar só para você (RemoteSigned): pergunto agora' }
        else { Write-UiPlanRow 'warn' 'Scripts locais' "bloqueados ($($s.Politica)): o perfil não carrega" }
    }
    if (-not $s.Sudo) { Write-UiPlanRow 'skip' 'sudo do Windows' 'desligado (opcional; explico no fim)' }
    if (-not $diagnostico) { Write-UiPlanRow 'ok' 'Backup' 'o que existe hoje é copiado antes de qualquer mudança' }

    # ── Diagnóstico: confere o perfil e termina ───────────────────────
    if ($diagnostico) {
        $teste = Test-Instalacao $C
        Write-UiTitle 'Verificação'
        if ($null -eq $teste.PerfilOk) { Write-UiInfo 'O perfil não foi testado (falta o PowerShell 7 ou o perfil.ps1)' }
        else { Write-TestePerfil $teste }
        $pendencias = @()
        if ($base.Count -gt 0) { $pendencias += 'programas' }
        if (-not $s.Fonte) { $pendencias += 'fonte' }
        if ($s.ModulosFaltando.Count -gt 0) { $pendencias += 'módulos' }
        if (-not $s.ArquivosOk) { $pendencias += 'arquivos' }
        if (-not $s.PerfilOk) { $pendencias += 'perfil' }
        if (-not $s.TerminalOk) { $pendencias += 'Windows Terminal' }
        if ($teste.Erros.Count -gt 0 -or ($teste.PerfilOk -eq $false -and $teste.Antivirus.Count -eq 0)) { $pendencias += 'erro no perfil' }
        if ($teste.Antivirus.Count -gt 0) { $pendencias += 'bloqueio do antivírus' }
        if (-not $C.Sandbox -and -not $s.Sudo) {
            Write-UiInfo 'Opcional: para usar o sudo do Windows, abra Configurações › Sistema › Avançado e ligue Habilitar sudo.'
        }
        Show-UiWarnings
        if ($pendencias.Count -eq 0) {
            Show-UiResult 'ok' 'Tudo certo' @('Nada para instalar ou corrigir.', "Tempo: $(Get-UiElapsed).")
        }
        else {
            $resolver = 'Para resolver, rode instalar.bat e escolha Completa.'
            if ($teste.Antivirus.Count -gt 0) {
                if ($pendencias.Count -eq 1) { $resolver = 'Reinstalar não resolve: quem libera é o TI ou o fabricante do antivírus.' }
                else { $resolver = 'Rode instalar.bat e escolha Completa. O bloqueio quem libera é o TI.' }
            }
            Show-UiResult 'warn' 'Há pendências' @(('Falta ou está diferente: {0}.' -f ($pendencias -join ', ')), $resolver)
        }
        return
    }

    # ── Perguntas, todas agora ────────────────────────────────────────
    Write-Host ''
    $script:Escolhas = @{ Git = $false; Tarefa = $false; Politica = $false; Abrir = $false }
    if ($perguntarGit) { $script:Escolhas.Git = Read-UiConfirm 'Configurar o Git para mostrar diffs e conflitos com o delta?' 's' }
    if ($perguntarTarefa) { $script:Escolhas.Tarefa = Read-UiConfirm 'Ativar o backup automático toda segunda às 9h?' 's' }
    if ($precisaPolitica -and -not $s.PoliticaTravada) { $script:Escolhas.Politica = Read-UiConfirm 'Liberar scripts locais no PowerShell 7 (RemoteSigned, só para você)?' 's' }
    if ($script:UiInteractive -and -not $C.Sandbox) { $script:Escolhas.Abrir = Read-UiConfirm 'Abrir o Terminal configurado no fim?' 's' }
    if ($script:UiInteractive -and -not (Read-UiConfirm 'Começar?' 's')) { Write-UiInfo 'Nada foi mudado.'; return }

    # ── Etapas ────────────────────────────────────────────────────────
    $etapas = 4
    if ($instalaProgramas -and -not $C.Sandbox) { $etapas += 3 }
    if ($script:Escolhas.Git) { $etapas++ }
    if ($script:Escolhas.Tarefa) { $etapas++ }
    Set-UiSteps $etapas

    Write-UiStep 'Backup do que existe hoje'
    Move-BackupsAntigos $C
    # Uma desinstalação recente pode ter deixado arquivos para apagar no próximo login
    if (Stop-TerminimalLimpeza $C) { Write-UiInfo 'A limpeza que a desinstalação deixou para o próximo login foi cancelada' }
    $itens = New-Object System.Collections.ArrayList
    foreach ($caminho in $alvosTerminal) { [void]$itens.Add(@{ Nome = 'settings.json'; Origem = $caminho }) }
    [void]$itens.Add(@{ Nome = 'Perfil (pwsh)'; Origem = $s.Perfil })
    $arquivosConfig = Get-TerminimalArquivosConfig
    if ($s.PerfilTemOutraCoisa) { $arquivosConfig += 'perfil-anterior.ps1' }
    if ($Nome -and -not (Test-Path -LiteralPath (Join-Path $C.Config 'local.ps1'))) { $arquivosConfig += 'local.ps1' }
    foreach ($nomeArquivo in $arquivosConfig) {
        [void]$itens.Add(@{ Nome = $nomeArquivo; Origem = (Join-Path $C.Config $nomeArquivo) })
    }
    # Os programas entram na lista um a um, depois de instalados: o desinstalador tira só estes
    $extra = [ordered]@{ tarefaExistia = $s.TarefaExiste; programas = @() }
    if ($script:Escolhas.Git) { $extra['git'] = Get-GitAntes }
    # A política de antes, para o desinstalador devolver
    if ($script:Escolhas.Politica -and $s.PoliticaUsuario) { $extra['politicaUsuario'] = $s.PoliticaUsuario }
    $pastaBackup = New-TerminimalBackup -Raiz (Join-Path $C.Dados 'backups') -Itens $itens -Tipo 'instalacao' -Extra $extra
    Write-UiOk ('Backup em {0}' -f (Get-TerminimalCaminhoCurto $pastaBackup))

    if ($instalaProgramas -and -not $C.Sandbox) {
        Write-UiStep 'Programas'
        $faltam = @($base + $extras)
        if ($faltam.Count -eq 0) { Write-UiOk 'Tudo já estava instalado' }
        else {
            if (-not $s.Winget) { $s.Winget = Repair-Winget }
            if (-not $s.Winget) {
                Write-UiWarn 'O winget não está disponível. Instale o Instalador de Aplicativo pela Microsoft Store (ms-windows-store://pdp/?productid=9NBLGGH4NNS1) e rode de novo.'
            }
            elseif (-not $s.Internet -and -not (Test-TerminimalInternet)) {
                Write-UiWarn 'Sem internet: os programas ficaram de fora. Conecte e rode o instalador de novo.'
            }
            else {
                Write-UiInfo 'Alguns programas pedem a confirmação do Windows. Clique em Sim quando aparecer.'
                Install-Pacotes $faltam $pastaBackup
            }
        }
        $script:Pwsh = Find-TerminimalPwsh

        Write-UiStep 'Fonte'
        if ($s.Fonte -or $s.Internet -or (Test-TerminimalInternet)) { Install-Fonte }
        else { Write-UiWarn 'Sem internet: a fonte ficou de fora. Conecte e rode o instalador de novo. Até lá o Terminal usa a Cascadia Mono.' }

        Write-UiStep 'Módulos do PowerShell 7'
        if ($s.ModulosFaltando.Count -eq 0) { Write-UiOk 'Terminal-Icons, PSFzf e CompletionPredictor já instalados' }
        elseif ($s.Internet -or (Test-TerminimalInternet 'https://www.powershellgallery.com')) { Install-Modulos $s.ModulosFaltando }
        else { Write-UiWarn 'Sem internet: os módulos ficaram de fora. Conecte e rode o instalador de novo.' }

        # O perfil do PowerShell 7 recém-instalado só fica conhecido depois da instalação
        if (-not $s.PerfilOk -and $script:Pwsh -and -not $C.Perfil) {
            $r = Invoke-Pwsh '$PROFILE'
            $caminho = @($r.Saida | Where-Object { $_ -and $_.Trim() } | Select-Object -First 1)
            if ($r.Codigo -eq 0 -and $caminho.Count -gt 0 -and $caminho[0].Trim() -ne $s.Perfil) {
                $s.Perfil = $caminho[0].Trim()
                $conteudo = ''
                if (Test-Path -LiteralPath $s.Perfil) { $conteudo = [string](Get-Content -LiteralPath $s.Perfil -Raw -Encoding UTF8) }
                $s.PerfilOk = Test-TerminimalPonteiro $conteudo
                $s.PerfilTemOutraCoisa = ($conteudo.Trim().Length -gt 0) -and -not $s.PerfilOk
            }
        }
    }

    Write-UiStep 'Arquivos e perfil'
    Set-Arquivos $C $s
    if ($s.TarefaBypass -and -not $SemBackupAutomatico) { Update-TarefaBackup $C }

    Write-UiStep 'Windows Terminal'
    Set-Terminal $alvosTerminal $s
    Clear-ConteudoSalvo $alvosTerminal

    if ($script:Escolhas.Git) {
        Write-UiStep 'Git'
        Set-Git
    }

    $tarefaOk = $s.Tarefa
    if ($script:Escolhas.Tarefa) {
        Write-UiStep 'Backup automático'
        $tarefaOk = Set-TarefaBackup $C
    }

    Write-UiStep 'Verificação'
    $teste = Test-Instalacao $C
    if ($null -eq $teste.PerfilOk) { Write-UiWarn 'O perfil não foi testado porque o PowerShell 7 não foi encontrado.' }
    else { Write-TestePerfil $teste }

    # ── Resumo ────────────────────────────────────────────────────────
    $final = Get-Situacao $C $Modo -Rapido
    Write-UiTitle 'Resumo'
    if (-not $C.Sandbox) {
        $baseFinal = @($final.Pacotes | Where-Object { $_.Pacote.Grupo -eq 'base' })
        $baseFaltando = @($baseFinal | Where-Object { -not $_.Instalado })
        if ($baseFaltando.Count -eq 0) { Write-UiRow 'Programas' ('{0} de {0}' -f $baseFinal.Count) 'ok' 'Ok' }
        else {
            Write-UiRow 'Programas' ('{0} de {1}' -f ($baseFinal.Count - $baseFaltando.Count), $baseFinal.Count) 'com pendências' 'Warn'
            foreach ($item in $baseFaltando) { Write-UiRow $item.Pacote.Nome '-' 'falta' 'Warn' }
        }
        if ($Modo -eq 'completa') {
            $faltamExtras = @(Get-Faltando $final 'extra')
            $total = @($final.Pacotes | Where-Object { $_.Pacote.Grupo -eq 'extra' }).Count
            if ($faltamExtras.Count -eq 0) { Write-UiRow 'Ferramentas' ('{0} de {0}' -f $total) 'ok' 'Ok' }
            else { Write-UiRow 'Ferramentas' ('{0} de {1}' -f ($total - $faltamExtras.Count), $total) 'com pendências' 'Warn' }
        }
        if ($final.Fonte) { Write-UiRow 'Fonte' 'GeistMono Nerd Font' 'ok' 'Ok' } else { Write-UiRow 'Fonte' 'Cascadia Mono' 'reserva' 'Warn' }
        if ($final.ModulosFaltando.Count -eq 0) { Write-UiRow 'Módulos' '3 de 3' 'ok' 'Ok' } else { Write-UiRow 'Módulos' ('faltam {0}' -f $final.ModulosFaltando.Count) 'com pendências' 'Warn' }
    }
    if ($final.PerfilOk) { Write-UiRow 'Perfil' 'PowerShell 7' 'ligado' 'Ok' } else { Write-UiRow 'Perfil' 'PowerShell 7' 'não ligado' 'Warn' }
    if ($final.TerminalOk) { Write-UiRow 'Windows Terminal' 'settings.json' 'Grafite' 'Ok' } else { Write-UiRow 'Windows Terminal' 'settings.json' 'pendente' 'Warn' }
    if ($teste.PerfilOk) { Write-UiRow 'Abertura' ('{0} ms' -f $teste.Milissegundos) 'ok' 'Ok' }
    if (-not $C.Sandbox) {
        if ($tarefaOk) { Write-UiRow 'Backup semanal' 'segunda, 9h' 'ligado' 'Ok' } else { Write-UiRow 'Backup semanal' '-' 'desligado' 'Dim' }
    }

    # ── Orientações que dependem da pessoa ────────────────────────────
    if (-not $C.Sandbox -and -not $final.Sudo) {
        Write-UiInfo 'Opcional: para usar o sudo do Windows, abra Configurações › Sistema › Avançado e ligue Habilitar sudo.'
    }
    Show-UiWarnings
    $linhas = @(
        'Feche todas as janelas do Terminal e abra de novo.',
        ('Backup do que havia antes: {0}' -f (Get-TerminimalCaminhoCurto $pastaBackup)),
        'Para desfazer: instalar.bat -Modo desfazer',
        "Tempo: $(Get-UiElapsed)."
    )
    if ($script:UiWarnings.Count -gt 0) { Show-UiResult 'warn' 'Pronto, com avisos' $linhas }
    else { Show-UiResult 'ok' 'Terminal pronto' $linhas }
    if ($script:UiLogFile) { Write-UiKeyValue 'Log' $script:UiLogFile }

    if ($script:Escolhas.Abrir -and (Test-UiCommand 'wt')) {
        try { Start-Process -FilePath 'wt.exe' } catch { Write-UiLog "wt: $($_.Exception.Message)" }
    }
}
exit $exitCode
