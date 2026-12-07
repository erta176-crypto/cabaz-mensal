# Fase 27 · Bloco B · Relatório

## 0. Commit base
```
$ git rev-parse HEAD
3d3f976d9f181a116ca6f847a677c778e9bcf2ae
$ git status --porcelain
(vazio — working tree limpo)
```
Branch: `main`.

## 1. Ficheiros alterados
- `lib/features/historico/detalhe_compra.dart` — `DetalheCompra` passa a `ConsumerStatefulWidget`; resumo (D7), marcas por linha (D6) e filtro "Mostrar" (D8); a ligação aos `registosPrecoProvider` fica na mesma classe, sem providers novos (D9/D10).
- `test/detalhe_compra_test.dart` — o teste antigo mantém-se (só ganhou o `overrideWith` do `registosPrecoProvider`, dependência nova) e entraram 6 testes novos.
- `docs/planning/fase-27.md` — blocos A e B marcados como feitos.
- `docs/ESTADO.md` — fase atual e "Próximo" atualizados.
- novo `docs/planning/fase-27-b-report.md` — este relatório (secção 7 do plano).

Nenhum ficheiro fora da lista. `providers.dart`, repositórios, base local, entidades e migrações não mudaram.

## 2. Comandos executados (saída real)
```
$ dart format --set-exit-if-changed lib test
Formatted 176 files (0 changed) in 1.15 seconds.
```
```
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 15.5s)
```
```
$ flutter test --reporter compact test/detalhe_compra_test.dart
...
00:17 +7: All tests passed!
```
```
$ flutter test --reporter compact
...
02:56 +830 ~1: 1 skipped test.
02:56 +830 ~1: All other tests passed!
```
(A suite completa foi filtrada com `| Select-Object -Last 15`; a linha final é a saída real: 830 passaram e 1 foi saltado, sem falhas.)
```
$ graphify update .
Re-extracting code files in . (no LLM needed)...
  AST extraction: 5/5 uncached files (100%)
[graphify watch] Rebuilt: 3604 nodes, 5178 edges, 179 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated.
```
Contrastes medidos com um script Dart (WCAG, cêntimos de cor do tema):
```
ok claro sobre o fundo: 4.70:1
ok claro sobre o cartão: 4.96:1
error claro sobre o fundo: 5.30:1
ok escuro sobre o fundo: 10.15:1
error escuro sobre o fundo: 10.82:1
barra ok clara sobre a pista: 4.17:1
barra ok escura sobre a pista: 6.70:1
```

## 3. Critérios de aceitação
- **Os testes antigos do detalhe continuam verdes sem serem enfraquecidos** — cumprido: as asserções do teste antigo são as mesmas; só se acrescentou o `overrideWith` do `registosPrecoProvider` (nova dependência) e o `_Estatisticas` recebe as linhas por construtor.
- **Os novos passam** — cumprido (7/7 no ficheiro; 830 na suite).
- **Os três comandos passam sem avisos** — cumprido (format 0 alterados, analyze sem issues, testes verdes).
- **Nenhum ficheiro fora da lista** — cumprido (o relatório é exigido pela secção 7).

## 4. Limitações, dúvidas e desvios
- **"Todos (N)"**: o plano define `M`, `B` e `C` mas não `N`. Usei `N` = número total de linhas, porque "Todos" continua a mostrar também as linhas sem base (que não levam etiqueta). As opções "Bom preço (B)" e "Mais caro (C)" usam as contagens do resumo.
- **Guarda extra nos artigos**: a análise só corre quando `artigosProvider` também já tem valor, além de todos os `registosPrecoProvider`. Sem isto, enquanto os artigos carregassem a análise daria tudo `semBase` e o resumo apareceria errado; a D9 só nomeia os registos.
- **Filtro**: `DropdownButton` dentro de um `Wrap` (em vez de `Row`) para não transbordar com letra grande a 360 px; a altura de toque é a de omissão do Material (48 px).
- **Loja da referência apagada**: o texto fica "... mais baixo: X noutra loja a <data>", lendo "noutra loja" como substituto de "no <loja>".
- **Vista no chrome e compras reais**: não feitas; são o bloco C (revisão e portão). O teste de widget cobre tema escuro a 900 px e claro a 500 px.

## 5. Bugs encontrados fora do âmbito
- Nos testes de widget aparece o aviso do drift "you've created the database class BaseLocal multiple times". Vem de `linhasCompraProvider` ouvir `estadoSyncProvider` (que abre a base local) e de cada `ProviderScope` de teste abrir uma instância nova; é ruído de teste pré-existente, não uma regressão deste bloco e não falha nenhum teste. Não foi corrigido (fora do âmbito).
