#Requires -Version 5.1
# Terminimal · desinstalador. Tira do computador o que o Terminimal pôs: a aparência e os atalhos
# do Terminal, o perfil do PowerShell, a configuração, o backup automático, as opções do Git e,
# no modo tudo, os programas, a fonte e os módulos. Antes de apagar, guarda uma cópia num ZIP.
#
# Uso:  desinstalar.bat [-Modo <modo>] [-Sim] [-ManterGit] [-Detalhes] [-SemCor] [-Ajuda]
#
# Modos:
#   tudo      configuração, programas, fonte e módulos (o Windows Terminal fica: é do Windows).
#             Os programas que você já tinha antes do Terminimal também ficam
#   config    só a configuração; programas, fonte e módulos ficam
#
# Opções:
#   -Sim        responde "sim" a tudo e não mostra o menu (modo tudo)
#   -ManterGit  no modo tudo, mantém o Git e o GitHub CLI
#   -Detalhes   mostra a saída completa dos comandos (também vai para o log)
#   -SemCor     sem cores
#   -Ajuda      mostra esta ajuda
#
# Códigos de saída: 0 deu certo · 1 não deu certo · 2 opção desconhecida
param(
    [string]$Modo = '',
    [switch]$Sim,
    [switch]$ManterGit,
    [switch]$Detalhes,
    [switch]$SemCor,
    [switch]$Ajuda
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false) } catch { }

$EsteScript = $PSCommandPath
$NomeTarefa = 'Backup do Terminal'
$Modos = @('tudo', 'config')
$IdsGit = @('Git.Git', 'GitHub.cli')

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
    $Modo = $Modo.ToLowerInvariant().Replace('ç', 'c').Replace('ã', 'a')
    if ($Modo -eq 'configuracao') { $Modo = 'config' }
    if ($Modos -notcontains $Modo) { $desconhecidas += "-Modo $Modo" }
}
if ($desconhecidas.Count -gt 0) {
    Write-Host ('Opção desconhecida: {0}' -f ($desconhecidas -join ' '))
    Write-Host ''
    Show-Ajuda
    exit 2
}

# Com AppLocker ou WDAC, o PowerShell roda em modo restrito e o desinstalador não funciona.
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
$script:Pwsh = ''
$script:CachePwsh = $null
$script:Presos = New-Object System.Collections.Generic.List[string]
$script:Escolhas = @{ Git = (-not $ManterGit) }
$script:UiAssumeYes = [bool]$Sim
$script:UiVerbose = [bool]$Detalhes
$script:UiNoColor = [bool]$SemCor
. (Join-Path $PSScriptRoot 'lib\ui.ps1')
. (Join-Path $PSScriptRoot 'lib\comandos.ps1')

# ---------------------------------------------------------------- situação

# Os programas que o modo tudo tira: os do instalador menos o Windows Terminal (é do Windows).
# O PowerShell 7 fica por último, porque esta janela pode depender dele.
function Get-ProgramasRemoviveis {
    $lista = Get-TerminimalPacotes -ComExtras
    $resto = @()
    $fim = @()
    foreach ($p in $lista) {
        if ($p.Id -eq 'Microsoft.WindowsTerminal') { continue }
        if (-not $script:Escolhas.Git -and $IdsGit -contains $p.Id) { continue }
        if ($p.Id -eq 'Microsoft.PowerShell') { $fim += $p } else { $resto += $p }
    }
    return , ($resto + $fim)
}

# Os nomes da GeistMono no registro de fontes do usuário.
function Get-FonteRegistro {
    $nomes = @()
    $valores = Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts' -ErrorAction SilentlyContinue
    if ($null -eq $valores) { return $nomes }
    foreach ($p in $valores.PSObject.Properties) {
        if (@('PSPath', 'PSParentPath', 'PSChildName', 'PSDrive', 'PSProvider') -contains $p.Name) { continue }
        if ($p.Name -like 'GeistMono*Nerd*' -or ([string]$p.Value) -like '*GeistMono*NerdFont*') { $nomes += $p.Name }
    }
    return $nomes
}

# Os nomes dos processos acima deste (quem abriu o desinstalador), em minúsculas.
function Get-Ancestrais {
    $nomes = @()
    try {
        $atual = $PID
        for ($i = 0; $i -lt 6; $i++) {
            $p = Get-CimInstance -ClassName Win32_Process -Filter ('ProcessId = {0}' -f $atual) -ErrorAction Stop
            if ($null -eq $p -or [int]$p.ParentProcessId -le 0) { break }
            $pai = Get-CimInstance -ClassName Win32_Process -Filter ('ProcessId = {0}' -f [int]$p.ParentProcessId) -ErrorAction Stop
            if ($null -eq $pai) { break }
            $nomes += ([string]$pai.Name).ToLowerInvariant()
            $atual = [int]$p.ParentProcessId
        }
    }
    catch { Write-UiLog "processos acima: $($_.Exception.Message)" }
    return $nomes
}

# Levanta o que o Terminimal deixou nesta máquina.
function Get-SituacaoDesinstalar {
    param([hashtable]$C, [string]$ModoAtual, $Backups = $null)
    $s = @{}
    $s.Sandbox = [bool]$C.Sandbox
    # O resumo final reaproveita os registros lidos no começo: nessa hora eles já foram apagados
    $s.Backups = $Backups

    # Windows Terminal: só os settings.json que têm algo do Terminimal
    $s.Terminais = @()
    foreach ($caminho in $C.Terminal) {
        if (-not (Test-Path -LiteralPath $caminho)) { continue }
        try {
            $mapa = ConvertFrom-TerminimalJson ([System.IO.File]::ReadAllText($caminho))
            if (Test-TerminimalSettingsDoTerminimal $mapa) { $s.Terminais += $caminho }
        }
        catch { Write-UiLog "settings.json que não dá para ler fica como está: $caminho" }
    }

    # Perfis do PowerShell 7 e do Windows PowerShell que carregam o perfil.ps1
    $script:Pwsh = Find-TerminimalPwsh
    $candidatos = New-Object System.Collections.ArrayList
    if ($C.Perfil) { [void]$candidatos.Add(@{ Caminho = $C.Perfil; Edicao = '7' }) }
    else {
        if ($script:Pwsh) {
            $r = Invoke-Pwsh '$PROFILE'
            $linhas = @($r.Saida | Where-Object { $_ -and $_.Trim() })
            if ($r.Codigo -eq 0 -and $linhas.Count -gt 0) { [void]$candidatos.Add(@{ Caminho = $linhas[0].Trim(); Edicao = '7' }) }
        }
        [void]$candidatos.Add(@{ Caminho = (Get-TerminimalPerfilPadrao); Edicao = '7' })
    }
    [void]$candidatos.Add(@{ Caminho = $C.Perfil51; Edicao = '5.1' })
    $s.Perfis = @()
    $vistos = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($candidato in $candidatos) {
        if (-not $candidato.Caminho -or -not $vistos.Add($candidato.Caminho)) { continue }
        if (-not (Test-Path -LiteralPath $candidato.Caminho)) { continue }
        $texto = [System.IO.File]::ReadAllText($candidato.Caminho)
        if (Test-TerminimalPonteiro $texto) { $s.Perfis += @{ Caminho = $candidato.Caminho; Edicao = $candidato.Edicao; Texto = $texto } }
    }
    $s.PerfilAnterior = ''
    $anterior = Join-Path $C.Config 'perfil-anterior.ps1'
    if (Test-Path -LiteralPath $anterior) { $s.PerfilAnterior = $anterior }

    # Configuração, dados do instalador e as pastas Projetos e Trabalho (só se estiverem vazias)
    $s.Config = Test-Path -LiteralPath $C.Config
    $s.Dados = @(@($C.Dados, $C.DadosAntigos) | Where-Object { $_ -and (Test-Path -LiteralPath $_) })
    $s.PastasVazias = @($C.Pastas | Where-Object { (Test-Path -LiteralPath $_) -and (@(Get-ChildItem -LiteralPath $_ -Force).Count -eq 0) -and -not (Test-TerminimalLink (Get-Item -LiteralPath $_ -Force)) })
    $s.ConteudoSalvo = Get-TerminimalConteudoSalvo $s.Terminais

    # Tarefa agendada, Git e política de scripts (só no Windows de verdade)
    $s.Tarefa = $false
    $s.Git = [ordered]@{}
    $s.Politica = ''
    if (-not $s.Sandbox) {
        if ($null -eq $s.Backups) { $s.Backups = Get-TerminimalBackups (Join-Path $C.Dados 'backups') }
        $cadeia = Get-TerminimalCadeiaDesfazer $s.Backups
        $s.Tarefa = [bool](Get-ScheduledTask -TaskName $NomeTarefa -ErrorAction SilentlyContinue)
        if (Test-UiCommand 'git') {
            $atual = [ordered]@{}
            foreach ($k in (Get-TerminimalGitConfig).get_Keys()) {
                $r = Invoke-UiCapture 'git' @('config', '--global', '--get', $k)
                if ($r.Code -eq 0 -and $r.Text) { $atual[$k] = $r.Text.Trim() } else { $atual[$k] = $null }
            }
            $s.Git = Get-TerminimalGitDesfazer $atual (Get-TerminimalExtraOriginal $cadeia 'git' $null)
        }
        $politica = [string](Get-TerminimalExtraOriginal $cadeia 'politicaUsuario' '')
        $validas = @('Undefined', 'Restricted', 'AllSigned', 'RemoteSigned', 'Unrestricted', 'Bypass')
        if ($script:Pwsh -and $validas -contains $politica) { $s.Politica = $politica }
    }

    # Só no modo tudo: módulos, fonte, programas e os dados que esses programas criam
    $s.Modulos = @()
    $s.Fonte = @()
    $s.FonteRegistro = @()
    $s.Programas = @()
    $s.ProgramasSeus = @()
    $s.ProgramasConhecidos = $false
    $s.DadosProgramas = @()
    if ($ModoAtual -eq 'tudo') {
        $modulos = Get-TerminimalModulosInstalados $C.Modulos
        $s.Modulos = @($modulos)
        $fontes = Get-TerminimalArquivosFonte $C.Fontes
        $s.Fonte = @($fontes)
        if (-not $s.Sandbox) {
            $s.FonteRegistro = @(Get-FonteRegistro)
            $loja = [bool](Get-AppxPackage -Name 'Microsoft.PowerShell' -ErrorAction SilentlyContinue)
            $programas = Get-ProgramasRemoviveis
            $presentes = @($programas | Where-Object { (Test-TerminimalPacote $_) -or ($_.Id -eq 'Microsoft.PowerShell' -and $loja) })
            # Só sai o que o Terminimal instalou. Sem esse registro (instalação antiga), sai o que houver
            $nossos = Get-TerminimalProgramasInstalados $s.Backups
            $s.ProgramasConhecidos = $nossos.Conhecido
            $s.Programas = @($presentes | Where-Object { -not $nossos.Conhecido -or $nossos.Ids -contains $_.Id })
            $s.ProgramasSeus = @($presentes | Where-Object { $nossos.Conhecido -and $nossos.Ids -notcontains $_.Id })
        }
        # Os dados do Oh My Posh e do zoxide ficam se o programa é seu (a pasta tem o nome do comando)
        $comandosSeus = @($s.ProgramasSeus | ForEach-Object { $_.Comando })
        $s.DadosProgramas = @($C.DadosProgramas | Where-Object { (Test-Path -LiteralPath $_) -and $comandosSeus -notcontains (Split-Path -Leaf $_) })
    }

    $s.Algo = $s.Config -or $s.Tarefa -or ($s.Git.Count -gt 0) -or [bool]$s.Politica -or
    (($s.Terminais.Count + $s.Perfis.Count + $s.Dados.Count + $s.Modulos.Count + $s.Fonte.Count + $s.FonteRegistro.Count + $s.Programas.Count) -gt 0)
    return $s
}

# ---------------------------------------------------------------- etapas

# Apaga um arquivo ou uma pasta. Devolve 'removido', 'ausente' ou 'preso' (em uso agora: entra
# na lista do que sai no próximo login).
function Remove-Caminho {
    param([string]$Caminho)
    if (-not (Test-Path -LiteralPath $Caminho)) { return 'ausente' }
    try {
        Remove-TerminimalArvore $Caminho
        return 'removido'
    }
    catch {
        Write-UiLog "não deu para apagar agora ($Caminho): $($_.Exception.Message)"
        if (Test-Path -LiteralPath $Caminho) {
            $script:Presos.Add($Caminho)
            return 'preso'
        }
        return 'removido'
    }
}

# Apaga uma pasta se ela estiver vazia.
function Remove-PastaVazia {
    param([string]$Pasta)
    if ($Pasta -and (Test-Path -LiteralPath $Pasta) -and (@(Get-ChildItem -LiteralPath $Pasta -Force).Count -eq 0)) {
        Remove-Item -LiteralPath $Pasta -Force -ErrorAction SilentlyContinue
    }
}

# Junta numa pasta temporária tudo o que vai ser apagado ou mudado e faz um ZIP na pasta de
# backups (Documentos\Backups\Terminal). Sem a cópia, nada é apagado.
function New-CopiaDesinstalacao {
    param([hashtable]$C, $Situacao)
    $temp = Join-Path $env:TEMP ('terminimal-copia-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $temp -Force | Out-Null
    $origens = New-Object System.Collections.Generic.List[string]
    try {
        $i = 0
        foreach ($caminho in $Situacao.Terminais) {
            $i++
            $copia = 'terminal-{0}-settings.json' -f $i
            Copy-Item -LiteralPath $caminho -Destination (Join-Path $temp $copia)
            $origens.Add(('{0}  <-  {1}' -f $copia, $caminho))
        }
        $i = 0
        foreach ($p in $Situacao.Perfis) {
            $i++
            $copia = 'perfil-{0}-{1}' -f $i, (Split-Path -Leaf $p.Caminho)
            Copy-Item -LiteralPath $p.Caminho -Destination (Join-Path $temp $copia)
            $origens.Add(('{0}  <-  {1}' -f $copia, $p.Caminho))
        }
        if ($Situacao.Config) {
            Copy-Item -LiteralPath $C.Config -Destination (Join-Path $temp 'config-terminal') -Recurse
            $origens.Add(('config-terminal\  <-  {0}' -f $C.Config))
        }
        $i = 0
        foreach ($pasta in $Situacao.Dados) {
            $i++
            $copia = 'dados-{0}' -f $i
            Copy-Item -LiteralPath $pasta -Destination (Join-Path $temp $copia) -Recurse
            $origens.Add(('{0}\  <-  {1}' -f $copia, $pasta))
        }
        foreach ($pasta in @($Situacao.DadosProgramas | Where-Object { (Split-Path -Leaf $_) -eq 'zoxide' })) {
            Copy-Item -LiteralPath $pasta -Destination (Join-Path $temp 'zoxide') -Recurse
            $origens.Add(('zoxide\  <-  {0}' -f $pasta))
        }
        $leia = @(
            ('Terminimal · cópia feita antes da desinstalação, em {0}.' -f (Get-Date -Format 'dd/MM/yyyy HH:mm')),
            '',
            'Para pegar algo de volta, copie o arquivo para o lugar de onde ele veio:',
            ''
        ) + $origens.ToArray()
        [System.IO.File]::WriteAllText((Join-Path $temp 'LEIA-ME.txt'), (($leia -join "`r`n") + "`r`n"), (New-Object System.Text.UTF8Encoding($true)))
        New-Item -ItemType Directory -Path $C.Backups -Force | Out-Null
        $zip = Join-Path $C.Backups ('antes-de-desinstalar_{0}.zip' -f (Get-Date -Format 'yyyy-MM-dd_HHmmss'))
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [System.IO.Compression.ZipFile]::CreateFromDirectory($temp, $zip)
        return $zip
    }
    finally {
        Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# Tira a linha do Terminimal de cada perfil. O perfil que só tinha essa linha é apagado ou, se o
# instalador guardou o perfil de antes, volta a ser ele.
function Remove-Perfis {
    param($Situacao)
    if ($Situacao.Perfis.Count -eq 0) { Write-UiOk 'Nenhum perfil carregava o Terminimal'; return }
    $anteriorUsado = $false
    foreach ($p in $Situacao.Perfis) {
        $r = Remove-TerminimalPonteiro $p.Texto
        $curto = Get-TerminimalCaminhoCurto $p.Caminho
        if ($p.Edicao -eq '7' -and $Situacao.PerfilAnterior -and -not $r.Texto -and -not $anteriorUsado) {
            Copy-Item -LiteralPath $Situacao.PerfilAnterior -Destination $p.Caminho -Force
            $anteriorUsado = $true
            Write-UiOk ('Voltou o perfil que você tinha antes do Terminimal ({0})' -f $curto)
        }
        elseif (-not $r.Texto) {
            Remove-Item -LiteralPath $p.Caminho -Force
            Write-UiOk ('Perfil apagado: ele só carregava o Terminimal ({0})' -f $curto)
        }
        else {
            [System.IO.File]::WriteAllText($p.Caminho, $r.Texto + "`r`n", (New-Object System.Text.UTF8Encoding($true)))
            Write-UiOk ('O perfil deixou de carregar o Terminimal; o resto dele ficou ({0})' -f $curto)
        }
    }
    if ($Situacao.PerfilAnterior -and -not $anteriorUsado) {
        Write-UiInfo 'O perfil que você tinha antes do Terminimal está na cópia (config-terminal\perfil-anterior.ps1)'
    }
}

# Apaga a configuração, os dados do instalador e as pastas Projetos e Trabalho vazias.
function Remove-ConfigDados {
    param([hashtable]$C, $Situacao)
    $mudou = $false
    if ($Situacao.Config) {
        $r = Remove-Caminho $C.Config
        if ($r -eq 'preso') { Write-UiInfo ('{0}: parte dos arquivos está em uso e sai no próximo login' -f (Get-TerminimalCaminhoCurto $C.Config)) }
        else { Write-UiOk ('Pasta de configuração apagada ({0})' -f (Get-TerminimalCaminhoCurto $C.Config)) }
        # ~\.config fica só se tiver outras coisas
        $pai = Split-Path -Parent $C.Config
        if ((Split-Path -Leaf $pai) -eq '.config') { Remove-PastaVazia $pai }
        $mudou = $true
    }
    foreach ($pasta in $Situacao.Dados) {
        $r = Remove-Caminho $pasta
        if ($r -eq 'preso') { Write-UiInfo ('{0}: parte dos arquivos está em uso e sai no próximo login' -f (Get-TerminimalCaminhoCurto $pasta)) }
        else { Write-UiOk ('Dados do instalador apagados ({0})' -f (Get-TerminimalCaminhoCurto $pasta)) }
        $mudou = $true
    }
    foreach ($pasta in $Situacao.PastasVazias) {
        Remove-PastaVazia $pasta
        Write-UiOk ('Pasta vazia apagada ({0})' -f (Get-TerminimalCaminhoCurto $pasta))
        $mudou = $true
    }
    if (-not $mudou) { Write-UiOk 'Nada a apagar' }
}

# Tira a tarefa semanal, as opções do delta no Git e devolve a política de scripts.
function Remove-TarefaGit {
    param($Situacao)
    if ($Situacao.Sandbox) { Write-UiInfo 'Tarefa agendada, Git e política ficam de fora no modo de teste'; return }
    $mudou = $false
    if ($Situacao.Tarefa) {
        $saiu = $false
        try {
            Unregister-ScheduledTask -TaskName $NomeTarefa -Confirm:$false -ErrorAction Stop
            $saiu = $true
        }
        catch {
            Write-UiLog "Unregister-ScheduledTask: $($_.Exception.Message)"
            $saiu = ((Invoke-UiCapture 'schtasks.exe' @('/Delete', '/TN', $NomeTarefa, '/F')).Code -eq 0)
        }
        if ($saiu) { Write-UiOk 'Tarefa semanal de backup removida' }
        else { Write-UiWarn 'A tarefa "Backup do Terminal" não saiu. Abra o Agendador de Tarefas, clique nela e em Excluir.' }
        $mudou = $true
    }
    if ($Situacao.Git.Count -gt 0) {
        $falhas = 0
        foreach ($k in @($Situacao.Git.get_Keys())) {
            if ($null -eq $Situacao.Git[$k]) { $r = Invoke-UiCapture 'git' @('config', '--global', '--unset', $k) }
            else { $r = Invoke-UiCapture 'git' @('config', '--global', $k, [string]$Situacao.Git[$k]) }
            if ($r.Code -ne 0) { $falhas++ }
        }
        if ($falhas -eq 0) { Write-UiOk 'Git sem as opções do delta' }
        else { Write-UiWarn 'Parte das opções do Git não saiu. Veja o log.' }
        $mudou = $true
    }
    if ($Situacao.Politica) {
        $r = Invoke-Pwsh ('Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy {0} -Force' -f $Situacao.Politica)
        if ($r.Codigo -eq 0) { Write-UiOk 'Política de scripts do PowerShell 7 como estava antes' }
        else { Write-UiWarn ('Não consegui devolver a política de scripts. Numa aba do PowerShell 7, rode: Set-ExecutionPolicy -Scope CurrentUser {0}' -f $Situacao.Politica) }
        $mudou = $true
    }
    if (-not $mudou) { Write-UiOk 'Nada a mudar' }
}

# Apaga os módulos e, depois, as pastas de módulos que ficaram vazias.
function Remove-Modulos {
    param([hashtable]$C, $Situacao)
    if ($Situacao.Modulos.Count -eq 0) { Write-UiOk 'Os módulos já não estavam instalados'; return }
    foreach ($pasta in $Situacao.Modulos) {
        $r = Remove-Caminho $pasta
        $nome = Split-Path -Leaf $pasta
        if ($r -eq 'preso') { Write-UiInfo ('{0} está em uso e sai no próximo login' -f $nome) }
        else { Write-UiOk ('{0} removido ({1})' -f $nome, (Get-TerminimalCaminhoCurto (Split-Path -Parent $pasta))) }
    }
    foreach ($pasta in $C.Modulos) {
        Remove-PastaVazia $pasta
        $pai = Split-Path -Parent $pasta
        if (@('PowerShell', 'WindowsPowerShell') -contains (Split-Path -Leaf $pai)) { Remove-PastaVazia $pai }
    }
}

# Tira a GeistMono do registro de fontes do usuário e apaga os arquivos.
function Remove-Fonte {
    param($Situacao)
    if (($Situacao.Fonte.Count + $Situacao.FonteRegistro.Count) -eq 0) { Write-UiOk 'A GeistMono Nerd Font já não estava instalada'; return }
    $chave = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
    foreach ($nome in $Situacao.FonteRegistro) { Remove-ItemProperty -Path $chave -Name $nome -ErrorAction SilentlyContinue }
    $presos = 0
    foreach ($arquivo in $Situacao.Fonte) { if ((Remove-Caminho $arquivo) -eq 'preso') { $presos++ } }
    if ($presos -gt 0) { Write-UiOk ('GeistMono Nerd Font removida; {0} arquivos em uso saem no próximo login' -f $presos) }
    else { Write-UiOk 'GeistMono Nerd Font removida' }
    if (-not $Situacao.Sandbox -and (Test-TerminimalFonte)) {
        Write-UiWarn 'A GeistMono continua instalada para todos os usuários. Abra Configurações › Personalização › Fontes, procure GeistMono e clique em Desinstalar.'
    }
}

# Desinstala um programa pelo winget. O PowerShell 7 da Microsoft Store sai pelo próprio Windows.
function Remove-Programa {
    param([hashtable]$Pacote)
    if ($Pacote.Id -eq 'Microsoft.PowerShell' -and (Get-AppxPackage -Name 'Microsoft.PowerShell' -ErrorAction SilentlyContinue)) {
        $inicio = Get-Date
        Start-UiSpinner 'PowerShell 7 (Microsoft Store)'
        $saiu = $true
        try { Get-AppxPackage -Name 'Microsoft.PowerShell' | Remove-AppxPackage -ErrorAction Stop }
        catch {
            Write-UiLog "Remove-AppxPackage: $($_.Exception.Message)"
            $saiu = $false
        }
        finally { Stop-UiSpinner }
        if ($saiu) { Write-UiDone 'PowerShell 7 (Microsoft Store) removido' ((Get-Date) - $inicio).TotalSeconds }
        else { Write-UiWarn 'O PowerShell 7 da Microsoft Store não saiu. Abra Configurações › Aplicativos › Aplicativos instalados, procure PowerShell e clique em Desinstalar.' }
        # Instalado também pelo winget? Então segue; senão, terminou.
        if (-not (Test-Path -LiteralPath (Join-Path ([string]$env:ProgramFiles) 'PowerShell\7\pwsh.exe'))) { return }
    }
    if (-not (Test-UiCommand 'winget')) {
        Write-UiWarn ('{0}: o winget não está disponível. Desinstale em Configurações › Aplicativos › Aplicativos instalados.' -f $Pacote.Nome)
        return
    }
    $argumentos = @('uninstall', '--id', $Pacote.Id, '--exact', '--source', 'winget', '--accept-source-agreements', '--disable-interactivity', '--silent')
    $r = Invoke-ComIndicador ('{0} ({1})' -f $Pacote.Nome, $Pacote.Id) 'winget' $argumentos
    $resultado = Get-TerminimalResultadoWinget $r.Codigo
    if ($resultado -eq 'ok') { Write-UiDone ('{0} removido' -f $Pacote.Nome) $r.Segundos; return }
    if ($resultado -eq 'reiniciar') {
        Write-UiDone ('{0} removido' -f $Pacote.Nome) $r.Segundos
        Write-UiWarn ('{0} termina de sair quando você reiniciar o computador.' -f $Pacote.Nome)
        return
    }
    Write-UiError ('{0}: não foi removido (código {1})' -f $Pacote.Nome, $r.Codigo)
    Write-UltimasLinhas $r.Saida
    $dica = 'Desinstale em Configurações › Aplicativos › Aplicativos instalados.'
    if ($resultado -eq 'nao-encontrado') { $dica = 'O winget não o reconhece (foi instalado de outro jeito). Desinstale em Configurações › Aplicativos › Aplicativos instalados.' }
    elseif ($resultado -eq 'em-uso') { $dica = 'Ele está aberto ou há outra instalação em andamento. Feche e rode o desinstalador de novo.' }
    elseif ($resultado -eq 'cancelado') { $dica = 'A remoção foi cancelada (provavelmente no aviso do Windows). Rode de novo e clique em Sim.' }
    Write-UiWarn ('{0}: {1}' -f $Pacote.Nome, $dica)
}

# Desinstala os programas e apaga os dados que eles criaram (cache do Oh My Posh, base do zoxide).
function Remove-Programas {
    param($Situacao)
    if ($Situacao.Sandbox) { Write-UiInfo 'Os programas ficam de fora no modo de teste' }
    elseif ($Situacao.Programas.Count -eq 0) { Write-UiOk 'Nenhum programa para remover' }
    else {
        Write-UiInfo 'Alguns programas pedem a confirmação do Windows. Clique em Sim quando aparecer.'
        foreach ($p in $Situacao.Programas) { Remove-Programa $p }
        Reset-TerminimalPath
    }
    foreach ($pasta in $Situacao.DadosProgramas) {
        if ((Remove-Caminho $pasta) -eq 'removido') { Write-UiOk ('Dados do programa apagados ({0})' -f (Get-TerminimalCaminhoCurto $pasta)) }
    }
}

# ---------------------------------------------------------------- principal

Initialize-Ui -Name 'desinstalar' -LogDir (Join-Path $Raiz 'scripts\logs')
$exitCode = Invoke-UiMain {
    $C = Get-TerminimalCaminhos
    $so = Get-TerminimalSistema
    $sub = 'versão {0} · {1}' -f (Get-TerminimalVersao), $so.Nome
    if ($so.Versao) { $sub += " $($so.Versao)" }
    Show-UiBanner 'Terminimal · desinstalação' $sub
    Write-UiKeyValue 'Pasta' $Raiz
    Write-UiKeyValue 'Log' $script:UiLogFile
    if ($C.Sandbox) { Write-UiKeyValue 'Teste' $C.Sandbox }

    if (-not $Modo) {
        $escolha = Read-UiMenu 'O que você quer remover?' '1' @(
            '1|Tudo|configuração, programas, fonte e módulos',
            '2|Configuração|só aparência, perfil e backup; os programas ficam',
            '0|Sair|')
        if ($escolha -eq '0') { return }
        $Modo = @{ '1' = 'tudo'; '2' = 'config' }[$escolha]
    }
    $nomesModo = @{ tudo = 'Tudo'; config = 'Só a configuração' }
    Write-Host ''
    Write-UiKeyValue 'Modo' $nomesModo[$Modo]

    $s = Get-SituacaoDesinstalar $C $Modo
    if (-not $s.Algo) {
        Show-UiResult 'ok' 'Nada para remover' @('O Terminimal não está neste computador.', "Tempo: $(Get-UiElapsed).")
        return
    }

    # ── Plano ─────────────────────────────────────────────────────────
    Write-UiTitle 'O que vai acontecer'
    Write-Plano 'ok' 'Cópia de segurança' ('antes de tudo, um ZIP em {0}' -f (Get-TerminimalCaminhoCurto $C.Backups))
    if ($s.Terminais.Count -gt 0) { Write-UiPlanRow 'run' 'Windows Terminal' 'volta ao padrão do Windows (o programa fica)' }
    if ($s.ConteudoSalvo.Count -gt 0) { Write-UiPlanRow 'run' 'Abas antigas' ('texto de sessões antigas sai do disco (arquivos: {0})' -f $s.ConteudoSalvo.Count) }
    foreach ($p in $s.Perfis) {
        if ($p.Edicao -eq '7' -and $s.PerfilAnterior) { Write-UiPlanRow 'run' 'Perfil' 'volta o do PowerShell 7 que você tinha antes' }
        elseif ($p.Edicao -eq '7') { Write-UiPlanRow 'run' 'Perfil' 'o PowerShell 7 deixa de carregar o Terminimal' }
        else { Write-UiPlanRow 'run' 'Perfil' 'o Windows PowerShell deixa de carregar o Terminimal' }
    }
    if ($s.Config) { Write-Plano 'run' 'Configuração' ('a pasta {0} é apagada' -f (Get-TerminimalCaminhoCurto $C.Config)) }
    if ($s.Dados.Count -gt 0) { Write-UiPlanRow 'run' 'Dados' 'os backups do instalador são apagados' }
    if ($s.PastasVazias.Count -gt 0) { Write-UiPlanRow 'run' 'Pastas vazias' ('{0} (sem nada dentro) saem' -f (Join-Nomes @($s.PastasVazias | ForEach-Object { Split-Path -Leaf $_ }))) }
    if ($s.Tarefa) { Write-UiPlanRow 'run' 'Backup automático' 'a tarefa semanal sai; os ZIPs já feitos ficam' }
    if ($s.Git.Count -gt 0) { Write-UiPlanRow 'run' 'Git' 'as opções do delta saem' }
    if ($s.Politica) { Write-UiPlanRow 'run' 'Scripts locais' 'a política volta como estava antes do Terminimal' }
    $perguntarGit = $false
    if ($Modo -eq 'tudo') {
        if ($s.Modulos.Count -gt 0) { Write-UiPlanRow 'run' 'Módulos' 'Terminal-Icons, PSFzf e CompletionPredictor' }
        if (($s.Fonte.Count + $s.FonteRegistro.Count) -gt 0) { Write-UiPlanRow 'run' 'Fonte' 'GeistMono Nerd Font' }
        if ($s.Sandbox) { Write-UiPlanRow 'skip' 'Programas' 'ficam de fora no modo de teste' }
        elseif ($s.Programas.Count -gt 0) {
            $nomes = @($s.Programas | ForEach-Object { $_.Nome })
            Write-Plano 'run' 'Programas' (Join-Nomes $nomes)
            if (-not $s.ProgramasConhecidos) { Write-Plano 'warn' 'Confira a lista' 'sem registro do que você já tinha antes do Terminimal, saem todos esses' }
            $doGit = @($s.Programas | Where-Object { $IdsGit -contains $_.Id } | ForEach-Object { $_.Nome })
            $perguntarGit = $doGit.Count -gt 0
            if ($perguntarGit) { Write-UiPlanRow 'ask' (Join-Nomes $doGit) 'removo também? pergunto agora' }
            $temPwsh = @($s.Programas | Where-Object { $_.Id -eq 'Microsoft.PowerShell' }).Count -gt 0
            if ($temPwsh -and (@(Get-Ancestrais) -contains 'pwsh.exe')) {
                Write-UiPlanRow 'warn' 'Esta janela' 'abriu pelo PowerShell 7 e pode fechar no fim'
            }
        }
        if ($s.ProgramasSeus.Count -gt 0) { Write-Plano 'skip' 'Ficam' ('{0}, que você já tinha antes' -f (Join-Nomes @($s.ProgramasSeus | ForEach-Object { $_.Nome }))) }
        if ($s.DadosProgramas.Count -gt 0) { Write-UiPlanRow 'run' 'Cache e histórico' 'do Oh My Posh e das pastas lembradas pelo zoxide' }
    }
    else { Write-UiPlanRow 'skip' 'Programas' 'programas, fonte e módulos ficam' }
    Write-Host ''

    # ── Perguntas ─────────────────────────────────────────────────────
    if ($perguntarGit) {
        Write-UiInfo 'Outros programas podem usar o Git. Na dúvida, aperte Enter e ele fica.'
        $script:Escolhas.Git = Read-UiConfirm ('Remover também: {0}?' -f (Join-Nomes $doGit)) 'n'
        if (-not $script:Escolhas.Git) { $s.Programas = @($s.Programas | Where-Object { $IdsGit -notcontains $_.Id }) }
    }
    if ($script:UiInteractive -and -not (Read-UiConfirm 'Começar?' 's')) { Write-UiInfo 'Nada foi mudado.'; return }

    # ── Etapas ────────────────────────────────────────────────────────
    if ($Modo -eq 'tudo') { Set-UiSteps 8 } else { Set-UiSteps 5 }

    Write-UiStep 'Cópia de segurança'
    $zip = New-CopiaDesinstalacao $C $s
    Write-UiOk ('Cópia em {0}' -f (Get-TerminimalCaminhoCurto $zip))

    Write-UiStep 'Windows Terminal'
    if ($s.Terminais.Count -eq 0) { Write-UiOk 'Já estava sem o Terminimal' }
    foreach ($caminho in $s.Terminais) {
        Remove-Item -LiteralPath $caminho -Force
        Write-UiOk ('Aparência e atalhos de volta ao padrão ({0})' -f (Get-TerminimalCaminhoCurto $caminho))
    }
    Clear-ConteudoSalvo $s.Terminais

    Write-UiStep 'Perfil do PowerShell'
    Remove-Perfis $s

    Write-UiStep 'Configuração e dados'
    Remove-ConfigDados $C $s

    Write-UiStep 'Backup automático e Git'
    Remove-TarefaGit $s

    if ($Modo -eq 'tudo') {
        Write-UiStep 'Módulos do PowerShell'
        Remove-Modulos $C $s

        Write-UiStep 'Fonte'
        Remove-Fonte $s

        Write-UiStep 'Programas'
        Remove-Programas $s
    }

    # ── Resumo ────────────────────────────────────────────────────────
    $final = Get-SituacaoDesinstalar $C $Modo $s.Backups
    Write-UiTitle 'Resumo'
    if ($final.Terminais.Count -eq 0) { Write-UiRow 'Windows Terminal' 'aparência e atalhos' 'padrão' 'Ok' } else { Write-UiRow 'Windows Terminal' 'aparência e atalhos' 'pendente' 'Warn' }
    if ($final.Perfis.Count -eq 0) { Write-UiRow 'Perfil' 'PowerShell' 'sem o Terminimal' 'Ok' } else { Write-UiRow 'Perfil' 'PowerShell' 'pendente' 'Warn' }
    if (-not $final.Config) { Write-UiRow 'Configuração' (Get-TerminimalCaminhoCurto $C.Config) 'apagada' 'Ok' }
    elseif ($script:Presos.Count -gt 0) { Write-UiRow 'Configuração' (Get-TerminimalCaminhoCurto $C.Config) 'no próximo login' 'Warn' }
    else { Write-UiRow 'Configuração' (Get-TerminimalCaminhoCurto $C.Config) 'pendente' 'Warn' }
    if (-not $s.Sandbox) {
        if (-not $final.Tarefa) { Write-UiRow 'Backup semanal' 'tarefa agendada' 'removida' 'Ok' } else { Write-UiRow 'Backup semanal' 'tarefa agendada' 'pendente' 'Warn' }
        if ($final.Git.Count -eq 0) { Write-UiRow 'Git' 'opções do delta' 'removidas' 'Ok' } else { Write-UiRow 'Git' 'opções do delta' 'pendentes' 'Warn' }
    }
    if ($Modo -eq 'tudo') {
        if ($final.Modulos.Count -eq 0) { Write-UiRow 'Módulos' '3 módulos' 'removidos' 'Ok' } else { Write-UiRow 'Módulos' '3 módulos' 'no próximo login' 'Warn' }
        if (($final.Fonte.Count + $final.FonteRegistro.Count) -eq 0) { Write-UiRow 'Fonte' 'GeistMono Nerd Font' 'removida' 'Ok' } else { Write-UiRow 'Fonte' 'GeistMono Nerd Font' 'no próximo login' 'Warn' }
        if (-not $s.Sandbox) {
            $total = $s.Programas.Count
            $ficaram = $final.Programas.Count
            if ($total -eq 0) { Write-UiRow 'Programas' 'nenhum para remover' 'ok' 'Ok' }
            elseif ($ficaram -eq 0) { Write-UiRow 'Programas' ('{0} de {0}' -f $total) 'removidos' 'Ok' }
            else { Write-UiRow 'Programas' ('{0} de {1}' -f ($total - $ficaram), $total) 'com pendências' 'Warn' }
            foreach ($p in $final.Programas) { Write-UiRow $p.Nome '-' 'ficou' 'Warn' }
        }
    }

    if ($script:Presos.Count -gt 0) { Register-TerminimalLimpeza $C $script:Presos.ToArray() }
    Show-UiWarnings
    $linhas = @()
    if ($script:Presos.Count -gt 0 -or ($Modo -eq 'tudo' -and -not $s.Sandbox)) { $linhas += 'Reinicie o computador para terminar.' }
    else { $linhas += 'Feche todas as janelas do Terminal e abra de novo.' }
    $linhas += ('Cópia do que foi apagado: {0}' -f (Split-Path -Leaf $zip))
    $linhas += ('na pasta {0}' -f (Get-TerminimalCaminhoCurto $C.Backups))
    $linhas += 'Para instalar de novo: instalar.bat'
    $linhas += "Tempo: $(Get-UiElapsed)."
    if ($script:UiWarnings.Count -gt 0) { Show-UiResult 'warn' 'Removido, com avisos' $linhas }
    else { Show-UiResult 'ok' 'Terminimal removido' $linhas }
    if ($script:UiLogFile) { Write-UiKeyValue 'Log' $script:UiLogFile }
}
exit $exitCode
