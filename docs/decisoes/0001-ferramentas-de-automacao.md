# 0001 — Ferramentas de automação: Power Automate Desktop no centro

- **Data:** 2026-11-26
- **Situação:** aceita

## Contexto

O PCP recebe os planos de corte em PDF e redigita as informações no ERP para gerar a ordem de
fabricação (OF). O ERP é um programa instalado no PC, antigo, sem API conhecida. A proposta de
automação apresentada à diretoria foi bem recebida e a empresa estuda adotar a Power Platform.

Ferramentas avaliadas:

| Ferramenta | Pontos fortes | Limites aqui |
|---|---|---|
| **n8n** (local) | integrações por API, grátis, fluxo visual | não mexe em telas de programas; e-mail corporativo exige liberação do administrador |
| **Power Automate Desktop** | já vem no Windows 11; lê PDF, Excel e Outlook do PC; **RPA** em programas antigos | versão grátis não dispara sozinha; nuvem e "unattended" são pagos |
| **UiPath** | líder de mercado em RPA, muito pedido em vagas | licença comercial paga; a Community é só para estudo |

## Decisão

- **Power Automate Desktop** é a peça central: lê o plano e, no futuro, digita no ERP (RPA).
- **n8n** foi usado como primeiro teste (ler o PDF de uma pasta) e fica pausado.
- **UiPath** é estudado à parte (UiPath Academy), sem dados da empresa.
- A lógica de leitura do plano fica num **script PowerShell** chamado pelo fluxo: uma ação no
  lugar de dezenas de "Analisar texto", e as mesmas regras do teste no n8n.

## Consequências

- Os primeiros fluxos rodam com o PC ligado e alguém clicando em "Executar".
- Para rodar sozinho (gatilho, sem ninguém no PC) será preciso licença — decisão da empresa.
- Testes no ERP só em base de teste ou com o robô preenchendo sem salvar.
