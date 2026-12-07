# Fase 27b · Bloco A · Relatório

## 0. Commit base
```
$ git rev-parse HEAD
fbfa4c6be8d12ef9eff67bf6549e25ebcf2b1f69
$ git status --porcelain
(vazio — working tree limpo)
```
Branch: `main`.

## 1. Ficheiros alterados
- `lib/features/historico/analise_talao.dart` — `AnaliseLinha.comDesconto` e o preço pago da D1 (ao peso, por unidade e com medida); a base da D2 não mudou.
- `test/analise_talao_test.dart` — o caso do tomate e mais três casos de desconto; o `_linha` de teste ganhou `quantidade`, `descontoCent` e `pagoCent` opcionais (por omissão como antes). Nenhum teste antigo mudou.
- `lib/features/historico/detalhe_compra.dart` — só os textos da D4 (bom, perto e caro com "com desconto").
- `test/detalhe_compra_test.dart` — teste novo da linha com desconto.
- `docs/decisions/0023-analise-do-talao.md` — secção nova "Alteração da Fase 27b" (D1 a D4 e Q1).
- `docs/planning/fase-27b.md` — bloco A marcado.
- novo `docs/planning/fase-27b-a-report.md` — este relatório (secção 6 do plano).

Nenhum ficheiro fora da lista.

## 2. Comandos executados (saída real)
### O teste do tomate antes da alteração (falha)
```
$ flutter test --reporter compact test/analise_talao_test.dart --plain-name "o tomate do portão"
...
00:32 +0: D1b · desconto: compara o preço pago o tomate do portão: 2,49 € com 0,70 € de desconto fica bom
00:32 +0 -1: D1b · desconto: compara o preço pago o tomate do portão: 2,49 € com 0,70 € de desconto fica bom [E]
  Expected: EstadoPreco:<EstadoPreco.bom>
    Actual: EstadoPreco:<EstadoPreco.caro>

  package:matcher                                     expect
  package:flutter_test/src/widget_tester.dart 473:18  expect
  test\analise_talao_test.dart 320:7                  main.<fn>.<fn>

To run this test again: C:\flutter\bin\cache\dart-sdk\bin\dart.exe test C:/Users/erta1/AndroidStudioProjects/cabaz-mensal/cabaz-mensal/test/analise_talao_test.dart -p vm --plain-name "D1b · desconto: compara o preço pago o tomate do portão: 2,49 € com 0,70 € de desconto fica bom"

00:32 +0 -1: Some tests failed.
```
(Nesta primeira passagem o teste já comparava o pago: esperava `bom` e recebia `caro` com o preço de etiqueta; a asserção de `comDesconto` foi acrescentada com a implementação, porque o campo ainda não existia.)

### Depois da alteração
```
$ flutter test --reporter compact test/analise_talao_test.dart test/detalhe_compra_test.dart
...
00:28 +30: All tests passed!
```
```
$ dart format --set-exit-if-changed lib test
Formatted 176 files (0 changed) in 1.82 seconds.
```
```
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 194.7s)
```
```
$ flutter test --reporter compact
...
03:41 +836 ~1: 1 skipped test.
03:41 +836 ~1: All other tests passed!
```
(A suite completa foi filtrada com `| Select-Object -Last 12`; a linha final é a saída real: 836 passaram e 1 foi saltado, sem falhas.)
```
$ graphify update .
Re-extracting code files in . (no LLM needed)...
  AST extraction: 8/8 uncached files (100%)
[graphify watch] Rebuilt: 3606 nodes, 5179 edges, 185 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated.
```

## 3. Critérios de aceitação
- **O teste do tomate falhava antes e passa depois** — cumprido: antes dava `caro` (preço de etiqueta); depois dá `bom` com `precoEscalaCent` 358 e `comDesconto` verdadeiro.
- **Os testes antigos não mudaram** — cumprido: os testes de `analise_talao_test.dart` ficaram intactos (só o helper ganhou parâmetros opcionais com os valores anteriores) e o teste antigo do detalhe não mudou.
- **Os três comandos passam sem avisos** — cumprido (format 0 alterados, analyze sem issues, testes verdes).

## 4. Limitações, dúvidas e desvios
- Na primeira passagem, o teste do tomate não podia referir `comDesconto` (campo ainda inexistente); a falha registada é a de estado (`bom` esperado, `caro` obtido), não um erro de compilação. A asserção de `comDesconto` entrou com a implementação.
- **D1 nos artigos ao peso**: usa `pagoCent` e `pesoG > 0`; com `pesoG` igual a 0 cai no preço de etiqueta e não conta como desconto, como pede o plano. Não há caso de `pesoG` nulo num artigo `kg` — continua `semBase`.
- **Medida da linha**: continua a ser decidida pelo preço de etiqueta (a embalagem é a mesma); só o valor comparado passa a ser o pago.
- **Base (D2)**: os registos não mudaram; linhas com desconto ficam ligeiramente favorecidas face às compras antigas, como assumido em Q1.

## 5. Bugs encontrados fora do âmbito
- Nos testes de widget continua a aparecer o aviso do drift "you've created the database class BaseLocal multiple times" (de `linhasCompraProvider` ouvir `estadoSyncProvider` e de cada `ProviderScope` de teste abrir uma instância). Ruído de teste pré-existente, não falha nenhum teste; não foi corrigido (fora do âmbito).
