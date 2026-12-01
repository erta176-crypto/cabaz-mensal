# Fase 20 · bloco A · Relatório

## 0. Commit base

Antes de alterar qualquer ficheiro:

```
$ git rev-parse HEAD
dc65622d0ef991be890533529db56cd9d12c140f

$ git status --porcelain
(sem saída — working tree limpo)
```

## 1. Ficheiros alterados

- `lib/features/estatisticas/grafico_meses.dart` — reescrito: `GraficoMeses` passa a `StatefulWidget` com lista de meses (D1 a D7); saem `fl_chart`, `_mesCurto`, `_ano`, `BarChart` e o tooltip; entra a lista com barras horizontais, a semântica por linha e o botão de 12/todos.
- `test/graficos_test.dart` — o teste da linha 154 deu lugar a um `group('GraficoMeses', ...)` com cinco testes (ordem/texto, semântica, mais de 12 meses, exatamente 12, letra grande a 320 px).
- `docs/decisions/0021-gasto-por-mes-em-lista.md` — novo, D1 a D7, contexto e alternativa recusada (opção A).
- `docs/architecture/mapa.md:58` — linha do `GraficoMeses` atualizada para "lista dos meses com barras horizontais, decisão 0021".
- `docs/planning/fase-20.md` — bloco A marcado e linha de estado.
- `docs/ESTADO.md` — "Fase atual" com o bloco A feito e o portão a seguir.

Todos dentro da secção 2 do plano. Nenhum ficheiro fora dela foi alterado. `git diff --stat` não mostra `painel_page.dart` (nem `graficos_painel.dart`, `grafico_historico.dart`, `tema.dart`, `pubspec.yaml`).

## 2. Comandos executados e saída real

```
$ dart format --set-exit-if-changed lib test
Formatted 173 files (0 changed) in 1.29 seconds.
EXIT=0
```

(na primeira passagem o `dart format` arrumou o `test/graficos_test.dart`; a segunda passagem, colada acima, já não altera nada.)

```
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 144.8s)
EXIT=0
```

```
$ flutter test --reporter compact
03:05 +775 ~1: 1 skipped test.
03:05 +775 ~1: All other tests passed!
EXIT=0
```

Os cinco testes novos correram e passaram (extrato do log):

```
test/graficos_test.dart: GraficoMeses lista do mais recente para o mais antigo, sem BarChart
test/graficos_test.dart: GraficoMeses cada linha é um nó de semântica com mês e valor
test/graficos_test.dart: GraficoMeses mais de 12 meses: mostra 12 e o botão alterna
test/graficos_test.dart: GraficoMeses exatamente 12 meses: sem botão
test/graficos_test.dart: GraficoMeses letra grande num ecrã estreito não rebenta
```

```
$ graphify update .
Re-extracting code files in . (no LLM needed)...
  AST extraction: 5/5 uncached files (100%)
[graphify watch] Rebuilt: 3503 nodes, 5031 edges, 190 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated.
```

## 3. Critérios de aceitação

1. **Cumprido.** O `grafico_meses.dart` não importa `package:fl_chart` e não tem `BarChart`, `FittedBox`, `withClampedTextScaling`, `maxLines` nem `overflow`.
2. **Cumprido.** Os meses aparecem do mais recente para o mais antigo, por extenso e com o ano (`DateFormat('MMMM y', 'pt_PT')`), valor à direita e barra por baixo.
3. **Cumprido.** Com mais de 12 meses mostram-se 12 (`_todos == false`) e o botão alterna "Ver os N meses" ↔ "Ver só os últimos 12"; com 12 ou menos não há botão.
4. **Cumprido.** Cada linha é um só nó de semântica `"mês ano: valor"` (`Semantics(label: ..., excludeSemantics: true)`); o `Semantics` global saiu.
5. **Cumprido.** A 320 px de largura e letra a 200 % (teste dedicado) não há exceções de layout (`takeException` nulo).
6. **Cumprido.** O `painel_page.dart` não foi alterado (`git diff --stat` não o mostra).
7. **Cumprido.** Os testes de T3 existem e passam; nenhum outro teste foi apagado, saltado nem enfraquecido (775 passam, 1 salta — o salto já existia e é dos testes reais).
8. **Cumprido.** `dart format` (0 alterações), `flutter analyze` (sem avisos) e `flutter test` passam.
9. **Cumprido.** Existem a decisão 0021 e a linha nova no `mapa.md`; o `ESTADO.md` e o `fase-20.md` estão atualizados.

## 4. Limitações, dúvidas e desvios

- **Desvio no teste de mais de 12 meses (T3).** O plano dizia, para 14 meses de janeiro de 2025 a fevereiro de 2026, que de início apareciam 12 linhas com "fevereiro 2025 sim" e "janeiro 2025 não". Pela D5 e pela aritmética, os 12 meses mais recentes de 14 são de março de 2025 a fevereiro de 2026, por isso o par correto é "março 2025 sim" e tanto "fevereiro 2025" como "janeiro 2025" não. O teste foi escrito com "março 2025 sim" e as duas ausências; mantém o espírito do T3 (12 visíveis, botão alterna e os mais antigos aparecem depois). Não alterei a aplicação para forçar a leitura literal do plano, que contrariaria a D5.
- **Semântica de linhas.** A D6 pede exatamente `Semantics(label: ...)` por linha, e é o que está: o botão é um `TextButton` do Material (≥ 48 px) e não há um `Semantics` a agregar os meses.
- **`graphify`.** O `graphify-out/` fica fora do git; a atualização correu como pedido. A decisão 0021 e o `mapa.md` estão em `docs/`, que o grafo exclui (decisão 0004).

## 5. Bugs fora do âmbito

Nenhum encontrado. Não alterei nada fora da secção 2.
