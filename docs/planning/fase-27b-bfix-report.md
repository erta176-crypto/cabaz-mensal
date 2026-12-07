# Fase 27b · Bloco B-fix · Relatório

## 0. Commit base
```
$ git rev-parse HEAD
97d7037553038b365b31fec4dab21311a7951d12
$ git status --porcelain
(vazio — working tree limpo)
```
Branch: `main`. O plano indica `533808f` como commit base; o HEAD real é `97d7037` (presumo que seja o commit que acrescentou o B-fix a este plano). O working tree estava limpo, por isso não parei.

## 1. Ficheiros alterados
- `lib/features/historico/historico_page.dart` — o `BoxDecoration` do `DecoratedSliver` ganha `border: Border.all(color: Cores.contornoCartaoEscuro)` no escuro e `null` no claro.
- `lib/features/painel/painel_page.dart` — o `RoundedRectangleBorder` da função `cartao` de `_kpis` ganha `side` no escuro e `BorderSide.none` no claro; o raio `raioKpi` não mudou.
- `test/historico_page_test.dart` — `abrir` ganha `Brightness brilho = Brightness.light`; dois testes novos (escuro com contorno, claro sem contorno).
- `test/painel_page_test.dart` — o mesmo parâmetro e dois testes novos para os cartões KPI.
- `docs/decisions/0024-contraste-modo-escuro.md` — alínea na "Decisão" para os dois sítios que não passam pelo `cardTheme` e linha nos "Testes".
- `docs/planning/fase-27b.md` — bloco B-fix marcado.
- novo `docs/planning/fase-27b-bfix-report.md` — este relatório.

Só os 6 ficheiros da lista mudaram (mais o relatório). `lib/core/tema.dart` não mudou.

## 2. Comandos executados (saída real)
### Antes da alteração (vermelho)
```
$ flutter test --reporter expanded test/historico_page_test.dart test/painel_page_test.dart
Expected: Border:<Border.all(BorderSide(color: Color(alpha: 1.0000, red: 0.2902, green: 0.3294,
Actual: <null>
00:03 +0 -1: .../test/historico_page_test.dart: no escuro, os grupos por mês têm contorno (0024) [E]
Expected: BorderSide:<BorderSide(color: Color(alpha: 1.0000, red: 0.2902, green: 0.3294, blue:
Actual: BorderSide:<BorderSide(width: 0.0, style: none)>
00:03 +0 -2: .../test/painel_page_test.dart: no escuro, os cartões KPI têm contorno (0024) [E]
...
00:35 +50 -2: Some tests failed.
```

### Depois da alteração (verde)
```
$ flutter test --reporter compact test/historico_page_test.dart test/painel_page_test.dart
...
00:38 +52: All tests passed!
```
```
$ dart format --set-exit-if-changed lib test
Formatted 176 files (0 changed) in 1.21 seconds.
```
```
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 38.8s)
```
```
$ flutter test --reporter compact
...
02:36 +842 ~1: 1 skipped test.
02:36 +842 ~1: All other tests passed!
```
(A suite completa foi filtrada com `| Select-Object -Last 6`; 842 passaram e 1 foi saltado, sem falhas.)
```
$ graphify update .
  AST extraction: 7/7 uncached files (100%)
[graphify watch] Rebuilt: 3610 nodes, 5183 edges, 186 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated.
```

## 3. Critérios de aceitação
- **Os dois testes do escuro falhavam antes e passam depois** — cumprido: Histórico com `border` `null` e Painel com `BorderSide.none` antes; depois, contorno com `Cores.contornoCartaoEscuro`.
- **No claro, nada muda** — cumprido: os testes que já existiam passam sem alterações; os testes novos confirmam `null` (Histórico) e `BorderSide.none` (Painel) no claro.
- **Só os 6 ficheiros da lista mudaram** — cumprido (`git status`: os 6 ficheiros; `tema.dart` intacto).
- **Os três comandos passam sem avisos** — cumprido (format 0 alterados, analyze sem issues, suite verde).

## 4. Limitações, dúvidas e desvios
- **Commit base**: o plano diz `533808f` e o HEAD real era `97d7037`. Não parei porque o working tree estava limpo e o plano estava no repositório; fica registado.
- **Verificação visual**: não feita (Chrome/telemóvel é o bloco C). Esta validação é de testes de widget.
- **Só estes dois sítios**: o contorno continua a não cobrir `dialogTheme` nem `inputDecorationTheme` (ficou registado no relatório do bloco B); não foi tocado aqui.

## 5. Bugs encontrados fora do âmbito
- Nos testes de widget continua a aparecer o aviso do drift "you've created the database class BaseLocal multiple times" (ruído de teste pré-existente, não falha nenhum teste). Não foi corrigido.
