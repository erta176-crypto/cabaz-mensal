# 0024 · Contraste do modo escuro

**Estado:** aprovada a 2026-12-07 (Fase 27b, bloco B; plano em `planning/fase-27b.md`, com A em Q2). Vem da nota do portão da Fase 27 (`planning/notas.md`). A [0030](0030-toque-quente-coral-areia.md) muda os tons do escuro para quentes; os mínimos de contraste mantêm-se.

## Contexto
No modo escuro, o texto já passa o nível AAA (≥ 7:1), mas os limites quase não se veem: o cartão `1A1F27` contra o fundo `111418` dá 1,12:1, e a parte vazia das barras (`2E3642`) contra o cartão dá 1,36:1. A decisão 0016 deixou os cartões sem contorno e confia na sombra de elevação 1 para marcar o limite; no escuro a sombra é preta sobre um fundo quase preto e não se vê.

## Decisão
- **D5 · Contraste do modo escuro** (só no escuro; o claro não muda):
  - cartões com contorno de 1 px na cor `Cores.contornoCartaoEscuro = #4A5462` (2,41:1 com o fundo, 2,16:1 com o cartão). No `construirTema`, o `cardTheme` usa-o só quando o brilho é escuro; no claro continua `BorderSide.none`;
  - o mesmo contorno aplica-se aos grupos por mês do Histórico (o `BoxDecoration` do `DecoratedSliver`) e aos cartões KPI do Painel (a função `cartao` de `_kpis`), porque não passam pelo `cardTheme`;
  - pista escura nova `Cores.pistaEscura = #3A4350` (1,65:1 com o cartão), só na `pista` de `CoresCabaz.escuro`. A `Cores.contornoEscuro` não muda (continua nos divisores e no `outlineVariant`);
  - as barras continuam ≥ 3:1 sobre a pista nova: verde 5,50:1, vermelho 5,86:1, âmbar 5,48:1.

**Q2 · Onde dar mais contraste no modo escuro:** A — contorno de 1 px em todos os cartões e pista mais clara, só no tema escuro. Corrige a causa em todos os ecrãs de uma vez. Desvantagem aceite: muda o aspeto de todos os cartões no escuro. Alternativas: B, cartões mais claros (`252C36`, 1,31:1) sem contorno — ganha pouco e o texto secundário desce de 7,65 para 6,51:1; C, só no detalhe da compra — os outros cartões continuavam com o problema.

## Exceção à decisão 0016
A 0016 diz "cartões sem contorno". Esta decisão acrescenta uma exceção **só no tema escuro**: os cartões têm contorno de 1 px. O tema claro mantém a 0016 tal como está.

## Testes
`test/tema_test.dart`: no escuro, o contorno do cartão contra o fundo ≥ 2,4:1 e a pista contra o cartão ≥ 1,6:1; o teste da forma do cartão exige `BorderSide.none` no claro e o contorno de 1 px na cor nova no escuro. As barras sobre a pista continuam a ser testadas (≥ 3:1) nos dois temas. Os dois sítios que não usam o `cardTheme` têm testes próprios: `test/historico_page_test.dart` e `test/painel_page_test.dart` exigem o contorno no escuro e `null`/`BorderSide.none` no claro.
