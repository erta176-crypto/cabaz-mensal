# Fase 21 · Bloco B1 · Relatório

**Executor:** GLM 5.3 (Kilo Code) · **Data:** 2026-12-01

## 0. Commit base (antes de alterar ficheiros)

```
$ git rev-parse HEAD
f0a6307f6c21e3961b5cd578b33e5b6832fae772

$ git status --porcelain
(sem saída — working tree limpo)
```

## 1. Ficheiros alterados

- `lib/domain/preferencias.dart` — enum `EspacamentoTexto` (`normal`/`amplo`, rótulos "Normal"/"Amplo") logo a seguir ao `ModoTema` (T2).
- `lib/data/providers.dart` — `espacamentoProvider` e `EspacamentoNotifier` por baixo do `TemaNotifier` (T3): cópia do padrão do tema com a chave `espacamento`, omissão `EspacamentoTexto.normal`, `_escolhido` para a escolha antes da leitura inicial prevalecer e `escolher(EspacamentoTexto e)`; sem abstração comum aos dois notifiers. Atualizei também o comentário do `BloqueioNotifier` ("`limparTudo` só guarda o tema" → "só guarda o tema e o espaço do texto"): a mudança do `limparTudo` (T4) tornava-o incorreto.
- `lib/data/local/base_local.dart` — só o `limparTudo` (T4): passa a manter `tema` e `espacamento` (`e.chave.isIn(const ['tema', 'espacamento']).not()`), com o comentário do método atualizado. Mais nada no ficheiro; sem `build_runner` (T4) e o `base_local.g.dart` não mudou (não aparece no `git status`).
- `test/tema_preferencia_test.dart` — `group('espaçamento', ...)` com os mesmos casos do tema (T5): por omissão `normal`; escolher `amplo` grava `'amplo'` e um arranque novo lê-o; valor desconhecido dá `normal`; `limparTudo` mantém `espacamento` (e o `tema`) e apaga as outras chaves; `limparCache` mantém-no.
- `docs/architecture/sincronizacao.md` — **fora da lista do bloco**; justificação: a linha 29 dizia "A chave `tema` em `estado` é do aparelho: não sincroniza e `limparTudo` mantém-na" e, com o B1, a regra passa a abranger também a chave `espacamento` (D7). O `AGENTS.md` manda pôr as regras de sync em `sincronizacao.md` no fim de cada tarefa; uma linha, sem tocar em mais nada.
- `docs/planning/fase-21.md` (B1 marcado) e `docs/ESTADO.md` ("Fase 21 · … B1 feito …; a seguir B2") — T7.
- Este relatório.

## 2. Comandos executados (saída real, últimas linhas)

`git rev-parse HEAD` e `git status --porcelain`: ver secção 0. No fim:

```
$ git status --porcelain
 M docs/architecture/sincronizacao.md
 M lib/data/local/base_local.dart
 M lib/data/providers.dart
 M lib/domain/preferencias.dart
 M test/tema_preferencia_test.dart
```

(graphify-out/ está no `.gitignore`; `base_local.g.dart` não aparece → não mudou.)

```
$ dart format --set-exit-if-changed lib test
Formatted 173 files (0 changed) in 1.22 seconds.
```

```
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 14.2s)
```

```
$ flutter test --reporter compact
02:34 +785 ~1: 1 skipped test.
02:34 +785 ~1: All other tests passed!
```

785 testes a passar (780 do bloco A + 5 novos do group "espaçamento") e 1 saltado, que já o era antes (testes com dados reais, sem `dados-privados/`). Só o ficheiro da preferência:

```
$ flutter test test/tema_preferencia_test.dart --reporter compact
00:07 +10: All tests passed!
```

```
$ graphify update .   (depois das edições T2-T5)
  AST extraction: 7/7 uncached files (100%)
[graphify watch] Rebuilt: 3507 nodes, 5038 edges, 182 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated. For doc/paper/image changes run /graphify --update in your AI assistant.

$ graphify update .   (estado final, só os comentários)
  AST extraction: 4/4 uncached files (100%)
[graphify watch] No code-graph topology changes detected; outputs left untouched.
Code graph updated. For doc/paper/image changes run /graphify --update in your AI assistant.
```

`graphify explain "EspacamentoNotifier"` confirma o nó novo (`lib/data/providers.dart` L123, ligado a `baseLocalProvider`, `Notifier` e `EspacamentoTexto`, como o `TemaNotifier`).

Nota: os três comandos de verificação foram corridos duas vezes — depois das edições T2-T5 e, no estado final, depois da correção dos dois comentários (secção 4); as saídas coladas são do estado final e a primeira corrida deu o mesmo resultado. Antes da verificação, `dart format` sobre os quatro ficheiros mudou só o `limparTudo` (quebra de linhas igual à do `limparCache`).

## 3. Critérios de aceitação

1. **Cumprido.** `EspacamentoTexto` existe com `normal` e `amplo` e os rótulos "Normal" e "Amplo" (`lib/domain/preferencias.dart`).
2. **Cumprido.** O `espacamentoProvider` lê e grava a chave `espacamento` como o `temaProvider` faz com `tema` (mesma estrutura do `TemaNotifier`; provado pelos testes "escolher grava e um arranque novo lê a escolha" e "valor desconhecido → normal").
3. **Cumprido.** `limparTudo` mantém `tema` e `espacamento` e apaga as outras chaves (teste "limparTudo mantém o espaçamento e o tema"); a suite completa passou, incluindo os testes do `bloqueio_test`.
4. **Cumprido.** Nada mais muda em `base_local.dart` (só `limparTudo` e o seu comentário) e o `base_local.g.dart` não muda (não aparece no `git status`; não correu o `build_runner`).
5. **Cumprido.** Os 5 testes de T5 passam; nenhum teste apagado, saltado nem enfraquecido (o diff do ficheiro de teste só acrescenta: +50/−0); os três comandos passam.

## 4. Limitações, dúvidas e desvios

- **Desvios ao plano (2, ambos mínimos e justificados):**
  - `docs/architecture/sincronizacao.md` fora da lista do bloco (secção 1): regra de sync estendida pelo B1, mandada manter pelo `AGENTS.md`.
  - Comentário do `BloqueioNotifier` em `providers.dart`, fora das tarefas T2-T5 mas dentro do ficheiro listado: a alteração do `limparTudo` tornava "só guarda o tema" incorreto.
- A preferência ainda não tem efeito na UI nem menu nas Definições — é o bloco B2, como planeado.
- Sem dúvidas nem limitações conhecidas.
- Nota menor: o `git diff` no Windows mostra os avisos habituais "LF will be replaced by CRLF" sobre `preferencias.dart` e `tema_preferencia_test.dart` (autocrlf); o conteúdo no repo não muda por causa deles.

## 5. Bugs encontrados fora do âmbito

Nenhum.
