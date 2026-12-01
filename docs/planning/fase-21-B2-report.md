# Fase 21 · bloco B2 · Relatório

## 0. Commit base

Antes de alterar qualquer ficheiro:

```
$ git rev-parse HEAD
33874adc705a2e63c7112c0e6885f996bec88313

$ git status --porcelain
(sem saída — working tree limpo)
```

O B1 estava concluído e publicado (`33874ad`, "Fase 21 bloco B1: preferência \"Espaço do texto\" guardada no aparelho"), por isso o pré-requisito do B2 estava cumprido: `EspacamentoTexto` e `espacamentoProvider` existem.

## 1. Ficheiros alterados

Todos dentro da lista do bloco B2:

- `lib/features/shell/tema_controlos.dart` — `MenuEspacamento` (`ConsumerWidget`, `DropdownButtonFormField<EspacamentoTexto>`, `labelText: 'Espaço do texto'`, mesma `ValueKey` do padrão do tema) e `EspacoDoTexto` (`ConsumerWidget` com `child`): com `amplo` aplica `MediaQuery.applyTextStyleOverrides` (linhas 1,5, letras +1,5 px, palavras +3 px, `paragraphSpacingOverride: null`); com `normal` devolve o `child` sem `MediaQuery` a mais. Os três valores são constantes privadas com nome e comentário para a decisão 0022.
- `lib/app.dart` — `builder: (_, filho) => EspacoDoTexto(child: CamadaBloqueio(child: filho!))`, por cima da camada de bloqueio; import de `features/shell/tema_controlos.dart`.
- `lib/features/definicoes/definicoes_page.dart` — no cartão "Aparência", depois de `MenuTema`, `SizedBox(height: 16)` e `MenuEspacamento`.
- `test/tema_controlos_test.dart` — teste do menu (escolher "Amplo" muda o provider e o menu mostra "Amplo") e teste do `EspacoDoTexto` (Normal dá `null` nos três overrides; Amplo dá 1,5 / 1,5 / 3).
- `test/painel_page_test.dart` — `abrir` ganhou `bool amplo = false` que envolve o ecrã em `MediaQuery.applyTextStyleOverrides`; teste novo "com Amplo a 360 px e letra 1,3: sem transbordos". Os testes existentes não mudam de comportamento.
- `test/historico_page_test.dart` — o mesmo parâmetro `amplo` no `abrir`; teste novo "com Amplo a 360 px e letra 1,3: sem transbordos".
- `docs/architecture/mapa.md` — linha do `tema_controlos.dart` com "menu Espaço do texto e `EspacoDoTexto`, decisão 0022".
- `docs/planning/fase-21.md` — bloco B2 marcado e linha de estado.
- `docs/ESTADO.md` — "Fase atual" com o B2 feito e o portão a seguir.

Nenhum ficheiro fora da lista do bloco B2.

## 2. Comandos executados e saída real

```
$ dart format --set-exit-if-changed lib test
Formatted 173 files (0 changed) in 1.19 seconds.
EXIT=0
```

```
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 15.7s)
EXIT=0
```

Primeiro só os testes do bloco:

```
$ flutter test test/tema_controlos_test.dart test/painel_page_test.dart test/historico_page_test.dart --reporter compact
01:26 +53: All tests passed!
EXIT=0
```

Depois a suite completa:

```
$ flutter test --reporter compact
03:16 +790 ~1: 1 skipped test.
03:16 +790 ~1: All other tests passed!
EXIT=0
```

Os testes novos correram e passaram (extrato):

```
test/tema_controlos_test.dart: menu Espaço do texto: escolher Amplo muda o provider
test/tema_controlos_test.dart: EspacoDoTexto: Amplo aplica linhas e espaços; Normal não
```

```
$ graphify update .
Re-extracting code files in . (no LLM needed)...
  AST extraction: 9/9 uncached files (100%)
[graphify watch] Rebuilt: 3513 nodes, 5053 edges, 176 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated.
```

Nota: durante os testes do `painel_page_test.dart` aparece o aviso pré-existente de `tap()` de "Este ano" (o toque cai no item do menu, não no `Text`); não é exceção de layout nem falha, os testes passam.

## 3. Critérios de aceitação

1. **Cumprido.** Em Definições → Aparência há "Tema" e, por baixo, "Espaço do texto" com "Normal" e "Amplo" (`MenuEspacamento` depois de `MenuTema`).
2. **Cumprido.** Com "Amplo", `EspacoDoTexto` aplica linhas a 1,5, +1,5 px entre letras e +3 px entre palavras (`MediaQuery.applyTextStyleOverrides`); com "Normal" devolve o `child` sem `MediaQuery` a mais. O teste lê `maybeLineHeightScaleFactorOverrideOf`, `maybeLetterSpacingOverrideOf` e `maybeWordSpacingOverrideOf` (null → 1,5 / 1,5 / 3).
3. **Cumprido.** Painel e Histórico com "Amplo", a 360 px de largura e letra a 1,3: `takeException()` nulo em ambos os testes; não apareceu nenhum erro de layout.
4. **Cumprido.** Os testes existentes do `painel_page_test` e do `historico_page_test` não mudaram de asserções (só o helper ganhou o parâmetro opcional `amplo`, com omissão `false`); nenhum teste apagado, saltado ou enfraquecido; `dart format`, `flutter analyze` e `flutter test` passam.

## 4. Limitações, dúvidas e desvios

- **Shadowing do `EspacoDoTexto` no `app.dart`.** Fica por fora da `CamadaBloqueio` (`EspacoDoTexto(child: CamadaBloqueio(...))`), como a D8 pede, para o ecrã de bloqueio também receber o espaço amplo.
- **Menu das Definições.** `MenuEspacamento` copia o `MenuTema` (mesma `ValueKey` e `initialValue` atualizados por `ref.watch`), sem abstração comum, como o plano indicava.
- **Helper dos testes.** O parâmetro `amplo` usa `Builder` + `MediaQuery.applyTextStyleOverrides` dentro do `home` do `MaterialApp`, onde já há `MediaQuery`; com `false` o ecrã é exatamente o de antes.
- **`graphify`.** O grafo é local e foi atualizado; a documentação em `docs/` está excluída do grafo (decisão 0004).

## 5. Bugs fora do âmbito

Nenhum encontrado. Não alterei nada fora da lista do bloco B2.
