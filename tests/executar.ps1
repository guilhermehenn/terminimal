#Requires -Version 5.1
# executar.ps1 · Roda os testes do Terminimal (Pester 5) no PowerShell em que for chamado.
# O testar.bat, na raiz, chama este arquivo no Windows PowerShell 5.1 e no PowerShell 7.
#
# Uso:  executar.ps1 [-Detalhes] [-SemCor] [-Ajuda]
#
# Resultados: tests\resultado-<ps51|ps7>.xml (NUnit), .txt (a saída) e .json (o resumo).
# Códigos de saída: 0 todos passaram · 1 algum falhou ou o Pester não pôde ser instalado
param(
    [switch]$Detalhes,
    [switch]$SemCor,
    [switch]$Ajuda
)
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
    exit 2
}

# Os arquivos de teste rodam nesta mesma sessão e o $script: deles cai aqui; por isso os nomes
# abaixo têm o prefixo Exec, que os testes não usam.
$ExecRaiz = Split-Path -Parent $PSScriptRoot
$ExecPastaTestes = $PSScriptRoot
$ExecEdicao = 'ps51'
if ($PSVersionTable.PSVersion.Major -ge 7) { $ExecEdicao = 'ps7' }
$ExecTxt = Join-Path $ExecPastaTestes "resultado-$ExecEdicao.txt"
$ExecXml = Join-Path $ExecPastaTestes "resultado-$ExecEdicao.xml"
$ExecResumo = Join-Path $ExecPastaTestes "resultado-$ExecEdicao.json"
# Só a linha 5: uma versão maior pode mudar o jeito de escrever os testes
$ExecVersaoPester = [version]'5.3.0'
$ExecTetoPester = [version]'5.99.99'

# Aberto a partir do PowerShell 7 (pelo .bat ou direto), o Windows PowerShell herda a pasta de
# módulos do 7 e não acha comandos como Get-FileHash, Expand-Archive e Get-ScheduledTask. Aqui ela
# volta a ser a do Windows PowerShell, mantendo as pastas extras da máquina.
if ($PSVersionTable.PSEdition -ne 'Core') {
    $pastasModulos = New-Object System.Collections.Generic.List[string]
    $vistasModulos = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $candidatasModulos = @(
        (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'WindowsPowerShell\Modules'),
        (Join-Path $env:ProgramFiles 'WindowsPowerShell\Modules'),
        (Join-Path $PSHOME 'Modules')
    ) + @(([string][Environment]::GetEnvironmentVariable('PSModulePath', 'Machine')) -split ';')
    foreach ($pastaModulo in $candidatasModulos) {
        if ($pastaModulo -and $pastaModulo -notmatch '\\PowerShell\\(7|Modules)' -and $vistasModulos.Add($pastaModulo)) { $pastasModulos.Add($pastaModulo) }
    }
    $env:PSModulePath = $pastasModulos -join ';'
}

$script:UiVerbose = [bool]$Detalhes
$script:UiNoColor = [bool]$SemCor
$script:UiAssumeYes = $true
. (Join-Path $ExecRaiz 'scripts\lib\ui.ps1')

function Get-Pester {
    return Get-Module -ListAvailable -Name Pester | Where-Object { $_.Version -ge $ExecVersaoPester -and $_.Version -le $ExecTetoPester } | Sort-Object Version -Descending | Select-Object -First 1
}

Initialize-Ui -Name 'testes' -LogDir ''
$transcricao = $false
try { Start-Transcript -LiteralPath $ExecTxt -Force | Out-Null; $transcricao = $true } catch { }

$exitCode = Invoke-UiMain {
    Show-UiBanner 'Terminimal · testes' ('PowerShell {0} ({1})' -f $PSVersionTable.PSVersion, $PSVersionTable.PSEdition)
    Write-UiKeyValue 'Pasta' $ExecRaiz
    Write-UiKeyValue 'Resultado' $ExecTxt

    Set-UiSteps 2
    Write-UiStep 'Ferramentas de teste'
    $pester = Get-Pester
    if ($pester) {
        Write-UiOk "Pester $($pester.Version) já instalado"
    }
    else {
        try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }
        $inicio = Get-Date
        Start-UiSpinner 'Pester 5 (PowerShell Gallery)'
        try {
            if ($PSVersionTable.PSVersion.Major -lt 7) {
                $nuget = Get-PackageProvider -ListAvailable -Name NuGet -ErrorAction SilentlyContinue | Where-Object { $_.Version -ge [version]'2.8.5.201' }
                if (-not $nuget) { Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Scope CurrentUser -Force | Out-Null }
            }
            Install-Module -Name Pester -MinimumVersion $ExecVersaoPester -MaximumVersion $ExecTetoPester -Scope CurrentUser -Force -SkipPublisherCheck -AllowClobber -Repository PSGallery
        }
        catch {
            Stop-UiSpinner
            Stop-UiWithError "O Pester 5 não foi instalado: $($_.Exception.Message)" 'Confira a internet e rode de novo. Para instalar à mão: Install-Module Pester -MaximumVersion 5.99.99 -Scope CurrentUser -Force -SkipPublisherCheck'
        }
        Stop-UiSpinner
        $pester = Get-Pester
        if (-not $pester) { Stop-UiWithError 'O Pester 5 foi baixado, mas não aparece na lista de módulos.' 'Feche o terminal, abra de novo e rode o testar.bat.' }
        Write-UiDone "Pester $($pester.Version)" ((Get-Date) - $inicio).TotalSeconds
    }
    Import-Module $pester.Path -Force

    # PSScriptAnalyzer é opcional: sem ele, o teste do analisador fica como pulado
    if (Get-Module -ListAvailable -Name PSScriptAnalyzer) { Write-UiOk 'PSScriptAnalyzer já instalado' }
    else {
        $inicio = Get-Date
        Start-UiSpinner 'PSScriptAnalyzer (PowerShell Gallery)'
        try {
            Install-Module -Name PSScriptAnalyzer -Scope CurrentUser -Force -SkipPublisherCheck -Repository PSGallery -ErrorAction Stop
            Stop-UiSpinner
            Write-UiDone 'PSScriptAnalyzer' ((Get-Date) - $inicio).TotalSeconds
        }
        catch {
            Stop-UiSpinner
            Write-UiWarn "O PSScriptAnalyzer não foi instalado ($($_.Exception.Message)); o teste do analisador fica de fora."
        }
    }

    Write-UiStep 'Testes'
    $config = New-PesterConfiguration
    $config.Run.Path = $ExecPastaTestes
    $config.Run.PassThru = $true
    $config.Run.Exit = $false
    $config.Output.Verbosity = 'Detailed'
    $config.TestResult.Enabled = $true
    $config.TestResult.OutputFormat = 'NUnitXml'
    $config.TestResult.OutputPath = $ExecXml
    $resultado = Invoke-Pester -Configuration $config

    $falhas = New-Object System.Collections.ArrayList
    foreach ($teste in @($resultado.Failed)) {
        $mensagem = ''
        if ($teste.ErrorRecord) { $mensagem = (@($teste.ErrorRecord) | ForEach-Object { $_.Exception.Message }) -join ' | ' }
        [void]$falhas.Add([ordered]@{ teste = $teste.ExpandedPath; erro = $mensagem })
    }
    $resumo = [ordered]@{
        powershell = $PSVersionTable.PSVersion.ToString()
        pester     = $pester.Version.ToString()
        passaram   = $resultado.PassedCount
        falharam   = $resultado.FailedCount
        pulados    = $resultado.SkippedCount
        duracao    = [Math]::Round($resultado.Duration.TotalSeconds, 1)
        falhas     = $falhas
    }
    [System.IO.File]::WriteAllText($ExecResumo, (ConvertTo-Json -InputObject $resumo -Depth 5), (New-Object System.Text.UTF8Encoding($false)))

    Write-UiTitle 'Resumo'
    Write-UiRow 'Passaram' ([string]$resultado.PassedCount) 'ok' 'Ok'
    if ($resultado.FailedCount -gt 0) { Write-UiRow 'Falharam' ([string]$resultado.FailedCount) 'erro' 'Err' }
    if ($resultado.SkippedCount -gt 0) { Write-UiRow 'Pulados' ([string]$resultado.SkippedCount) '-' 'Dim' }

    if ($resultado.FailedCount -gt 0 -or $resultado.Result -ne 'Passed') {
        $linhas = @(('{0} teste(s) falharam.' -f $resultado.FailedCount))
        foreach ($f in @($falhas | Select-Object -First 5)) { $linhas += ('{0}' -f $f.teste) }
        $linhas += ('Detalhes: {0}' -f (Split-Path -Leaf $ExecTxt))
        Show-UiResult 'error' 'Testes com falha' $linhas
        $script:UiExitCode = 1
        return
    }
    Show-UiResult 'ok' 'Todos os testes passaram' @(('{0} testes em {1}.' -f $resultado.PassedCount, (Get-UiElapsed)))
}

if ($transcricao) { try { Stop-Transcript | Out-Null } catch { } }
exit $exitCode
