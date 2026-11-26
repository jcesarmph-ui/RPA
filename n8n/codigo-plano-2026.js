// =====================================================================
// Lê TODAS as informações do plano de corte (texto que o nó anterior
// tirou do PDF). Só o modelo atual (2026): "Plano de Corte",
// BOBINA / LOTE IEB / OV - Benef ...
// Saída: uma linha por corte, repetindo os dados do cabeçalho do plano
// (fica fácil de virar planilha depois).
// =====================================================================

const texto = $input.first().json.text || '';

// Junta tudo numa linha só com espaços simples (o PDF quebra linhas no meio)
const t = texto.replace(/\s+/g, ' ').trim();

// Pega o 1º grupo de uma regra; devolve '' se não achar
const pegar = (regra, fonte = t) => ((fonte.match(regra) || [])[1] || '').trim();

const linhas = [];

if (/Plano de Corte/.test(texto) && /LOTE IEB/.test(texto)) {
  const cab = {
    data_plano: pegar(/Entrega \(s\) (\d{2}\/\d{2}\/\d{4})/),
    material: pegar(/Entrega \(s\) \d{2}\/\d{2}\/\d{4} (\S+)/),
    espessura_mm: pegar(/Plano de Corte ([\d,]+) mm/),
    largura_bobina_mm: pegar(/Plano de Corte [\d,]+ mm (\d+) mm/),
    bobina: pegar(/Peso (BB-\S+)/),
    lote: pegar(/Peso BB-\S+ (\S+)/),
    ov_benef: pegar(/Peso BB-\S+ \S+ (\S+)/),
    largura: pegar(/Peso BB-\S+ \S+ \S+ (\S+)/),
    peso_bobina_kg: pegar(/Peso BB-\S+ \S+ \S+ \S+ (\S+)/),
    cortes_total_mm: pegar(/Cortes ([-\d,]+) mm/),
    cortes_total_kg: pegar(/Cortes [-\d,]+ mm ([-\d,]+) kg/),
    sobra_mm: pegar(/Sobra ([-\d,]+) mm/),
    sobra_kg: pegar(/Sobra [-\d,]+ mm ([-\d,]+) kg/),
    aproveitamento: pegar(/Aproveitamento ([\d,]+%)/),
    observacoes: pegar(/Observações (.*?) Resultados/),
  };

  // Cada corte: código, largura, descrição, qtd rolos, %, peso líquido,
  // e depois as entregas (data + quantidade, podem ser várias)
  const regra = /([A-Z]{2,}\d{3,}) ([\d,]+) (ROLO .*?ESP\. ([\d,]+)\+-([\d,]+) X ([\d,]+)\+-([\d,]+)) (\d+) (\d+%) (\d+)((?: \d{2}\/\d{2}\/\d{4} \d+)*)/g;
  for (const m of t.matchAll(regra)) {
    const entregas = [...m[11].matchAll(/(\d{2}\/\d{2}\/\d{4}) (\d+)/g)]
      .map((e) => `${e[1]} (${e[2]})`).join(' / ');
    linhas.push({
      ...cab,
      corte: m[1],
      largura_corte_mm: m[2],
      descricao: m[3],
      espessura_corte_mm: m[4],
      tol_espessura: '±' + m[5],
      largura_corte_desc_mm: m[6],
      tol_largura: '±' + m[7],
      qtd_rolos: m[8],
      percentual: m[9],
      peso_liquido_kg: m[10],
      entregas,
    });
  }
}

// Se não reconheceu nada, devolve um aviso em vez de ficar vazio
if (linhas.length === 0) {
  return [{ json: { aviso: 'Modelo de plano não reconhecido', texto } }];
}

// Guarda também o nome do arquivo lido
const arquivo = ($('Local File Trigger').isExecuted ? $('Local File Trigger').first().json.path : '') || '';
return linhas.map((l) => ({ json: { arquivo, ...l } }));
