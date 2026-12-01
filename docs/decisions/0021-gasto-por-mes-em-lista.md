# 0021 · Gasto por mês em lista

**Estado:** aprovada a 2026-12-01 (Fase 20, bloco A; plano em `planning/fase-20.md`). Pedido do utilizador por causa da dislexia.

## Contexto
O gráfico "Gasto por mês" do Painel era um `BarChart` do `fl_chart`, com um rótulo por mês e barras de largura fixa. Com "Todo o histórico" (30 meses, de julho de 2024 a dezembro de 2026), os rótulos dos meses sobrepunham-se ("ago.set.out."), as barras colavam-se, o ano ("'24") ficava cortado com a letra grande e os valores só apareciam num tooltip, ao tocar. Para quem tem dislexia, a leitura fica confusa.

## Decisão
- **D1** — A secção "Gasto por mês" do Painel passa a ser uma lista, com uma linha por mês. O gráfico de barras verticais sai.
- **D2** — A ordem é do mais recente para o mais antigo: o mês atual fica no topo.
- **D3** — O mês escreve-se por extenso, com o ano e sem abreviaturas nem pontos, com `DateFormat('MMMM y', 'pt_PT')` (o antigo `_mesLongo`). Por exemplo, "dezembro 2026".
- **D4** — Cada linha tem:
  - o mês à esquerda;
  - o valor à direita (`formatarCent`, negrito `w600`, algarismos tabulares);
  - por baixo, uma barra horizontal proporcional ao maior mês, como nas categorias: `LinearProgressIndicator` com `minHeight: 8`, cor `colorScheme.secondary` (a cor das barras antigas) e fundo `CoresCabaz.of(context).pista`.

  Os meses sem compras mostram "0,00 €" e a barra vazia. O texto pode passar a duas linhas com a letra grande, mas não encolhe nem é cortado.
- **D5** — Mostram-se no máximo os 12 meses mais recentes. Se houver mais, aparece por baixo um botão de texto que alterna entre os dois estados:
  - "Ver os N meses" (N = total), que mostra todos;
  - "Ver só os últimos 12", que volta ao estado inicial.

  É estado local do widget (`StatefulWidget`), sem provider. Com 12 meses ou menos, não há botão.
- **D6** — Acessibilidade:
  - cada linha é um só nó de semântica, com o rótulo "dezembro 2026: 312,40 €" (`Semantics(label: ..., excludeSemantics: true)`), e não é tocável;
  - o botão é um `TextButton`, com área de toque ≥ 48 px (a do Material);
  - o `Semantics` global com todos os meses sai.
- **D7** — O nome `GraficoMeses` e o ficheiro mantêm-se, para o `painel_page.dart` não mudar. Só o comentário `///` da classe foi atualizado. O ficheiro deixa de importar o `fl_chart`.

## Alternativa recusada
**Opção A: barras verticais arrumadas** — manter o `BarChart`, com menos rótulos (por trimestre ou ano), barras mais largas e os valores escritos por cima. Menos mudança, mas continuaria a ser um gráfico de leitura difícil para quem tem dislexia, e com 30 meses os valores por cima voltariam a sobrepor-se. O utilizador escolheu a opção B (lista), que se lê linha a linha.
