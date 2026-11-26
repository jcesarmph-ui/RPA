<div align="center">

# 🏭 PCP — Automação do Plano de Corte

![Power Automate](https://img.shields.io/badge/Power_Automate_Desktop-0066FF?style=for-the-badge&logo=powerautomate&logoColor=white)
![RPA](https://img.shields.io/badge/RPA-Robô_de_tela-8A2BE2?style=for-the-badge)
![n8n](https://img.shields.io/badge/n8n-EA4B71?style=for-the-badge&logo=n8n&logoColor=white)
![PowerShell](https://img.shields.io/badge/PowerShell-5391FE?style=for-the-badge&logo=powershell&logoColor=white)
![Claude Code](https://img.shields.io/badge/Claude_Code-D97757?style=for-the-badge&logo=anthropic&logoColor=white)
![Status](https://img.shields.io/badge/status-em_estudo-FFD54F?style=for-the-badge)

**Robôs que leem o plano de corte em PDF, organizam todas as informações e — o objetivo —
digitam no ERP para gerar a ordem de fabricação sozinhos.**

</div>

---

## 🧭 Navegação

- [🎯 Visão Geral](#-visão-geral)
- [⚙️ O que já funciona](#️-o-que-já-funciona)
- [🤖 Como o robô lê o plano](#-como-o-robô-lê-o-plano)
- [🏗️ Arquitetura planejada](#️-arquitetura-planejada)
- [🧰 Tecnologias](#-tecnologias)
- [🛠️ Como está sendo desenvolvido](#️-como-está-sendo-desenvolvido)
- [📁 Estrutura do repositório](#-estrutura-do-repositório)

---

## 🎯 Visão Geral

| ❌ Problema | 💡 Solução | ✅ Resultado esperado |
|---|---|---|
| O plano de corte chega em PDF e é **redigitado à mão** no ERP para gerar a OF | Um robô (RPA) **lê o PDF** e **preenche a tela do ERP** | Fim da digitação dupla, menos erro, OF criada em minutos |
| Ninguém vê de uma vez **o status de cada plano** × data de entrega | Cada plano lido vira registro com status (gerou OF? cortou? pesou?) | Painel 🔴 atrasado / 🟡 em risco / 🟢 em dia |
| Avisos e cobranças dependem de **alguém lembrar** | Fluxos automáticos mandam e-mail/Teams | O que dependia de memória passa a acontecer sozinho, com registro (ISO 9001 / IATF) |

```mermaid
mindmap
  root((PCP automatizado))
    Entrada
      Plano de corte em PDF
      E-mail do Outlook
    Leitura
      Extrair texto do PDF
      Todos os campos do plano
      Planilha dos planos lidos
    RPA no ERP
      Abrir a tela de OF
      Preencher campos
      Ler o número da OF
    Avisos
      E-mail diário de prazos
      Conferência humana
    Visão
      Painel de status
      Power BI
```

---

## ⚙️ O que já funciona

- [x] **Robô no Power Automate Desktop** lê todos os PDFs de uma pasta, extrai o texto e grava
      **todos os campos** do plano numa planilha (uma linha por corte).
- [x] **Treino de RPA** (Calculadora do Windows): abrir o programa, clicar, **ler a tela**,
      limpar o dado, mostrar e fechar — a mesma receita que vai para o ERP.
- [x] **Teste no n8n**: o fluxo dispara sozinho quando um PDF cai numa pasta vigiada e extrai os
      dados do plano.
- [x] **Análise da tela de OF do ERP**: os campos batem com o que o plano traz — dá para o robô
      preencher.

<details>
<summary>📋 Campos extraídos do plano de corte</summary>

| Do plano | De cada corte | Totais |
|---|---|---|
| data, material, espessura, largura da bobina, bobina, lote, OV-Benef, peso da bobina | código, largura, descrição, espessura ± tolerância, largura ± tolerância, qtd. de rolos, %, peso líquido, entregas (data e quantidade) | cortes (mm e kg), sobra (mm e kg), aproveitamento, observações |

</details>

---

## 🤖 Como o robô lê o plano

```mermaid
flowchart LR
    A[📂 PDF na pasta<br/>entrada] --> B[📄 Extrair texto<br/>de PDF]
    B --> C[⚙️ Script PowerShell<br/>regras de busca]
    C --> D[📊 planos_lidos.csv<br/>uma linha por corte]
    D -. próximo .-> E[🖱️ RPA preenche<br/>a tela de OF]
    E -. próximo .-> F[📧 Aviso para<br/>conferência]
```

1. O PDF é transformado em texto e as quebras de linha são juntadas.
2. **Expressões regulares** acham cada informação pelo rótulo vizinho (ex.: o lote vem logo depois
   do código da bobina) e cada linha de corte pelo padrão *código · largura · descrição · rolos ·
   % · peso líquido · entregas*.
3. Se o PDF não for do modelo conhecido, o robô grava um aviso **"modelo não reconhecido"** em vez
   de inventar dados.

<details>
<summary>🧩 Detalhes que apareceram no caminho</summary>

- No Power Automate, tudo entre `%…%` é variável — o símbolo de porcentagem das regras foi escrito
  como `\x25` para não confundir.
- No Windows 11 o `calc.exe` abre outro programa e se fecha: o robô não pode "esperar o
  aplicativo carregar", e sim esperar a janela.
- No n8n, o vigia de pasta precisa de **polling** no Windows (o arquivo recém-copiado fica
  trancado por um instante e o vigia rápido desiste).
- Texto vazio no Power Automate se escreve `%''%`.

</details>

---

## 🏗️ Arquitetura planejada

```mermaid
flowchart TB
    subgraph Entrada
        E1[📧 Plano por e-mail]
        E2[📂 Pasta de planos]
    end
    subgraph Robô[Power Automate Desktop]
        R1[Ler PDF] --> R2[Extrair campos]
        R2 --> R3[RPA na tela de OF do ERP]
    end
    subgraph Saída
        S1[📊 Planilha / banco dos planos]
        S2[📧 Resumo para conferência]
        S3[📈 Painel de status × entrega]
    end
    E1 --> R1
    E2 --> R1
    R2 --> S1
    R3 --> S2
    S1 --> S3
```

| Camada | Plano |
|---|---|
| **Entrada** | plano em PDF pelo Outlook → salvo na pasta de entrada |
| **Dados do ERP** | exportação do ERP, se existir; senão RPA para conferir OF e pesagem |
| **Chão de fábrica** | Power Apps no celular/tablet: apontar corte e pesagem |
| **Avisos** | e-mail diário com planos atrasados e em risco |
| **Visão** | Power BI com o status de cada plano × data de entrega |

---

## 🧰 Tecnologias

| Tecnologia | Aplicação no projeto |
|---|---|
| **Power Automate Desktop** | fluxo principal: ler PDFs, chamar o script, RPA na tela do ERP |
| **PowerShell** | regras de leitura do plano e gravação da planilha |
| **Expressões regulares** | achar cada campo no texto do PDF |
| **n8n** | primeiro teste: pasta vigiada → PDF → dados |
| **Microsoft Entra** | registro de aplicativo para o e-mail (aguardando liberação) |
| **UiPath** (estudo) | RPA líder de mercado, estudado em paralelo |
| **Claude Code** | par de programação: guia passo a passo, scripts e testes |

---

## 🛠️ Como está sendo desenvolvido

- Aprendizado **na prática**, um passo por vez, com dados reais **só no PC** (nunca no Git).
- Cada robô é testado primeiro num ambiente seguro (Calculadora, programa de demonstração) antes
  de chegar perto do ERP.
- Decisões registradas em [`docs/decisoes/`](docs/decisoes/).

### 🗺️ Roteiro

- [x] Teste no n8n: pasta vigiada → PDF → dados
- [x] Power Automate Desktop: ler PDFs e gravar todos os campos numa planilha
- [x] Primeiro RPA (Calculadora): abrir, clicar, ler a tela, fechar
- [ ] RPA num formulário de demonstração com os dados da planilha
- [ ] Mover os PDFs lidos para a pasta `lidos`
- [ ] E-mail de resumo pelo Outlook
- [ ] De-para dos campos do ERP (produto, referência, cliente…)
- [ ] RPA na tela de OF do ERP — primeiro só preenchendo, com conferência humana
- [ ] Status dos planos × data de entrega (🔴 🟡 🟢)
- [ ] Painel no Power BI

---

## 📁 Estrutura do repositório

```
PCP/
├── README.md
├── docs/decisoes/          # registros de decisão (ADR)
├── power-automate/         # fluxos do Power Automate Desktop (texto copiado do editor)
├── robo/ler_plano.ps1      # regras de leitura do plano, chamado pelo Power Automate
└── n8n/                    # teste no n8n: fluxo exportado e código do nó
```

---

<div align="center">

**O que hoje depende de alguém copiar, colar e lembrar, o robô passa a fazer sozinho — com registro.**

</div>
