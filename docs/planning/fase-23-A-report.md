# Fase 23 · bloco A · Relatório

## 0. Commit base

Antes de alterar qualquer ficheiro:

```
$ git rev-parse HEAD
2140f14a18db5090f86eda54c2d5b92fc02fe3a8

$ git status --porcelain
(sem saída — working tree limpo)
```

## 1. Ficheiros alterados

Todos dentro da secção 2 do plano:

- `lib/features/estatisticas/grafico_preco.dart` — `x()` passa a contar os dias em UTC (ano, mês e dia), no padrão de `importar_taloes.dart`; mais nada mudou.
- `lib/export/texto_lista.dart` — `'latic'` acrescentado à frente de `'lactic'` na entrada do 🥛; a ordem das entradas de `_emojis` não mudou.
- `lib/import/taloes/ler_pdfs.dart` — comentário da linha 1 atualizado (em 2 linhas); `lerPdfs` manda os textos só com espaços/mudanças de linha para `ilegiveis` com o motivo `'PDF sem texto (é uma imagem digitalizada)'`; o `FormatException` continua a dar `'PDF ilegível'`.
- `test/graficos_test.dart` — teste novo no `group('GraficoPreco', ...)`.
- `test/importar_ficheiros_test.dart` — linha nova no teste do emoji.
- `test/taloes/ler_pdfs_test.dart` — teste novo.
- `docs/planning/fase-23.md` — bloco A marcado e linha de estado.
- `docs/ESTADO.md` — "Fase atual": "Fase 23 · bloco A feito; a seguir a revisão (bloco B)".
- `docs/planning/notas.md` — apagados os 3 pontos resolvidos (PDF sem texto, emoji "lactic", gráfico em hora local).

Nenhum ficheiro fora da secção 2.

## 2. Comandos executados e saída real

### Falha dos 3 testes antes da correção (T2)

```
$ flutter test test/graficos_test.dart test/importar_ficheiros_test.dart test/taloes/ler_pdfs_test.dart --reporter compact
...
GraficoPreco mudança para a hora de verão: os dias contam certo
Expected: [0, 2]
  Actual: MappedListIterable<FlSpot, double>:[0.0, 1.0]
   Which: at location [1] is <1.0> instead of <2>
...
emoji por categoria (🛍️ sem correspondência)
Expected: '🥛'
  Actual: '🛍️'
...
um PDF sem texto (imagem) fica à parte com o motivo certo
Expected: [(String, String):(b.pdf, texto 2)]
  Actual: MappedListIterable<...>:[(a.pdf, \n\n), (b.pdf, texto 2)]
...
00:49 +38 -3: Some tests failed.
EXIT=1
```

Os três falharam como pedido (o do gráfico por causa do fuso `GMT Standard Time` desta máquina: `inDays` deu 1 em vez de 2).

### Depois da correção

```
$ dart format --set-exit-if-changed lib test
Formatted 173 files (0 changed) in 1.23 seconds.
EXIT=0
```

```
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 14.4s)
EXIT=0
```

```
$ flutter test test/graficos_test.dart test/importar_ficheiros_test.dart test/taloes/ler_pdfs_test.dart --reporter compact
00:09 +41: All tests passed!
EXIT=0
```

```
$ flutter test --reporter compact
03:54 +794 ~1: 1 skipped test.
03:54 +794 ~1: All other tests passed!
EXIT=0
```

```
$ graphify update .
Re-extracting code files in . (no LLM needed)...
  AST extraction: 9/9 uncached files (100%)
[graphify watch] Rebuilt: 3514 nodes, 5054 edges, 182 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated.
```

## 3. Critérios de aceitação

1. **Cumprido.** Os 3 testes novos falharam antes da correção (saída do T2 colada acima: `-3`, `Some tests failed`) e passam depois (`+41: All tests passed!`).
2. **Cumprido.** Com registos a 28/03/2026 e 30/03/2026, os pontos ficam em x = 0 e x = 2 (teste novo verde).
3. **Cumprido.** `emojiCategoria('Laticínios')` dá `'🥛'`; as outras asserções do teste do emoji (incluindo "Frutas e legumes", "Ferramentas" → 🛍️) continuam iguais e verdes.
4. **Cumprido.** Um PDF cujo texto só tem `'\n\n'` fica em `ilegiveis` com `'PDF sem texto (é uma imagem digitalizada)'`; o teste antigo de `ler_pdfs_test.dart` continua a passar sem alterações.
5. **Cumprido.** `git diff --stat` mostra só `docs/ESTADO.md`, `docs/planning/fase-23.md`, `docs/planning/notas.md`, `lib/export/texto_lista.dart`, `lib/features/estatisticas/grafico_preco.dart`, `lib/import/taloes/ler_pdfs.dart`, `test/graficos_test.dart`, `test/importar_ficheiros_test.dart` e `test/taloes/ler_pdfs_test.dart` — todos na secção 2.
6. **Cumprido.** `dart format` (0 alterações), `flutter analyze` (sem avisos) e `flutter test` (794 a passar, 1 saltado que já existia) passam.
7. **Cumprido.** O plano (A marcado), o `ESTADO.md` e o `notas.md` estão atualizados.

## 4. Limitações, dúvidas e desvios

- **Nenhum desvio.** As três correções ficaram nos ficheiros previstos, sem helpers partilhados e sem tocar em `importar_taloes.dart`, `comparar_logica.dart` ou `cores.dart`.
- **Fuso na falha do T2.** O teste do gráfico só falha antes da correção em fusos com hora de verão (aqui, `GMT Standard Time`); no CI em UTC o código antigo também passaria. O teste novo é correto em qualquer fuso, porque compara com `[0, 2]`.
- **`pdfrx` e PDFs digitalizados.** A regra `texto.trim().isEmpty` cobre texto vazio e só com espaços, como a hipótese não confirmada do plano. Não testei com um PDF real de imagem, como o plano também indicava.
- **`graphify`.** Grafo local atualizado; `docs/` está fora do grafo (decisão 0004).

## 5. Bugs fora do âmbito

Nenhum encontrado. Não corrigi nada fora da secção 2.
