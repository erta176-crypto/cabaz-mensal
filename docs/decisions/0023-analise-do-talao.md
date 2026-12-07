# 0023 · Análise do talão no detalhe da compra

**Estado:** aprovada a 2026-12-07 (Fase 27; plano em `planning/fase-27.md`, com A em Q1 a Q5). Vem do roteiro das ideias inspiradas na SuperSave (ideia 1).

## Contexto
No detalhe de uma compra, as linhas mostram o preço pago mas não dizem se foi bom. A app já guarda os `registos_preco` por artigo e loja; faltava comparar cada linha com os preços do mesmo artigo nos meses anteriores, sem misturar escalas (decisão 0018) e sem mexer no servidor.

## Decisão
- **D1 · Base de uma linha.** Para uma linha do artigo *a* numa compra do dia *d*: os registos de preço de *a*, não apagados, de qualquer loja e qualquer origem, com dia de calendário em `[d − 183 dias, d)`. O dia *d* fica de fora, por isso a própria compra (e outras do mesmo dia) nunca contam. Os dias comparam-se em UTC (`DateTime.utc(ano, mês, dia)`), como no Comparar (bug da Fase 23). Os registos dos talões eliminados contam (não há `compra_id`; é a regra do Ver artigo).
- **D2 · Escala (nunca se misturam escalas; decisão 0018).**
  - Artigo `kg`: a linha precisa de `pesoG` e `precoUnitCent` (já é €/kg); a base são os `precoCent` dos registos (€/kg). Escala `kg`.
  - Artigo `un`: a linha precisa de `precoUnitCent`. A medida da linha é `medidaDoRegisto` de um `RegistoPreco` montado com a loja da compra, `texto = linha.textoOriginal` e `precoCent = linha.precoUnitCent`.
    - Com medida do tipo g ou ml: preço da linha e de cada registo em `precoPorMilCent`; a base fica só com os registos com medida do mesmo tipo. Escala `kg` (g) ou `litro` (ml).
    - Sem medida: a base fica só com os registos sem medida. Escala `unidade`.
  - Linha sem `artigoId`, sem `precoUnitCent`, ou artigo `kg` sem `pesoG`: estado `semBase`. Artigo fora do mapa de artigos: também `semBase` (não está identificado).
- **D3 · Mínimo.** A base precisa de ≥ 2 registos depois da D2. Com menos, estado `semBase`: a linha não leva etiqueta nem barra (nunca "Bom preço").
- **D4 · Referência** (Q1). É o preço mais baixo da base na escala. Em empate, o registo mais recente (o último com esse preço na ordem de `observarRegistos`). A referência guarda preço, loja e data, para o texto.
- **D5 · Estado** (Q2), com `p` = preço da linha na escala e `r` = referência:
  - `bom`: `p ≤ r`;
  - `perto`: `p > r` e `p × 100 ≤ r × 105` (até 5 % acima, em inteiros);
  - `caro`: `p × 100 > r × 105`;
  - percentagem `N = ((p − r) × 100 / r).round()` (inteiro), só em `perto` e `caro`.
- **D6 · Textos de cada linha** (formatos de `lib/core/formatos.dart`):
  - `bom`: ícone `Icons.check_circle`, cor `CoresCabaz.ok`, "Bom preço · o mais baixo em 6 meses";
  - `perto`: ícone `Icons.trending_flat`, cor `onSurfaceVariant`, "Perto do mais baixo (+N %)";
  - `caro`: ícone `Icons.arrow_upward`, cor `colorScheme.error`, "Mais caro +N % · mais baixo: <preço> no <loja> a <data>". O preço vai na escala: `formatarCent` (unidade), "X €/kg" (`kg` de artigo ao peso: `formatarPorMedida(r, TipoMedida.g)`) ou `formatarPorMedida` (litro e kg de embalagem). Loja eliminada: "noutra loja";
  - `semBase`: nada;
  - barra vertical de 4 px à esquerda só em `bom` (cor `ok`) e `caro` (cor `error`). A cor nunca é a única marca: há sempre ícone e texto.
- **D7 · Resumo** (cartão no topo, por baixo do total; Q5):
  - `M` = linhas com estado ≠ `semBase`; `B` = `bom`; `C` = `caro`;
  - `M ≥ 1`: "Bom preço em B de M artigos", com uma barra de progresso B/M (só visual: o texto já diz tudo) e, se `C ≥ 1`, "Mais caro em C";
  - `M = 0`: "Ainda sem preços anteriores para comparar.";
  - "Poupaste X em descontos" quando `compra.poupancaCent > 0` (substitui "Poupança: X").
- **D8 · Filtro "Mostrar"** (Q3): só aparece com `M ≥ 1`. Opções "Todos (N)", "Bom preço (B)", "Mais caro (C)". Por omissão "Todos". A ordem das linhas continua alfabética. A "Soma das linhas" conta sempre todas as linhas, com qualquer filtro.
- **D9 · Sem rede.** As linhas já precisam de rede (sem mudança). Os registos vêm da cache. Enquanto algum `registosPrecoProvider` ainda não tem valor, as linhas aparecem sem análise e o resumo não aparece (sem indicador extra).
- **D10 · O que não muda:** servidor, repositórios, `providers.dart`, cache, sincronização, cópia JSON, Comparar, Ver artigo. A lógica é pura (sem Flutter nem rede) e reutiliza `medidaDoRegisto`, `precoPorMilCent` e `Escala`.

## Perguntas respondidas (2026-12-07: A em todas)
- **Q1 · Contra que preço se compara?** A — o mais baixo dos 6 meses anteriores, em qualquer loja. É a base mais fácil de dizer por extenso; com os números de 2026-12-06, 390 de 488 linhas (80 %) ficam "Bom preço". Alternativas: B, o último preço (diz se subiu ou desceu, não se foi bom); C, a média (suaviza promoções, mas é mais difícil de explicar numa linha).
- **Q2 · A partir de quanto é "Mais caro"?** A — mais de 5 % acima do mais baixo, com "Perto do mais baixo" entre 0 e 5 % (69 caros e 29 perto nas 488 linhas). Alternativa B, qualquer cêntimo acima (98 linhas, muitos avisos por 1 ou 2 cêntimos).
- **Q3 · Filtro das linhas.** A — menu "Mostrar" (Todos / Bom preço / Mais caro), como os filtros que já existem. Alternativa B, sem filtro (num talão de 30 linhas é preciso rolar).
- **Q4 · Janela.** A — 6 meses (183 dias), como os preços "antigos" do Comparar (decisão 0020, Q3). Alternativa B, 12 meses (mais linhas com base, mas compara com preços de antes da inflação recente).
- **Q5 · Resumo da compra.** A — "Bom preço em B de M artigos" com barra. Alternativa B, "Pontuação 80 %" (percentagem sem base explícita).

## Implementação (blocos)
O bloco A da Fase 27 cria a lógica pura em `lib/features/historico/analise_talao.dart` e os testes; o bloco B liga-a ao detalhe da compra (resumo, marcas e filtro); o bloco C é a revisão e o portão.

## Alteração da Fase 27b (2026-12-07)
No portão da Fase 27 apareceu o tomate cherry do Lidl de 06/12/2026: 1 un a 2,49 € com −0,70 € (pagos 1,79 €). A análise comparava o preço de etiqueta (4,98 €/kg) e dizia "Mais caro +11 %"; o pago (3,58 €/kg) estava abaixo do mais baixo. O utilizador escolheu a opção A de Q1: comparar o pago e dizê-lo no texto.

- **D1 · Preço da linha com desconto.** Se `linha.descontoCent > 0`, o preço que se compara é o pago por unidade, na mesma escala da D2:
  - artigo `kg` com `pesoG > 0`: `(pagoCent × 1000 / pesoG).round()` (€/kg);
  - artigo `un` com `quantidade > 0`: `pagoUnidade = (pagoCent / quantidade).round()`; com medida, `precoPorMilCent(pagoUnidade, medida)`; sem medida, `pagoUnidade`;
  - noutro caso (sem `pesoG`, sem `quantidade` ou 0): fica o preço de etiqueta, como antes, e a linha não conta como "com desconto".
- **D2 · A base não muda:** os registos de preço (preço de etiqueta) dos 183 dias anteriores. O desconto só mexe no preço da própria linha.
- **D3 · Estado e percentagem:** as regras da D5, aplicadas ao preço da D1.
- **D4 · Textos** (só quando a linha conta como "com desconto"):
  - `bom`: "Bom preço com desconto · o mais baixo em 6 meses";
  - `perto`: "Perto do mais baixo com desconto (+N %)";
  - `caro`: "Mais caro +N % com desconto · mais baixo: <preço> no <loja> a <data>";
  - sem desconto, os textos ficam como estão.

**Q1 · Desconto e "Mais caro":** A — comparar o preço pago e dizer "com desconto" (D1 a D4). Diz se se pagou bem, que é o que interessa; a base continua a ser preço de etiqueta, por isso uma linha com desconto fica um pouco favorecida face às compras antigas. Alternativa B: manter o preço de etiqueta e acrescentar "Com o desconto: 3,58 €/kg" — não muda o estado, mas a linha continua a dizer "Mais caro" e fica mais longa.
