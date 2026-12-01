# Fase 25 · Bloco A · Relatório

**Executor:** GLM 5.3 (Kilo Code) · **Data:** 2026-12-01

## 0. Commit base (antes de alterar ficheiros)

```
$ git rev-parse HEAD
0ec48a037b0bb024729f45b8f0684936cdf6fa15

$ git status --porcelain
(sem saída — working tree limpo)
```

## 1. Ficheiros alterados

- `lib/data/sync/sincronizador.dart` (T3): só `recarregarTudo` e o seu comentário — passa a limpar apenas os cursores `cursor:<tabela>` de `tabelasSync` e a chamar `sincronizar()`; já não chama `limparCache()`. Código igual ao do plano.
- `lib/data/sync/sync_repository.dart` (T4): só `LocalSyncRepository.recarregarTudo` — com `descartarPendentes`, apaga a fila (`_base.delete(_base.pendentes).go()`) e chama `_base.limparCache()` antes de recarregar. Código igual ao do plano.
- `lib/features/importar_exportar/importar_exportar_page.dart` (T4): só o comentário das linhas 429-430, que deixou de dizer "(que limpa a cache)"; o código à volta não muda.
- `test/sync/sincronizacao_test.dart` (T2): group `recarregar tudo` com os 4 testes do plano, no fim de `main()`, usando o `setUp` existente; import novo de `sync_repository.dart` para o teste 4. Dois helpers locais (`nomes()` e `prepararAntigo()`) para não repetir o arranjo dos testes 2 e 3 (o artigo `'artigo-antigo'` com `atualizado_em` 30 min antes da hora do servidor, acima da margem de 5 min).
- Documentação (T5): `docs/planning/fase-25.md` (A marcado), `docs/ESTADO.md`, `docs/planning/notas.md` (ponto do `recarregarTudo` trocado pelo do caminho `reiniciado_em` → `limparCache`, D3) e `docs/architecture/sincronizacao.md` (linha nova a seguir à do `reiniciado_em`).
- Este relatório.

Nenhum ficheiro fora da secção 2. `base_local.dart` (incluindo `limparCache`), `_reiniciado`, `puxar`, `enviar` e a interface em `repositorios.dart` não foram mexidos.

## 2. Comandos executados (saída real, últimas linhas)

**T2 — antes da correção** (`flutter test test/sync/sincronizacao_test.dart --reporter compact`): o teste 1 falhou e os testes 2, 3 e 4 passaram, como o plano previa:

```
00:07 +25 -1: Some tests failed.
```

A falha, isolada com `--plain-name "sem rede, recarregar tudo não esvazia a cache"`:

```
00:04 +0 -1: recarregar tudo sem rede, recarregar tudo não esvazia a cache [E]
  Expected: an object with length of <2>
    Actual: []
     Which: has length of <0>
  test\sync\sincronizacao_test.dart 469:7  main.<fn>.<fn>
```

**Depois da correção (T3/T4)**, o mesmo ficheiro:

```
$ flutter test test/sync/sincronizacao_test.dart --reporter compact
00:04 +26: All tests passed!
```

(26 testes: os 22 anteriores e os 4 novos.)

```
$ dart format --set-exit-if-changed lib test
Formatted 174 files (0 changed) in 1.13 seconds.
```

(À primeira passou por cima do ficheiro de teste novo — "Formatted 174 files (1 changed)" — e a segunda, já formatado, não mudou nada.)

```
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 94.7s)
```

```
$ flutter test --reporter compact
02:32 +807 ~1: 1 skipped test.
02:32 +807 ~1: All other tests passed!
```

(807 a passar e 1 saltado, que já o era; 803 antes deste bloco + 4 novos.)

```
$ graphify update .
  AST extraction: 7/7 uncached files (100%)
[graphify watch] Rebuilt: 3537 nodes, 5091 edges, 185 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated. For doc/paper/image changes run /graphify --update in your AI assistant.
```

Estado final (`git status --porcelain`):

```
 M docs/ESTADO.md
 M docs/architecture/sincronizacao.md
 M docs/planning/fase-25.md
 M docs/planning/notas.md
 M lib/data/sync/sincronizador.dart
 M lib/data/sync/sync_repository.dart
 M lib/features/importar_exportar/importar_exportar_page.dart
 M test/sync/sincronizacao_test.dart
```

## 3. Critérios de aceitação

1. **Cumprido.** O teste 1 falhou antes ("Expected: length <2>, Actual: []", saída na secção 2) e passa depois; os testes 2, 3 e 4 passaram antes (`+25 -1`, só o 1 falhou) e depois (`+26`).
2. **Cumprido.** O `Sincronizador.recarregarTudo` não chama `limparCache` nem apaga linhas: só grava `cursor:<tabela>` a `null` para as tabelas de `tabelasSync` e chama `sincronizar()` (código do plano, aplicado tal qual).
3. **Cumprido.** O `LocalSyncRepository.recarregarTudo(descartarPendentes: true)` apaga a fila e chama `limparCache()` antes de recarregar (teste 4 passa antes e depois).
4. **Cumprido.** O `git status`/`diff --stat` só mostra os ficheiros da secção 2 (secção 1 deste relatório; +89/−8).
5. **Cumprido.** `dart format` (0 alterações no fim), `flutter analyze` (sem problemas) e `flutter test` (807 + 1 saltado) passam.
6. **Cumprido.** `fase-25.md` (A marcado com linha de estado), `ESTADO.md`, `notas.md` (ponto antigo apagado, ponto da D3 juntado) e `sincronizacao.md` (regra nova do `recarregarTudo`) atualizados.

## 4. Limitações, dúvidas e desvios

- Sem desvios: os três ficheiros de `lib/` ficaram com o código exato do plano (T3, T4 e o comentário da página); `base_local.dart`, `_reiniciado`, `puxar`, `enviar` e a interface ficaram intocados.
- Os helpers locais `nomes()`/`prepararAntigo()` no group novo são só organização do teste (o plano descrevia os testes 2 e 3 com o mesmo arranjo); nenhum teste existente mudou (+70/−0 no ficheiro, fora do import novo).
- A D3 (rede a cair a meio do caminho `reiniciado_em` → `limparCache`, ao restaurar a cópia com `substituir`) não é corrigida nesta fase e ficou registada no `notas.md`, como o plano manda.
- Nota menor: avisos LF→CRLF habituais do git no Windows sobre os ficheiros mexidos; sem impacto.

## 5. Bugs encontrados fora do âmbito

Nenhum.
