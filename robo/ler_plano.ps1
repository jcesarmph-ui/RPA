# =====================================================================
# Lê TODAS as informações do plano de corte (modelo 2026) a partir do
# texto que o Power Automate tirou do PDF e acrescenta uma linha por
# corte na planilha robo\planos_lidos.csv (abre no Excel).
# O Power Automate cola o texto do PDF e o nome do arquivo logo abaixo.
# =====================================================================

$texto = @'
%ExtractedPDFText%
'@
$arquivo = '%CurrentItem%'

$pasta = 'C:\Users\rodrigo.lima\Projetos\PCP\robo'
$saida = Join-Path $pasta 'planos_lidos.csv'

# Guarda o último texto lido (ajuda a conferir se algo não sair certo)
Set-Content -Path (Join-Path $pasta 'ultimo_texto.txt') -Value $texto -Encoding UTF8

# Junta tudo numa linha só com espaços simples (o PDF quebra linhas no meio)
$t = ($texto -replace '\s+', ' ').Trim()

# Pega o 1º grupo de uma regra; devolve '' se não achar
function Pegar($regra) { if ($t -match $regra) { $Matches[1].Trim() } else { '' } }

$cab = [ordered]@{
    arquivo           = Split-Path $arquivo -Leaf
    data_plano        = Pegar 'Entrega \(s\) (\d{2}/\d{2}/\d{4})'
    material          = Pegar 'Entrega \(s\) \d{2}/\d{2}/\d{4} (\S+)'
    espessura_mm      = Pegar 'Plano de Corte ([\d,]+) mm'
    largura_bobina_mm = Pegar 'Plano de Corte [\d,]+ mm (\d+) mm'
    bobina            = Pegar 'Peso (BB-\S+)'
    lote              = Pegar 'Peso BB-\S+ (\S+)'
    ov_benef          = Pegar 'Peso BB-\S+ \S+ (\S+)'
    peso_bobina_kg    = Pegar 'Peso BB-\S+ \S+ \S+ \S+ (\S+)'
    cortes_total_mm   = Pegar 'Cortes ([-\d,]+) mm'
    cortes_total_kg   = Pegar 'Cortes [-\d,]+ mm ([-\d,]+) kg'
    sobra_mm          = Pegar 'Sobra ([-\d,]+) mm'
    sobra_kg          = Pegar 'Sobra [-\d,]+ mm ([-\d,]+) kg'
    aproveitamento    = Pegar 'Aproveitamento ([\d,]+\x25)'
    observacoes       = Pegar 'Observações (.*?) Resultados'
}

# Cada corte: código, largura, descrição, qtd rolos, percentual, peso líquido e entregas
$regra = '([A-Z]{2,}\d{3,}) ([\d,]+) (ROLO .*?ESP\. ([\d,]+)\+-([\d,]+) X ([\d,]+)\+-([\d,]+)) (\d+) (\d+\x25) (\d+)((?: \d{2}/\d{2}/\d{4} \d+)*)'
$linhas = foreach ($m in [regex]::Matches($t, $regra)) {
    $g = $m.Groups
    $entregas = ([regex]::Matches($g[11].Value, '(\d{2}/\d{2}/\d{4}) (\d+)') |
        ForEach-Object { "$($_.Groups[1].Value) ($($_.Groups[2].Value))" }) -join ' / '
    $l = [ordered]@{} + $cab
    $l.corte           = $g[1].Value
    $l.largura_corte   = $g[2].Value
    $l.descricao       = $g[3].Value
    $l.espessura_corte = $g[4].Value
    $l.tol_espessura   = '±' + $g[5].Value
    $l.tol_largura     = '±' + $g[7].Value
    $l.qtd_rolos       = $g[8].Value
    $l.percentual      = $g[9].Value
    $l.peso_liquido_kg = $g[10].Value
    $l.entregas        = $entregas
    [pscustomobject]$l
}

if (-not $linhas) {
    $linhas = [pscustomobject]([ordered]@{} + $cab + @{ corte = 'MODELO NÃO RECONHECIDO' })
}

# Acrescenta na planilha (separador ; para o Excel em português)
$linhas | Export-Csv -Path $saida -Delimiter ';' -NoTypeInformation -Encoding UTF8 -Append

# Resumo que volta para o Power Automate (variável PowershellOutput)
"$($cab.bobina) | $(@($linhas).Count) corte(s): $((@($linhas) | ForEach-Object corte) -join ', ')"
