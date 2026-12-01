# Fase 21 · bloco A · Relatório

## 0. Commit base

Antes de alterar qualquer ficheiro:

```
$ git rev-parse HEAD
a0c1c93ba1047863f37520fe1fb1532288d3a2df

$ git status --porcelain
(sem saída — working tree limpo)
```

## 1. Ficheiros alterados

Todos dentro da lista do bloco A:

- `lib/core/tema.dart` — `Cores.fundo` → `#FDFBF5`, `Cores.ambar` → `#A85C00`, `Cores.categoriaVerde` → `#2E9C4B` (D1, D2); comentários do `Cores` e do `fundo` a dizer creme (memória 0022); `navigationDrawerTheme` `w500` → `w700` (D5).
- `lib/features/shell/filtro_pilula.dart` — `itemBuilder` com `CheckedPopupMenuItem(checked: i == valores.indexOf(widget.valor))` (D3); mantém-se o `initialValue` e a pílula fechada.
- `lib/features/historico/historico_page.dart` — `_linhaCompra` embrulhada em `Semantics(selected: selecionada)`; `Material.shape` com contorno `primary` de 2 px e raio 8 só quando selecionada, fundo `secondaryContainer` mantido (D4).
- `test/tema_test.dart` — valores fixos novos (`tertiary` `#A85C00`; `surface`/`surfaceContainerLow` `#FDFBF5`), teste novo "sem branco puro nas superfícies do tema claro" e par `tertiary/fundo` ≥ 4,5.
- `test/filtro_pilula_test.dart` — teste novo "o menu marca a opção atual com ✓"; os dois toques do teste existente passaram a atingir o `CheckedPopupMenuItem` (a `ListTile` do item mudou de largura com o ✓, e o `tap` no `Text` dava um aviso de "would not hit test").
- `test/historico_page_test.dart` — teste novo "a 1000 px a compra aberta tem contorno e é selecionada".
- `docs/decisions/0022-leitura-confortavel.md` — novo, D1 a D9, contexto e alternativas Q1 B / Q2 B.
- `docs/planning/fase-21.md` — bloco A marcado e linha de estado.
- `docs/ESTADO.md` — "Fase atual: Fase 21 · bloco A feito; a seguir B1".

Nenhum ficheiro fora da lista do bloco A. `git diff --stat` do `tema.dart` toca só nas 3 constantes, nos comentários e no `w700`; a secção escura (`_esquema` para `Brightness.dark`) não mudou.

## 2. Comandos executados e saída real

```
$ dart format --set-exit-if-changed lib test
Formatted 173 files (0 changed) in 1.30 seconds.
EXIT=0
```

```
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 116.4s)
EXIT=0
```

```
$ flutter test --reporter compact
03:03 +780 ~1: 1 skipped test.
03:03 +780 ~1: All other tests passed!
EXIT=0
```

Os testes novos/alvo correram e passaram (extrato do log):

```
test/tema_test.dart: paleta azul do plano (tema claro)
test/tema_test.dart: sem branco puro nas superfícies do tema claro
test/tema_test.dart: contraste de texto ≥ 4,5:1 (light) tertiary/fundo
test/filtro_pilula_test.dart: o menu marca a opção atual com ✓
test/historico_page_test.dart: a 1000 px a compra aberta tem contorno e é selecionada
```

Nota: numa primeira passagem de verificação, rodar só os três ficheiros de teste alterados deu uma falha no `filtro_pilula_test.dart` (`Bad state: No element` no `find.widgetWithText(CheckedPopupMenuItem, ...)`, por o tipo genérico não bater com o `runtimeType`). Corrigido o teste para atingir o item pela âncora de texto (`find.ancestor` com `w is CheckedPopupMenuItem`); o ficheiro passou isolado e a suite completa ficou verde. Também se evitou o aviso de hit test no teste existente ao tocar no item do menu em vez do `Text`.

```
$ graphify update .
Re-extracting code files in . (no LLM needed)...
  AST extraction: 9/9 uncached files (100%)
[graphify watch] Rebuilt: 3504 nodes, 5032 edges, 175 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated.
```

## 3. Critérios de aceitação

1. **Cumprido.** No tema claro, `surface`, `surfaceContainerLowest` e `surfaceContainerLow` vêm de `Cores.fundo` = `#FDFBF5` e `fundoFiltro` = `Cores.fundo`; o teste novo confirma que nenhum é `#FFFFFF`. O tema escuro não mudou (diff do `tema.dart` só toca nas 3 constantes, comentários e `w700`).
2. **Cumprido.** Todos os testes de contraste passam, incluindo o novo `tertiary/fundo` (≥ 4,5). `tertiary/surface`, `tertiary/surfaceContainerLow` e `barras sobre a pista` continuam verdes.
3. **Cumprido.** O menu da pílula usa `CheckedPopupMenuItem`; o teste novo encontra um só `Icons.done`, na linha do valor escolhido.
4. **Cumprido.** No Histórico largo, depois de tocar numa compra, o `Material` da linha tem `secondaryContainer`, contorno `primary` de 2 px, raio 8, e está dentro de `Semantics(selected: true)`; as outras linhas não são selecionadas nem têm contorno.
5. **Cumprido.** O item escolhido do menu lateral está a `FontWeight.w700`.
6. **Cumprido.** `dart format` (0 alterações), `flutter analyze` (sem avisos) e `flutter test` passam; nenhum teste apagado, saltado nem enfraquecido (780 passam, 1 salta — o salto já existia nos testes reais).
7. **Cumprido.** Decisão 0022 criada; `ESTADO.md` e `fase-21.md` atualizados.

## 4. Limitações, dúvidas e desvios

- **Teste existente da pílula (pequeno desvio).** Os dois toques em `find.text(...).last` do teste "escolher no menu chama aoMudar" passaram a atingir o `CheckedPopupMenuItem` (âncora de texto). Não é um enfraquecimento: as mesmas asserções de `escolhas` mantêm-se; foi para o teste continuar a tocar no item certo (a `ListTile` com ✓ desloca o texto) e para não imprimir o aviso de hit test.
- **`Semantics(selected:)` sem `container: true`.** A D4 pede `Semantics(selected: selecionada)` e foi isso que ficou; a linha não ganhou um nó de semântica próprio para não mudar a leitura que o TalkBack já faz da compra. O teste verifica o `selected` e o contorno no widget.
- **Contorno do Histórico.** O raio 8 é o pedido na D4 e não o raio dos cartões (16); a linha fica com um contorno interior, que não corta os divisores entre compras.
- **`graphify`.** O grafo fica fora do git e foi atualizado como pedido; a decisão 0022 e o `ESTADO.md` estão em `docs/`, excluído do grafo (decisão 0004).

## 5. Bugs fora do âmbito

Nenhum encontrado. Não alterei nada fora da lista do bloco A.
