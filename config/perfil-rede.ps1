# perfil-rede.ps1 · Comandos de rede: testa, portas, ip e dns (Terminimal)
# Carregado pelo perfil.ps1, na mesma pasta. Nada aqui acessa a internet sozinho: testa e dns só
# consultam o servidor que você informar.

function testa {
    param(
        [Parameter(Mandatory)][string]$Servidor,
        [Parameter(Mandatory)][int]$Porta
    )
    $r = Test-NetConnection -ComputerName $Servidor -Port $Porta -WarningAction SilentlyContinue
    if ($r.TcpTestSucceeded) {
        Write-UiLinha ok "${Servidor}:$Porta respondeu ($($r.RemoteAddress))"
    } else {
        Write-UiLinha erro "${Servidor}:$Porta não respondeu. Confira a VPN, o firewall ou se o serviço está no ar."
    }
}
function portas {
    param([int]$Porta)
    $escuta = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue
    if ($Porta) { $escuta = $escuta | Where-Object LocalPort -EQ $Porta }
    $escuta | Sort-Object LocalPort -Unique | ForEach-Object {
        [pscustomobject]@{
            Porta    = $_.LocalPort
            Processo = (Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue).ProcessName
            PID      = $_.OwningProcess
        }
    } | Format-Table -AutoSize
}
function ip {
    Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' } |
        Select-Object @{ n = 'Interface'; e = { $_.InterfaceAlias } }, @{ n = 'IP'; e = { $_.IPAddress } } |
        Format-Table -AutoSize
}
function dns {
    param([Parameter(Mandatory)][string]$Nome)
    Resolve-DnsName -Name $Nome | Select-Object Name, Type, IPAddress, NameHost | Format-Table -AutoSize
}
