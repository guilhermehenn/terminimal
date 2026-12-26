# perfil-dados.ps1 · Comandos de dados: jsonclip, b64, deb64, epoch e uuid (Terminimal)
# Carregado pelo perfil.ps1, na mesma pasta. Trabalham só com o texto que você passar ou copiar.

# Só muda os espaços e as quebras de linha. ConvertFrom-Json e ConvertTo-Json mudariam o conteúdo: datas
# passariam para o fuso da máquina e uma lista de um item só perderia os colchetes.
function Format-JsonTexto([string]$Texto) {
    $documento = [System.Text.Json.JsonDocument]::Parse($Texto)
    $opcoes = [System.Text.Json.JsonSerializerOptions]::new()
    $opcoes.WriteIndented = $true
    $opcoes.Encoder = [System.Text.Encodings.Web.JavaScriptEncoder]::UnsafeRelaxedJsonEscaping
    return [System.Text.Json.JsonSerializer]::Serialize($documento.RootElement, [System.Text.Json.JsonElement], $opcoes)
}
function jsonclip {
    try {
        Format-JsonTexto (Get-Clipboard -Raw) | Set-Clipboard
        Write-UiLinha ok 'JSON formatado e copiado de volta.'
    } catch {
        Write-UiLinha erro 'A área de transferência não tem um JSON válido. Copie o JSON inteiro e rode de novo.'
    }
}
function b64 {
    param([Parameter(Mandatory, ValueFromPipeline)][string]$Texto)
    process { [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($Texto)) }
}
function deb64 {
    param([Parameter(Mandatory, ValueFromPipeline)][string]$Texto)
    process {
        try { [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Texto.Trim())) }
        catch { Write-UiLinha erro 'O texto não é Base64 válido. Confira se ele foi copiado inteiro.' }
    }
}
function epoch {
    param([Parameter(Mandatory)][long]$Valor)
    $data = if ($Valor -gt 99999999999) { [DateTimeOffset]::FromUnixTimeMilliseconds($Valor) } else { [DateTimeOffset]::FromUnixTimeSeconds($Valor) }
    $data.ToLocalTime().ToString('dd/MM/yyyy HH:mm:ss')
}
function uuid {
    $novo = [guid]::NewGuid().ToString()
    $novo | Set-Clipboard
    $novo
}
