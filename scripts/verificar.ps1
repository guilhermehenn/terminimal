#Requires -Version 5.1
# Terminimal · verificação. Segundo check no PC: confere a instalação real sem mudar nada e roda
# o instalador e o desinstalador numa pasta temporária, no Windows PowerShell 5.1 e no 7.
#
# Uso:  verificar.bat [-Rapido] [-Detalhes] [-SemCor] [-Ajuda]
#
# Opções:
#   -Rapido     só confere a instalação real (pula os fluxos na pasta temporária)
#   -Detalhes   mostra mais detalhes na tela (tudo vai para o log de qualquer jeito)
#   -SemCor     sem cores
#   -Ajuda      mostra esta ajuda
#
# Relatório: relatorios\verificacao_<data>.md (e .json, para o suporte)
# Códigos de saída: 0 tudo certo (avisos não contam) · 1 alguma verificação falhou · 2 opção desconhecida
param(
    [switch]$Rapido,
    [switch]$Detalhes,
    [switch]$SemCor,
    [switch]$Ajuda
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false) } catch { }

if ($Ajuda) {
    foreach ($linha in (Get-Content -LiteralPath $PSCommandPath -Encoding UTF8 | Select-Object -Skip 1)) {
        if (-not $linha.StartsWith('#')) { break }
        Write-Host ($linha -replace '^# ?', '')
    }
    exit 0
}
if (@($args).Count -gt 0) {
    Write-Host ('Opção desconhecida: {0}' -f ($args -join ' '))
    Write-Host 'Para ver as opções: verificar.bat -Ajuda'
    exit 2
}

if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') {
    Write-Host '  [x] O PowerShell está em modo restrito nesta máquina (AppLocker ou WDAC). Peça ao suporte de TI para liberar o script.'
    exit 1
}

# A biblioteca vem antes de tudo: aberto a partir do PowerShell 7, o Windows PowerShell herda a
# pasta de módulos do 7, e a correção precisa vir antes do primeiro comando que dependa dela.
. ($PSScriptRoot + '\lib\terminimal.ps1')
Repair-TerminimalPastaModulos

$Raiz = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$Instalador = Join-Path $Raiz 'scripts\instalar.ps1'
$Desinstalador = Join-Path $Raiz 'scripts\desinstalar.ps1'
$script:UiVerbose = [bool]$Detalhes
$script:UiNoColor = [bool]$SemCor
. (Join-Path $PSScriptRoot 'lib\ui.ps1')
$ModulosWindowsPowerShell = $env:PSModulePath

# ---------------------------------------------------------------- registro das verificações

$script:Checks = New-Object System.Collections.ArrayList
$script:GrupoAtual = ''
$script:Curtos = @{}

# Registra e mostra uma verificação (ok, aviso, falha ou info).
function Add-Check {
    param([string]$Nome, [string]$Estado, [string]$Detalhe = '')
    [void]$script:Checks.Add([ordered]@{ grupo = $script:GrupoAtual; nome = $Nome; estado = $Estado; detalhe = $Detalhe })
    $texto = $Nome
    if ($Detalhe) { $texto = '{0}: {1}' -f $Nome, $Detalhe }
    switch ($Estado) {
        'ok' { Write-UiOk $texto }
        'aviso' { Write-UiWarn $texto }
        'info' { Write-UiInfo $texto }
        default { Write-UiError $texto }
    }
}

# Abre uma etapa da verificação.
function Start-Grupo {
    param([string]$Nome, [string]$Curto)
    $script:GrupoAtual = $Nome
    $script:Curtos[$Nome] = $Curto
    Write-UiStep $Nome
}

# Roda um programa e devolve código, texto e tempo. O PowerShell 7 ganha a pasta de módulos dele.
function Invoke-Filho {
    param([string]$Programa, [string[]]$Argumentos = @(), [string]$Modulos = '__manter__')
    $antes = $env:PSModulePath
    if ($Modulos -ne '__manter__') { $env:PSModulePath = $Modulos }
    $inicio = Get-Date
    try { $r = Invoke-UiCapture $Programa $Argumentos }
    finally { $env:PSModulePath = $antes }
    return @{ Codigo = [int]$r.Code; Texto = [string]$r.Text; Ms = [int]((Get-Date) - $inicio).TotalMilliseconds }
}

# Roda um comando no PowerShell 7 com a pasta de módulos dele.
function Invoke-Pwsh7 {
    param([string]$Comando)
    if (-not $script:Pwsh) { return @{ Codigo = -1; Texto = 'PowerShell 7 não encontrado'; Ms = 0 } }
    return Invoke-Filho $script:Pwsh @('-NoLogo', '-NoProfile', '-NonInteractive', '-Command', "`$ProgressPreference = 'SilentlyContinue'; $Comando") ''
}

# "1 aviso", "2 avisos"
function Get-Contagem {
    param([int]$Quantos, [string]$Um, [string]$Varios)
    if ($Quantos -eq 1) { return "1 $Um" }
    return "$Quantos $Varios"
}

# Quebra a saída de um comando em linhas não vazias.
function Get-Linhas {
    param([string]$Texto)
    return , @($Texto -split "`r?`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ })
}

# Um settings.json como o Windows Terminal aceita: comentários, vírgulas sobrando, um perfil e
# atalhos do usuário. Os fluxos rodam sobre ele (o mesmo de tests\dados\settings-comentarios.json,
# aqui dentro para a verificação funcionar também na release, que não tem a pasta tests).
$SettingsExemplo = @'
// settings.json de exemplo: comentários, vírgulas sobrando e um perfil do usuário
{
    "$schema": "https://aka.ms/terminal-profiles-schema",
    "defaultProfile": "{574e775e-4f2a-5b96-ac1e-a2962a402336}",
    /* opções gerais */
    "copyOnSelect": false,
    "profiles": {
        "defaults": { "font": { "size": 12 }, "historySize": 5000 },
        "list": [
            {
                "guid": "{574e775e-4f2a-5b96-ac1e-a2962a402336}",
                "name": "PowerShell",
                "source": "Windows.Terminal.PowershellCore",
                "icon": "https://exemplo.com.br/icone.png", // não é comentário: está dentro do texto
                "hidden": false,
            },
            {
                "guid": "{2c4de342-38b7-51cf-b940-2309a097f518}",
                "name": "Ubuntu",
                "source": "Windows.Terminal.Wsl",
                "hidden": false
            },
        ]
    },
    "schemes": [
        { "name": "Meu Esquema", "background": "#000000", "foreground": "#FFFFFF" }
    ],
    "actions": [
        { "command": { "action": "copy", "singleLine": false }, "id": "User.copy.644BA8F2" },
        { "command": "find", "id": "User.find" },
        { "command": "toggleFocusMode", "keys": [ "ctrl+shift+s", "f11" ] }
    ],
    "keybindings": [
        { "id": "User.copy.644BA8F2", "keys": "ctrl+c" },
        { "id": "User.find", "keys": "ctrl+shift+z" },
    ]
}
'@

# ---------------------------------------------------------------- grupos

# Windows, PowerShell 5.1 e 7, política de scripts, winget, internet.
function Test-Ambiente {
    Start-Grupo 'Ambiente' 'Ambiente'
    $so = Get-TerminimalSistema
    if ($so.Windows11) { Add-Check 'Windows' 'ok' ('{0} {1}, build {2}' -f $so.Nome, $so.Versao, $so.Build) }
    else { Add-Check 'Windows' 'aviso' ('{0}, build {1}: o Terminimal foi feito para o Windows 11' -f $so.Nome, $so.Build) }
    Add-Check 'Windows PowerShell' 'ok' $PSVersionTable.PSVersion.ToString()

    $script:Pwsh = Find-TerminimalPwsh
    if ($script:Pwsh) {
        $r = Invoke-Pwsh7 ('$PSVersionTable.PSVersion.ToString(); ' + (Get-TerminimalConsultaPolitica) + '; $PROFILE')
        $linhas = Get-Linhas $r.Texto
        if ($r.Codigo -eq 0 -and $linhas.Count -ge 3) {
            $script:Pwsh7 = @{ Versao = $linhas[0]; Politica = $linhas[1]; Perfil = $linhas[2] }
            Add-Check 'PowerShell 7' 'ok' ('{0} ({1})' -f $linhas[0], (Get-TerminimalCaminhoCurto $script:Pwsh))
            if (@('Restricted', 'AllSigned') -contains $linhas[1]) { Add-Check 'Política de scripts' 'falha' "$($linhas[1]): o perfil não carrega. Rode instalar.bat e aceite liberar os scripts locais." }
            else { Add-Check 'Política de scripts' 'ok' $linhas[1] }
        }
        else { Add-Check 'PowerShell 7' 'falha' ('não respondeu (código {0})' -f $r.Codigo) }
    }
    else { Add-Check 'PowerShell 7' 'falha' 'não encontrado. Rode instalar.bat e escolha Completa.' }

    if (Test-UiCommand 'winget') {
        $w = Invoke-Filho 'winget' @('--version')
        Add-Check 'winget' 'ok' ([string]((Get-Linhas $w.Texto) | Select-Object -First 1))
    }
    else { Add-Check 'winget' 'aviso' 'não encontrado: o instalador não consegue baixar programas' }
    if ($so.Admin) { Add-Check 'Administrador' 'info' "rodando como administrador (conta $env:USERNAME)" }
    if (Test-TerminimalInternet) { Add-Check 'Internet' 'ok' 'github.com responde' }
    else { Add-Check 'Internet' 'aviso' 'sem acesso ao github.com: só importa para instalar' }
}

# Confere o settings.json: tema, esquema, fonte, perfis, menu e atalhos.
function Test-WindowsTerminal {
    Start-Grupo 'Windows Terminal' 'Windows Terminal'
    $C = Get-TerminimalCaminhos
    $modelo = ConvertFrom-TerminimalJson ([System.IO.File]::ReadAllText((Join-Path $Raiz 'config\terminal.json')))
    $arquivos = @($C.Terminal | Where-Object { Test-Path -LiteralPath $_ })
    if ($arquivos.Count -eq 0) { Add-Check 'settings.json' 'falha' 'não encontrado. Abra o Windows Terminal uma vez e rode instalar.bat.'; return }
    foreach ($caminho in $arquivos) {
        $curto = Get-TerminimalCaminhoCurto $caminho
        try { $s = ConvertFrom-TerminimalJson ([System.IO.File]::ReadAllText($caminho)) }
        catch { Add-Check 'settings.json' 'falha' "$curto não é um JSON válido: $($_.Exception.Message)"; continue }
        if ($null -eq $s) { Add-Check 'settings.json' 'falha' "$curto está vazio"; continue }
        Add-Check 'settings.json' 'ok' $curto

        $tema = Get-TerminimalPropriedade $s 'theme'
        if ($tema -eq 'Grafite') { Add-Check 'Tema da janela' 'ok' 'Grafite' } else { Add-Check 'Tema da janela' 'falha' "é '$tema', esperado Grafite" }
        $esquemas = Get-TerminimalPropriedade $s 'schemes' @()
        $grafite = @($esquemas | Where-Object { (Get-TerminimalPropriedade $_ 'name') -eq 'Grafite' })
        if ($grafite.Count -eq 1) { Add-Check 'Esquema de cores' 'ok' 'Grafite (uma vez)' } else { Add-Check 'Esquema de cores' 'falha' ('Grafite aparece {0} vezes' -f $grafite.Count) }

        $perfis = Get-TerminimalPropriedade $s 'profiles'
        $padroes = Get-TerminimalPropriedade $perfis 'defaults'
        $fonte = [string](Get-TerminimalPropriedade (Get-TerminimalPropriedade $padroes 'font') 'face')
        if ($fonte -like 'GeistMono Nerd Font*') { Add-Check 'Fonte do Terminal' 'ok' $fonte } else { Add-Check 'Fonte do Terminal' 'falha' "é '$fonte'" }

        $barra = [string](Get-TerminimalPropriedade $padroes 'scrollbarState' 'visible')
        if ($barra -eq 'always') { Add-Check 'Barra de rolagem' 'ok' 'sempre visível' } else { Add-Check 'Barra de rolagem' 'aviso' "está '$barra'. Rode instalar.bat -Modo config." }
        $abertura = [string](Get-TerminimalPropriedade $s 'firstWindowPreference' 'defaultProfile')
        if ($abertura -eq 'defaultProfile') { Add-Check 'Fechar e abrir' 'ok' 'começa numa aba nova, como no padrão do Windows' } else { Add-Check 'Fechar e abrir' 'aviso' "restaura a sessão anterior ('$abertura'). Rode instalar.bat -Modo config." }
        $salvos = Get-TerminimalConteudoSalvo @($caminho)
        if ($salvos.Count -eq 0) { Add-Check 'Conteúdo de abas em disco' 'ok' 'nada guardado' }
        else { Add-Check 'Conteúdo de abas em disco' 'aviso' ('{0} de sessões antigas. Feche o Terminal e rode instalar.bat -Modo config; se forem de abas de administrador, rode numa aba PowerShell · admin.' -f (Get-Contagem $salvos.Count 'arquivo' 'arquivos')) }

        $lista = Get-TerminimalPropriedade $perfis 'list' @()
        $guids = @($lista | ForEach-Object { ([string](Get-TerminimalPropriedade $_ 'guid')).ToLowerInvariant() })
        $padrao = ([string](Get-TerminimalPropriedade $s 'defaultProfile')).ToLowerInvariant()
        if ($guids -contains $padrao) { Add-Check 'Perfil padrão' 'ok' $padrao } else { Add-Check 'Perfil padrão' 'falha' "$padrao não está na lista de perfis" }

        $menu = Get-TerminimalPropriedade $s 'newTabMenu' @()
        $soltos = @($menu | Where-Object { (Get-TerminimalPropriedade $_ 'type') -eq 'profile' } | ForEach-Object { ([string](Get-TerminimalPropriedade $_ 'profile')).ToLowerInvariant() } | Where-Object { $guids -notcontains $_ })
        if ($soltos.Count -eq 0) { Add-Check 'Menu de nova aba' 'ok' 'todos os perfis existem' } else { Add-Check 'Menu de nova aba' 'falha' ('perfis que não existem: {0}' -f ($soltos -join ', ')) }

        $acoes = Get-TerminimalPropriedade $s 'actions' @()
        $ids = @($acoes | ForEach-Object { [string](Get-TerminimalPropriedade $_ 'id') } | Where-Object { $_ })
        $atalhos = Get-TerminimalPropriedade $s 'keybindings' @()
        $semAcao = @($atalhos | ForEach-Object { [string](Get-TerminimalPropriedade $_ 'id') } | Where-Object { $_ -and $_ -like 'User.*' -and $ids -notcontains $_ })
        $teclas = @($atalhos | ForEach-Object { Get-TerminimalTeclas (Get-TerminimalPropriedade $_ 'keys') } | ForEach-Object { $_ })
        $repetidas = @($teclas | Group-Object | Where-Object { $_.Count -gt 1 } | ForEach-Object { $_.Name })
        if ($semAcao.Count -eq 0 -and $repetidas.Count -eq 0) { Add-Check 'Atalhos' 'ok' ('{0} atalhos, sem conflito' -f @($atalhos).Count) }
        else { Add-Check 'Atalhos' 'falha' ('sem ação: {0}; teclas repetidas: {1}' -f ($semAcao -join ', '), ($repetidas -join ', ')) }

        $antigos = @(Get-TerminimalPropriedade $modelo 'acoesAntigas' @())
        $sobras = @($ids | Where-Object { $antigos -contains $_ })
        if ($sobras.Count -eq 0) { Add-Check 'Versões anteriores' 'ok' 'nenhum atalho antigo sobrando' } else { Add-Check 'Versões anteriores' 'aviso' ('sobraram {0}. Rode instalar.bat para limpar.' -f ($sobras -join ', ')) }

        if (Test-TerminimalIgual (Merge-TerminimalSettings $s $modelo) $s) { Add-Check 'Em dia com esta versão' 'ok' 'nada a aplicar' }
        else { Add-Check 'Em dia com esta versão' 'aviso' 'há diferenças. Rode instalar.bat -Modo config para aplicar.' }
    }
}

# Confere o $PROFILE, os arquivos, o tempo de carga, os comandos e o prompt.
function Test-Perfil {
    Start-Grupo 'Perfil do PowerShell 7' 'Perfil'
    $C = Get-TerminimalCaminhos
    if (-not $script:Pwsh7) { Add-Check 'Perfil' 'falha' 'sem PowerShell 7 não dá para conferir'; return }

    $perfil = $script:Pwsh7.Perfil
    $conteudo = ''
    if (Test-Path -LiteralPath $perfil) { $conteudo = [System.IO.File]::ReadAllText($perfil) }
    if (Test-TerminimalPonteiro $conteudo) { Add-Check '$PROFILE' 'ok' ('carrega o Terminimal ({0})' -f (Get-TerminimalCaminhoCurto $perfil)) }
    else { Add-Check '$PROFILE' 'falha' 'não carrega o perfil.ps1. Rode instalar.bat -Modo config.' }

    $diferentes = @()
    $arquivosConfig = Get-TerminimalArquivosConfig
    foreach ($nome in $arquivosConfig) {
        $destino = Join-Path $C.Config $nome
        if (-not (Test-Path -LiteralPath $destino)) { $diferentes += "$nome (falta)"; continue }
        if ((Get-FileHash -LiteralPath $destino).Hash -ne (Get-FileHash -LiteralPath (Join-Path $Raiz "config\$nome")).Hash) { $diferentes += $nome }
    }
    if ($diferentes.Count -eq 0) { Add-Check 'Arquivos de configuração' 'ok' 'iguais aos desta versão' }
    else { Add-Check 'Arquivos de configuração' 'aviso' ('diferentes desta versão: {0}' -f ($diferentes -join ', ')) }

    $comandos = 'mkcd', 'which', 'config', 'testa', 'portas', 'ip', 'dns', 'jsonclip', 'b64', 'deb64', 'epoch', 'uuid', 'segue', 'hist', 'backup-terminal'
    $lista = ($comandos | ForEach-Object { "'$_'" }) -join ','
    $antes = $env:TERMINIMAL_SEM_CARTAO
    $env:TERMINIMAL_SEM_CARTAO = '1'
    $tempos = @()
    $faltam = @()
    $erros = ''
    $bloqueados = @()
    try {
        for ($i = 1; $i -le 3; $i++) {
            $r = Invoke-Pwsh7 ((Get-TerminimalComandoPerfil $C.Config) + "; @($lista) | Where-Object { -not (Get-Command `$_ -ErrorAction SilentlyContinue) } | ForEach-Object { 'FALTA:' + `$_ }")
            $tempos += $r.Ms
            $linhas = Get-Linhas $r.Texto
            $partes = ConvertFrom-TerminimalPartes $linhas
            $bloqueados = @($partes.Antivirus)
            if ($partes.Erros.Count -gt 0) { $erros = $partes.Erros -join ' | ' }
            elseif ($bloqueados.Count -eq 0 -and ($r.Codigo -ne 0 -or -not $partes.Carregou)) { $erros = ($linhas | Select-Object -Last 3) -join ' | ' }
            $faltam = @($linhas | Where-Object { $_ -like 'FALTA:*' } | ForEach-Object { $_.Substring(6) })
        }
    }
    finally { $env:TERMINIMAL_SEM_CARTAO = $antes }
    $mediana = @($tempos | Sort-Object)[1]
    if ($erros) { Add-Check 'Carregamento' 'falha' "o perfil deu erro: $erros" }
    elseif ($mediana -gt 1500) { Add-Check 'Carregamento' 'aviso' ("{0} ms (mediana de 3): está lento" -f $mediana) }
    else { Add-Check 'Carregamento' 'ok' ("{0} ms (mediana de 3, com o PowerShell abrindo)" -f $mediana) }
    if ($bloqueados.Count -eq 0) { Add-Check 'Antivírus' 'ok' 'nenhuma parte do perfil bloqueada' }
    else { Add-Check 'Antivírus' 'falha' ('bloqueou {0}. {1}' -f ($bloqueados -join ', '), (Get-TerminimalDicaAntivirus)) }
    if ($faltam.Count -eq 0) { Add-Check 'Comandos do perfil' 'ok' ('{0} comandos, de mkcd a backup-terminal' -f $comandos.Count) }
    else { Add-Check 'Comandos do perfil' 'falha' ('faltam: {0}' -f ($faltam -join ', ')) }

    $tema = Join-Path $C.Config 'grafite.omp.json'
    if ((Test-UiCommand 'oh-my-posh') -and (Test-Path -LiteralPath $tema)) {
        $p = Invoke-Filho 'oh-my-posh' @('print', 'primary', '--config', $tema, '--shell', 'pwsh')
        if ($p.Codigo -eq 0 -and $p.Texto.Trim()) { Add-Check 'Prompt (Oh My Posh)' 'ok' 'o tema Grafite desenha o prompt' }
        else { Add-Check 'Prompt (Oh My Posh)' 'falha' ('o tema não desenhou o prompt (código {0})' -f $p.Codigo) }
    }
    else { Add-Check 'Prompt (Oh My Posh)' 'falha' 'Oh My Posh ou grafite.omp.json não encontrado' }
}

# Confere a fonte, os módulos e cada programa com --version.
function Test-FonteModulosFerramentas {
    Start-Grupo 'Fonte, módulos e ferramentas' 'Ferramentas'
    if (Test-TerminimalFonte) { Add-Check 'Fonte' 'ok' 'GeistMono Nerd Font instalada' } else { Add-Check 'Fonte' 'falha' 'GeistMono Nerd Font não encontrada. Rode instalar.bat e escolha Completa.' }

    $modulos = Get-TerminimalModulos
    $r = Invoke-Pwsh7 ("Get-Module -ListAvailable PSReadLine," + ($modulos -join ',') + " | Sort-Object Version -Descending | ForEach-Object { `$_.Name + '=' + `$_.Version }")
    $achados = @{}
    foreach ($l in (Get-Linhas $r.Texto)) { $partes = $l -split '=', 2; if ($partes.Count -eq 2 -and -not $achados.ContainsKey($partes[0])) { $achados[$partes[0]] = $partes[1] } }
    foreach ($m in @('PSReadLine') + $modulos) {
        if ($achados.ContainsKey($m)) { Add-Check "Módulo $m" 'ok' $achados[$m] }
        else { Add-Check "Módulo $m" 'falha' 'falta no PowerShell 7. Rode instalar.bat e escolha Completa.' }
    }

    $pacotes = Get-TerminimalPacotes -ComExtras
    foreach ($p in $pacotes) {
        $estado = 'falha'
        if ($p.Grupo -eq 'extra') { $estado = 'aviso' }
        if (-not (Test-TerminimalPacote $p)) { Add-Check $p.Nome $estado ('falta ({0})' -f $p.Id); continue }
        if ($p.Comando -eq 'wt') { Add-Check $p.Nome 'ok' 'instalado'; continue }
        $v = Invoke-Filho $p.Comando @('--version')
        $versao = Get-UiVersion $v.Texto
        if ($v.Codigo -eq 0) {
            $texto = 'responde'
            if ($versao) { $texto = $versao.ToString() }
            Add-Check $p.Nome 'ok' $texto
        }
        else { Add-Check $p.Nome $estado ('instalado, mas não respondeu a --version (código {0})' -f $v.Codigo) }
    }
}

# Confere o Git, a tarefa de backup e faz um backup de teste numa cópia.
function Test-GitBackup {
    Start-Grupo 'Git e backup' 'Git e backup'
    if (Test-UiCommand 'git') {
        $pager = (Invoke-Filho 'git' @('config', '--global', '--get', 'core.pager')).Texto.Trim()
        if ($pager -eq 'delta') { Add-Check 'Git com delta' 'ok' 'core.pager = delta' } else { Add-Check 'Git com delta' 'aviso' 'os diffs não usam o delta' }
        if (Test-TerminimalIdentidadeGit) { Add-Check 'Identidade do Git' 'ok' 'nome e e-mail definidos' } else { Add-Check 'Identidade do Git' 'aviso' 'falta user.name ou user.email' }
    }

    $tarefa = Get-ScheduledTask -TaskName 'Backup do Terminal' -ErrorAction SilentlyContinue
    if ($tarefa) {
        $info = Get-ScheduledTaskInfo -TaskName 'Backup do Terminal' -ErrorAction SilentlyContinue
        $resultado = -1
        if ($info) { $resultado = [int64]$info.LastTaskResult }
        if ($resultado -eq 0) {
            # data no formato brasileiro, qualquer que seja o formato regional do Windows
            $proxima = 'sem data marcada'
            if ($info.NextRunTime) { $proxima = $info.NextRunTime.ToString("dd/MM/yyyy 'às' HH:mm", [Globalization.CultureInfo]::InvariantCulture) }
            Add-Check 'Backup automático' 'ok' ('última execução sem erro; próxima: {0}' -f $proxima)
        }
        elseif ($resultado -eq 267011) { Add-Check 'Backup automático' 'ok' 'agendado; ainda não rodou' }
        else { Add-Check 'Backup automático' 'aviso' ('a última execução terminou com {0}' -f $resultado) }
    }
    else { Add-Check 'Backup automático' 'aviso' 'desligado (a tarefa não existe)' }

    # Backup de teste numa cópia da pasta de configuração: nada do seu PC muda
    $C = Get-TerminimalCaminhos
    $temp = Join-Path $env:TEMP ('terminimal-backup-' + [guid]::NewGuid().ToString('N'))
    try {
        New-Item -ItemType Directory -Path (Join-Path $temp 'config') -Force | Out-Null
        if (Test-Path -LiteralPath $C.Config) { Copy-Item -Path (Join-Path $C.Config '*') -Destination (Join-Path $temp 'config') -Recurse -Force }
        Copy-Item -LiteralPath (Join-Path $Raiz 'config\backup.ps1') -Destination (Join-Path $temp 'config\backup.ps1') -Force
        $ps51 = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $r = Invoke-Filho $ps51 @('-NoLogo', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $temp 'config\backup.ps1'), '-Destino', (Join-Path $temp 'zips')) $ModulosWindowsPowerShell
        $zip = @(Get-ChildItem -LiteralPath (Join-Path $temp 'zips') -Filter '*.zip' -ErrorAction SilentlyContinue)
        if ($r.Codigo -eq 0 -and $zip.Count -eq 1) {
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            $arquivo = [System.IO.Compression.ZipFile]::OpenRead($zip[0].FullName)
            try { $nomes = @($arquivo.Entries | ForEach-Object { $_.Name }) } finally { $arquivo.Dispose() }
            if ($nomes -contains 'perfil.ps1') { Add-Check 'Backup de teste' 'ok' ('ZIP com {0} arquivos, incluindo o perfil' -f $nomes.Count) }
            else { Add-Check 'Backup de teste' 'falha' 'o ZIP saiu sem o perfil.ps1' }
        }
        else { Add-Check 'Backup de teste' 'falha' ('backup.ps1 terminou com {0}' -f $r.Codigo) }
    }
    finally { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue }
}

# Roda o instalador em todos os modos numa pasta temporária, no 5.1 e no 7.
function Test-Fluxos {
    Start-Grupo 'Fluxos do instalador (pasta temporária)' 'Fluxos'
    $ps51 = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $edicoes = @(@{ Nome = '5.1'; Exe = $ps51; Modulos = $ModulosWindowsPowerShell })
    if ($script:Pwsh) { $edicoes += @{ Nome = '7'; Exe = $script:Pwsh; Modulos = '' } }
    $raizTemp = Join-Path $env:TEMP ('terminimal-verificacao-' + [guid]::NewGuid().ToString('N'))
    $sandboxAntes = $env:TERMINIMAL_SANDBOX
    try {
        foreach ($e in $edicoes) {
            # Pasta com espaço, acento, apóstrofo e &: os caminhos difíceis do Windows
            $caixa = Join-Path $raizTemp ("caixa D'Ávila & cia {0}" -f $e.Nome)
            $settings = Join-Path $caixa 'terminal\settings.json'
            New-Item -ItemType Directory -Path (Split-Path -Parent $settings) -Force | Out-Null
            [System.IO.File]::WriteAllText($settings, $SettingsExemplo, (New-Object System.Text.UTF8Encoding($false)))
            $original = (Get-FileHash -LiteralPath $settings).Hash
            $env:TERMINIMAL_SANDBOX = $caixa
            $base = @('-NoLogo', '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', $Instalador)
            $rotulo = 'PowerShell ' + $e.Nome

            $r = Invoke-Filho $e.Exe ($base + @('-Ajuda')) $e.Modulos
            if ($r.Codigo -eq 0 -and $r.Texto -match 'Uso:') { Add-Check "$rotulo · ajuda" 'ok' ('{0} ms' -f $r.Ms) } else { Add-Check "$rotulo · ajuda" 'falha' "código $($r.Codigo)" }

            $r = Invoke-Filho $e.Exe ($base + @('-Xyz')) $e.Modulos
            if ($r.Codigo -eq 2) { Add-Check "$rotulo · opção desconhecida" 'ok' 'sai com 2' } else { Add-Check "$rotulo · opção desconhecida" 'falha' "saiu com $($r.Codigo)" }

            $r = Invoke-Filho $e.Exe ($base + @('-Modo', 'config', '-Sim')) $e.Modulos
            $mantido = $false
            if (Test-Path -LiteralPath $settings) {
                $s = ConvertFrom-TerminimalJson ([System.IO.File]::ReadAllText($settings))
                $mantido = (@($s['profiles']['list'] | Where-Object { $_['name'] -eq 'Ubuntu' }).Count -eq 1) -and ($s['theme'] -eq 'Grafite')
            }
            if ($r.Codigo -eq 0 -and $mantido) { Add-Check "$rotulo · configuração" 'ok' ('{0} ms; perfil do usuário mantido' -f $r.Ms) }
            else { Add-Check "$rotulo · configuração" 'falha' ('código {0}; perfil do usuário mantido: {1}' -f $r.Codigo, $mantido) }

            $depois = (Get-FileHash -LiteralPath $settings).Hash
            $r = Invoke-Filho $e.Exe ($base + @('-Modo', 'diagnostico', '-Sim')) $e.Modulos
            if ($r.Codigo -eq 0 -and $r.Texto -match 'Tudo certo') { Add-Check "$rotulo · diagnóstico" 'ok' 'Tudo certo' } else { Add-Check "$rotulo · diagnóstico" 'falha' "código $($r.Codigo), sem 'Tudo certo'" }

            $r = Invoke-Filho $e.Exe ($base + @('-Modo', 'config', '-Sim')) $e.Modulos
            if ($r.Codigo -eq 0 -and (Get-FileHash -LiteralPath $settings).Hash -eq $depois) { Add-Check "$rotulo · segunda execução" 'ok' 'não muda nada' } else { Add-Check "$rotulo · segunda execução" 'falha' 'mudou o settings.json' }

            $r = Invoke-Filho $e.Exe ($base + @('-Modo', 'completa', '-Sim')) $e.Modulos
            if ($r.Codigo -eq 0) { Add-Check "$rotulo · completa" 'ok' 'roda até o fim (programas ficam de fora no teste)' } else { Add-Check "$rotulo · completa" 'falha' "código $($r.Codigo)" }

            if ($e.Nome -eq '5.1') {
                $doSete = @((Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'PowerShell\Modules'), (Join-Path $env:ProgramFiles 'PowerShell\7\Modules')) -join ';'
                $r = Invoke-Filho $e.Exe ($base + @('-Modo', 'diagnostico', '-Sim')) $doSete
                if ($r.Codigo -eq 0 -and $r.Texto -match 'Tudo certo') { Add-Check "$rotulo · aberto do PowerShell 7" 'ok' 'acha todos os comandos' } else { Add-Check "$rotulo · aberto do PowerShell 7" 'falha' "código $($r.Codigo)" }
            }

            $r = Invoke-Filho $e.Exe ($base + @('-Modo', 'desfazer', '-Sim')) $e.Modulos
            if ($r.Codigo -eq 0 -and (Get-FileHash -LiteralPath $settings).Hash -eq $original) { Add-Check "$rotulo · desfazer" 'ok' 'o settings.json voltou idêntico' } else { Add-Check "$rotulo · desfazer" 'falha' "código $($r.Codigo) ou arquivo diferente" }

            $r = Invoke-Filho $e.Exe ($base + @('-Modo', 'desfazer', '-Sim')) $e.Modulos
            if ($r.Codigo -eq 0 -and $r.Texto -match 'Nada para desfazer') { Add-Check "$rotulo · desfazer de novo" 'ok' 'Nada para desfazer' } else { Add-Check "$rotulo · desfazer de novo" 'falha' "código $($r.Codigo)" }

            # Desinstalar: instala de novo, remove tudo (com a cópia em ZIP) e confere que não sobrou nada
            $sem = @('-NoLogo', '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', $Desinstalador)
            $null = Invoke-Filho $e.Exe ($base + @('-Modo', 'config', '-Sim')) $e.Modulos
            $r = Invoke-Filho $e.Exe ($sem + @('-Modo', 'tudo', '-Sim')) $e.Modulos
            $sobrou = @(@($settings, (Join-Path $caixa 'config-terminal'), (Join-Path $caixa 'perfil\Microsoft.PowerShell_profile.ps1'), (Join-Path $caixa 'dados')) | Where-Object { Test-Path -LiteralPath $_ })
            $copias = @(Get-ChildItem -LiteralPath (Join-Path $caixa 'backups') -Filter 'antes-de-desinstalar_*.zip' -ErrorAction SilentlyContinue)
            if ($r.Codigo -eq 0 -and $sobrou.Count -eq 0 -and $copias.Count -eq 1) { Add-Check "$rotulo · desinstalar" 'ok' ('{0} ms; não sobrou nada e a cópia ficou em ZIP' -f $r.Ms) }
            else { Add-Check "$rotulo · desinstalar" 'falha' ('código {0}; sobrou: {1}; cópias: {2}' -f $r.Codigo, (($sobrou | ForEach-Object { Split-Path -Leaf $_ }) -join ', '), $copias.Count) }

            $r = Invoke-Filho $e.Exe ($sem + @('-Modo', 'tudo', '-Sim')) $e.Modulos
            if ($r.Codigo -eq 0 -and $r.Texto -match 'Nada para remover') { Add-Check "$rotulo · desinstalar de novo" 'ok' 'Nada para remover' } else { Add-Check "$rotulo · desinstalar de novo" 'falha' "código $($r.Codigo)" }
        }

        $antesCi = $env:CI
        $env:CI = '1'
        try {
            foreach ($bat in 'instalar.bat', 'desinstalar.bat') {
                $r = Invoke-Filho 'cmd.exe' @('/c', (Join-Path $Raiz $bat), '-Ajuda')
                if ($r.Codigo -eq 0 -and $r.Texto -match 'Uso:') { Add-Check $bat 'ok' 'repassa as opções e o código de saída' } else { Add-Check $bat 'falha' "código $($r.Codigo)" }
            }
        }
        finally { $env:CI = $antesCi }
    }
    finally {
        $env:TERMINIMAL_SANDBOX = $sandboxAntes
        Remove-Item -LiteralPath $raizTemp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# "62 ok, 1 aviso, 0 falhas"
function Get-TextoContagem {
    param([hashtable]$Contagem)
    return '{0} ok, {1}, {2}' -f $Contagem.ok, (Get-Contagem $Contagem.aviso 'aviso' 'avisos'), (Get-Contagem $Contagem.falha 'falha' 'falhas')
}

# Grava o relatório em Markdown e JSON na pasta relatorios.
function Write-Relatorio {
    param([string]$Pasta, [hashtable]$Contagem)
    New-Item -ItemType Directory -Path $Pasta -Force | Out-Null
    $nome = 'verificacao_{0}' -f (Get-Date -Format 'yyyy-MM-dd_HHmm')
    $md = New-Object System.Text.StringBuilder
    [void]$md.AppendLine('# Terminimal · verificação')
    [void]$md.AppendLine('')
    # A versão ajuda quem dá suporte; o nome do computador fica de fora, porque o relatório é para mandar
    $so = Get-TerminimalSistema
    $sistema = ('{0} {1}' -f $so.Nome, $so.Versao).Trim()
    [void]$md.AppendLine(('{0} · Terminimal {1} · {2}, build {3}' -f (Get-Date -Format 'dd/MM/yyyy HH:mm'), (Get-TerminimalVersao), $sistema, $so.Build))
    [void]$md.AppendLine('')
    [void]$md.AppendLine((Get-TextoContagem $Contagem))
    $grupo = ''
    foreach ($c in $script:Checks) {
        if ($c.grupo -ne $grupo) {
            $grupo = $c.grupo
            [void]$md.AppendLine('')
            [void]$md.AppendLine("## $grupo")
            [void]$md.AppendLine('')
            [void]$md.AppendLine('| | Verificação | Detalhe |')
            [void]$md.AppendLine('|---|---|---|')
        }
        $simbolo = @{ ok = 'ok'; aviso = 'aviso'; falha = 'FALHA'; info = 'info' }[$c.estado]
        [void]$md.AppendLine(('| {0} | {1} | {2} |' -f $simbolo, $c.nome, ($c.detalhe -replace '\|', '/')))
    }
    $arquivoMd = Join-Path $Pasta "$nome.md"
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($arquivoMd, $md.ToString(), $utf8)
    $resumo = [ordered]@{ versao = 1; terminimal = (Get-TerminimalVersao); windows = $sistema; build = $so.Build; criado = (Get-Date).ToString('s'); contagem = $Contagem; verificacoes = $script:Checks }
    [System.IO.File]::WriteAllText((Join-Path $Pasta "$nome.json"), (ConvertTo-TerminimalJson $resumo), $utf8)
    return $arquivoMd
}

# ---------------------------------------------------------------- principal

Initialize-Ui -Name 'verificar' -LogDir (Join-Path $Raiz 'scripts\logs')
$exitCode = Invoke-UiMain {
    $so = Get-TerminimalSistema
    Show-UiBanner 'Terminimal · verificação' (('versão {0} · {1} {2}' -f (Get-TerminimalVersao), $so.Nome, $so.Versao).Trim())
    Write-UiKeyValue 'Pasta' $Raiz
    Write-UiKeyValue 'Log' $script:UiLogFile

    Write-UiTitle 'O que vai acontecer'
    Write-UiPlanRow 'run' 'Instalação real' 'só olha: Terminal, perfil, fonte, módulos e programas'
    Write-UiPlanRow 'run' 'Backup de teste' 'numa cópia da configuração, numa pasta temporária'
    if ($Rapido) { Write-UiPlanRow 'skip' 'Fluxos' 'ficam de fora (-Rapido)' }
    else { Write-UiPlanRow 'run' 'Fluxos' 'instalar e desinstalar, todos os modos, 5.1 e 7' }
    Write-UiPlanRow 'ok' 'Seu Windows' 'nada muda; as pastas temporárias são apagadas no fim'
    Write-Host ''
    if ($script:UiInteractive -and -not (Read-UiConfirm 'Começar?' 's')) { Write-UiInfo 'Nada foi conferido.'; return }

    $etapas = 5
    if (-not $Rapido) { $etapas = 6 }
    Set-UiSteps $etapas
    $script:Pwsh = ''
    $script:Pwsh7 = $null
    Test-Ambiente
    Test-WindowsTerminal
    Test-Perfil
    Test-FonteModulosFerramentas
    Test-GitBackup
    if (-not $Rapido) { Test-Fluxos }

    $contagem = @{ ok = 0; aviso = 0; falha = 0; info = 0 }
    foreach ($c in $script:Checks) { $contagem[$c.estado]++ }
    Write-UiTitle 'Resumo'
    $grupos = @($script:Checks | ForEach-Object { $_.grupo } | Select-Object -Unique)
    foreach ($g in $grupos) {
        $doGrupo = @($script:Checks | Where-Object { $_.grupo -eq $g })
        $falhas = @($doGrupo | Where-Object { $_.estado -eq 'falha' }).Count
        $avisos = @($doGrupo | Where-Object { $_.estado -eq 'aviso' }).Count
        $nomeLinha = $script:Curtos[$g]
        $valor = Get-Contagem $doGrupo.Count 'verificação' 'verificações'
        if ($falhas -gt 0) { Write-UiRow $nomeLinha $valor (Get-Contagem $falhas 'falha' 'falhas') 'Err' }
        elseif ($avisos -gt 0) { Write-UiRow $nomeLinha $valor (Get-Contagem $avisos 'aviso' 'avisos') 'Warn' }
        else { Write-UiRow $nomeLinha $valor 'ok' 'Ok' }
    }

    $relatorio = Write-Relatorio (Join-Path $Raiz 'relatorios') $contagem
    Show-UiWarnings
    # Só a pasta e o nome: o caminho inteiro passaria da borda da caixa
    $linhas = @(((Get-TextoContagem $contagem) + '.'), ('Relatório: relatorios\{0}' -f (Split-Path -Leaf $relatorio)), "Tempo: $(Get-UiElapsed).")
    if ($contagem.falha -gt 0) {
        Show-UiResult 'error' 'Há falhas' ($linhas + @('Cada falha acima diz o que fazer. Depois, rode a verificação de novo.'))
        $script:UiExitCode = 1
        return
    }
    if ($contagem.aviso -gt 0) { Show-UiResult 'warn' 'Tudo funcionando, com avisos' $linhas }
    else { Show-UiResult 'ok' 'Tudo certo' $linhas }
}
exit $exitCode
