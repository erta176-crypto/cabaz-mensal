# Fase 27 · Bloco A · Relatório

## 0. Commit base
```
$ git rev-parse HEAD
07a55587b2ee529f6f98919de19b4dacabecafec
$ git status --porcelain
(vazio — working tree limpo)
```
Branch: `main`.

## 1. Ficheiros alterados
- novo `lib/features/historico/analise_talao.dart` — lógica pura da análise (D1 a D5).
- novo `test/analise_talao_test.dart` — 17 testes (D1 a D5 e contagens).
- novo `docs/decisions/0023-analise-do-talao.md` — D1 a D10 e respostas Q1 a Q5.
- `docs/architecture/mapa.md` — uma linha para o ficheiro novo, no ponto da pasta `historico`.
- novo `docs/planning/fase-27-a-report.md` — este relatório (secção 7 do plano).

Nenhum ficheiro fora da lista do bloco A. Nenhum ficheiro partilhado da lista do `AGENTS.md` foi tocado.

## 2. Comandos executados (saída real)
```
$ dart format --set-exit-if-changed lib test
Formatted 176 files (0 changed) in 1.20 seconds.
```
```
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 195.0s)
```
```
$ flutter test --reporter compact
...
02:52 +824 ~1: 1 skipped test.
02:52 +824 ~1: All other tests passed!
```
(A suite completa foi filtrada com `| Select-Object -Last 30`; a linha final é a saída real: 824 testes passaram e 1 foi saltado, sem falhas.)

Só os testes novos:
```
$ flutter test --reporter compact test/analise_talao_test.dart
...
00:12 +17: contagens comBase, bons e caros
00:12 +17: All tests passed!
```
```
$ graphify update .
Re-extracting code files in . (no LLM needed)...
  AST extraction: 5/5 uncached files (100%)
[graphify watch] Rebuilt: 3583 nodes, 5145 edges, 185 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated.
```

## 3. Critérios de aceitação
- **Todos os testes novos passam** — cumprido (17/17).
- **Nenhum teste existente mudou** — cumprido: `git status` só mostra o teste novo; o `dart format` só alterou os dois ficheiros novos.
- **O ficheiro não importa `package:flutter`** — cumprido: importa só `domain/estatisticas.dart`, `domain/medida.dart`, `domain/modelos.dart` e `../comparar/comparar_logica.dart` (todos puros).
- **Os três comandos passam sem avisos** — cumprido (format 0 alterados, analyze sem issues, testes todos verdes).

## 4. Limitações, dúvidas e desvios
- **`AnaliseCompra` usa `List<AnaliseLinha> linhas`**, na mesma ordem das linhas recebidas, em vez de `Map<LinhaCompra, AnaliseLinha>`: a `LinhaCompra` não tem `==`/`hashCode` e o plano proíbe acrescentá-los. Era a alternativa prevista no plano.
- **Artigo fora do mapa `artigos`** devolve `semBase`. O plano só nomeia linha sem `artigoId`/`precoUnitCent` e artigo `kg` sem `pesoG`; sem o artigo não há como determinar a escala nem as embalagens, por isso tratei-o como `semBase`.
- **Referência a 0 cêntimos**: a percentagem fica `null` para evitar divisão por zero. Só acontece com um mínimo degenerado (preços reais são positivos).
- **"Registo apagado não chega"**: não é testável na lógica — `RegistoPreco` não tem campo `apagado_em` e o `registosPrecoProvider` já os exclui. Os testes confirmam apenas que a lógica usa os registos que recebe.
- **Sem rede / UI**: este bloco não toca na UI; a ligação ao detalhe (D6 a D9) é do bloco B.
- Nenhuma dúvida sobre D1 a D10 nem sobre Q1 a Q5.

## 5. Bugs encontrados fora do âmbito
Nenhum.
