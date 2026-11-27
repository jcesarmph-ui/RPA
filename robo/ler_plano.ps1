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

# ---------------------------------------------------------------------
# Campos já prontos para a OF no LGCorp (colunas "of_"), conforme o PCP:
# o robô só copia; o que é interpretativo a pessoa preenche na tela.
# ---------------------------------------------------------------------
# Código do cliente pelo nome do arquivo: "(30-061 - ...)" = cliente 030, item 61
$cliente = if ($arquivo -match '\((\d+)-\d+') { '{0:D3}' -f [int]$Matches[1] } else { '030' }
$primeiraData = if (@($linhas)[0].entregas -match '(\d{2}/\d{2}/\d{4})') { $Matches[1] } else { '' }
foreach ($l in @($linhas)) {
    $l | Add-Member -NotePropertyMembers ([ordered]@{
        of_cliente        = '51'                          # teste: só Itaesbra (51 mostra ITAESBRA)
        of_cod_parc       = $cab.bobina                   # bobina mãe
        of_lote           = $cab.ov_benef                 # Selec. Num. Lote = OV Benef
        of_quant_kg       = $cab.cortes_total_kg          # peso líquido (soma dos cortes)
        of_passadas       = '1'                           # a pessoa aumenta se precisar
        of_data_entrega   = $primeiraData                 # sem o "(1)"
        of_qtd_itens      = [string](@($linhas).Count + 1) # cortes + 1 sucata
        of_item_cod_parc  = $l.corte                      # item da ordem (MORL...)
        of_item_qtd_tiras = $l.qtd_rolos                  # Qtd. Tir/Cortes
        of_sucata_cod     = "SU-$cliente"                 # Itaesbra 030 -> SU-030
        of_sucata_esp     = $cab.espessura_mm             # espessura do material
        of_sucata_largura = $cab.sobra_mm -replace '-', '' # sobra sem o sinal
    })
}

# Se a planilha antiga não tem as colunas novas, guarda ela com outro nome
if ((Test-Path $saida) -and -not ((Get-Content $saida -TotalCount 1) -match 'of_cliente')) {
    Move-Item $saida ($saida -replace '\.csv$', "_antigo_$(Get-Date -Format yyyyMMdd_HHmmss).csv")
}

# Acrescenta na planilha (separador ; para o Excel em português)
$linhas | Export-Csv -Path $saida -Delimiter ';' -NoTypeInformation -Encoding UTF8 -Append

# Resumo que volta para o Power Automate (variável PowershellOutput)
"$($cab.bobina) | $(@($linhas).Count) corte(s): $((@($linhas) | ForEach-Object corte) -join ', ')"
