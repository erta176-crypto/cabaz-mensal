# Fase 27b · Bloco B · Relatório

## 0. Commit base
```
$ git rev-parse HEAD
1aca0eb5d158d7b99f6eb3a7c113fb9d4df30a7d
$ git status --porcelain
(vazio — working tree limpo)
```
Branch: `main`.

## 1. Ficheiros alterados
- `lib/core/tema.dart` — `Cores.contornoCartaoEscuro` (`#4A5462`) e `Cores.pistaEscura` (`#3A4350`); `CoresCabaz.escuro.pista` passa a `pistaEscura`; `cardTheme` com contorno de 1 px só quando `brilho == Brightness.dark` (no claro, `BorderSide.none` como antes).
- `test/tema_test.dart` — o teste da forma do cartão passa a exigir `BorderSide.none` no claro e o contorno de 1 px no escuro (mudança pedida, não enfraquecimento); grupo novo "contraste do modo escuro (decisão 0024)" com dois testes (contorno ≥ 2,4:1 e pista ≥ 1,6:1).
- novo `docs/decisions/0024-contraste-modo-escuro.md` — D5, Q2 e a exceção à 0016 só no escuro.
- `docs/decisions/0016-aspeto-heroi-com-cor.md` — uma linha no fim ("No escuro, os cartões têm contorno de 1 px: ver 0024.").
- `docs/planning/fase-27b.md` — bloco B marcado.
- novo `docs/planning/fase-27b-b-report.md` — este relatório.

Nenhum ficheiro fora da lista. Os testes de widget não precisaram de alteração.

## 2. Comandos executados (saída real)
### Antes da alteração (vermelho)
Os testes novos foram escritos primeiro e correram contra o tema antigo:
```
$ flutter test --reporter expanded test/tema_test.dart
00:00 +34 -1: fundo dos ecrãs e cartões distintos (dark) [E]
Actual: BorderSide:<BorderSide(width: 0.0, style: none)>
00:00 +71 -2: contraste do modo escuro (decisão 0024) contorno do cartão contra o fundo ≥ 2,4:1 [E]
Actual: <1.137086053270761>
00:00 +71 -3: contraste do modo escuro (decisão 0024) pista contra o cartão ≥ 1,6:1 [E]
Actual: <1.357143138778081>
```
(O teste do contorno foi inicialmente escrito com uma constante literal, que passava sem tocar no tema; passou a ler a cor real do `cardTheme` antes de se correr esta passagem.)

### Depois da alteração (verde)
```
$ flutter test --reporter expanded test/tema_test.dart
00:01 +78: All tests passed!
```
```
$ dart format --set-exit-if-changed lib test
Formatted 176 files (1 changed) in 1.26 seconds.     <- primeira passagem: formatou test/tema_test.dart
$ dart format --set-exit-if-changed lib test
Formatted 176 files (0 changed) in 2.05 seconds.     <- verificação final
```
```
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 102.2s)
```
```
$ flutter test --reporter compact
...
04:17 +838 ~1: 1 skipped test.
04:17 +838 ~1: All other tests passed!
```
(A suite completa foi filtrada com `| Select-Object -Last 8`; a linha final é a saída real: 838 passaram e 1 foi saltado, sem falhas.)
```
$ graphify update .
[graphify watch] Rebuilt: 3608 nodes, 5181 edges, 184 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated.
```

Contrastes calculados com a fórmula WCAG (script Dart em `%TEMP%`, com as cores do código):
```
contorno do cartão / fundo escuro: 2.41:1
contorno do cartão / cartão escuro: 2.16:1
pista escura / cartão escuro: 1.65:1
pista escura / fundo escuro: 1.85:1
cartão escuro / fundo escuro (antes): 1.12:1
pista antiga / cartão escuro (antes): 1.36:1
verde escuro / pista escura: 5.50:1
âmbar escuro / pista escura: 5.48:1
vermelho escuro / pista escura: 5.86:1
```

## 3. Critérios de aceitação
- **Os contrastes da D5 nos testes** — cumprido: contorno/fundo 2,41:1 ≥ 2,4 e pista/cartão 1,65:1 ≥ 1,6 (testes `contraste do modo escuro (decisão 0024)`); barras sobre a pista continuam ≥ 3:1 nos dois temas (teste existente, passa).
- **O claro sem mudanças** — cumprido: `Cores.pista` e `contornoEscuro` não mudaram, o `cardTheme` do claro mantém `BorderSide.none`, e todos os testes do claro passam sem alteração (o único teste alterado da forma do cartão tem agora a exigência de claro igual à anterior).
- **Os três comandos passam sem avisos** — cumprido (format 0 alterados na verificação final, analyze sem issues, suite verde).

## 4. Limitações, dúvidas e desvios
- **Sem mudança de ecrã**: a verificação visual em Chrome (modo escuro, Painel, Histórico, detalhe, Lista) é do bloco C (revisor e utilizador). Esta validação é só de contraste calculado e de testes.
- **Margem apertada**: o contorno dá 2,41:1 contra o fundo, a 0,01 do mínimo do teste (2,4). Está dentro do plano, mas não tem folga.
- **Diálogos e campos não levam contorno**: o `dialogTheme` e o `inputDecorationTheme` usam a mesma `superfícieCartao` mas não passam pelo `cardTheme`. O plano só pede contorno nos cartões; no escuro, os diálogos continuam sem contorno. Fica registado para decidir depois.
- **Pista só no escuro**: a `pista` do claro (`Cores.pista`) não mudou, como pede o plano. Os usos da pista são os de sempre (`grafico_meses`, `detalhe_compra`, `graficos_painel`, `orcamento_cartao`); nenhum teste de widget comparou a cor da pista no escuro, por isso não foi preciso parar.
- **Fins de linha**: o Git avisa "LF will be replaced by CRLF" nos ficheiros alterados; o `git diff --stat` mostra só as linhas previstas (4 ficheiros, 41 inserções e 4 remoções), por isso não houve reescrita do ficheiro inteiro.

## 5. Bugs encontrados fora do âmbito
- Nenhum novo. O teste do contorno tinha inicialmente uma constante literal que o tornava tautológico; foi corrigido antes do registo final (não chegou ao código).
