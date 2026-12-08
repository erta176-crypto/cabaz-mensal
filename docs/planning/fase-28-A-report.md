# Fase 28 · Bloco A · `registarPreco` no repositório — Relatório

## 0. Commit base

Antes de alterar qualquer ficheiro:

```
$ git rev-parse HEAD
5e483b9dad2f15b4d38fd49b5a9c847b147c167d
$ git status --porcelain
(vazio)
```

Working tree limpo. Nota: o plano foi aprovado sobre `main 7e8e5e7`; o `main` avançou entretanto (Fase 31, portão a 2026-12-08) e o bloco A foi executado sobre `5e483b9`.

## 1. Ficheiros alterados

Da lista do bloco A:

- `lib/data/repositorios.dart` — método novo `registarPreco` na interface `ArtigosRepository`, depois de `guardar`, com a doc do plano (D2).
- `lib/data/local/repositorios_locais.dart` — `LocalArtigosRepository.registarPreco`: lê `_base.lerTabela('registos_preco')` (já sem os apagados, `incluirApagados: false`), devolve `false` se houver registo ativo com o mesmo artigo, loja, dia (`dataIso(DateTime.now())`) e preço; senão `_escrita.inserir` com as mesmas chaves do `guardar` (`id`/`_novoId`, `artigo_id`, `loja_id`, `data`, `preco_cent`, `origem: 'manual'`, `criado_em`/`_agora`) mais `'texto': texto`, e devolve `true`. O `guardar` não mudou.
- `test/sync/sincronizacao_test.dart` — grupo novo "preço visto na loja" com os 5 testes da tarefa 3 (com o `Dispositivo` e o `ServidorFalso` de `test/sync/`); helpers locais `registar` e `precoNoServidor`.
- `docs/planning/fase-28.md` — bloco A marcado `[x]`.

Fora da lista (justificação):

- `docs/ESTADO.md` — atualização de fim de tarefa exigida pelo `AGENTS.md` ("No fim de cada tarefa: atualizar `ESTADO.md` e marcar a tarefa no plano da fase"): fase atual com o bloco A feito e o próximo a apontar para o bloco B. Duas linhas.
- `docs/planning/fase-28-A-report.md` — este relatório, exigido pela secção 6 do plano.

## 2. Comandos executados (saída real)

```
$ dart format --set-exit-if-changed lib test
Formatted test\sync\sincronizacao_test.dart
Formatted 181 files (1 changed) in 1.35 seconds.
```

A 1.ª passagem reformatou o teste novo (uma linha acima das 80 colunas ficou partida pelo formatador). 2.ª passagem:

```
$ dart format --set-exit-if-changed lib test
Formatted 181 files (0 changed) in 1.32 seconds.
```

```
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 157.8s)
```

```
$ flutter test --reporter compact
03:31 +896 ~1: All other tests passed!
```

(`~1` é o salto esperado dos testes com dados reais, que saltam sozinhos sem `dados-privados/`. Antes deste bloco a contagem era +891; os 5 novos são o grupo "preço visto na loja".)

Só o grupo novo, para confirmar os 5:

```
$ flutter test test/sync/sincronizacao_test.dart --plain-name "preço visto na loja" --reporter compact
00:07 +0: preço visto na loja grava origem manual, a data de hoje e o texto; chega ao servidor
00:07 +1: preço visto na loja o mesmo preço de outro dia grava outro registo
00:07 +2: preço visto na loja o mesmo preço do mesmo dia não grava (só 1 registo)
00:07 +3: preço visto na loja um registo igual mas apagado não conta
00:07 +4: preço visto na loja preço diferente no mesmo dia grava e passa a ser o atual
00:08 +5: All tests passed!
```

```
$ graphify update .
Re-extracting code files in . (no LLM needed)...
  AST extraction: 6/6 uncached files (100%)
[graphify watch] Rebuilt: 3749 nodes, 5381 edges, 195 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated. For doc/paper/image changes run /graphify --update in your AI assistant.
```

## 3. Critérios de aceitação (um a um)

1. **Os 5 testes passam** — CUMPRIDO. Saída acima: `00:08 +5: All tests passed!` para o grupo "preço visto na loja":
   - grava origem `manual`, data de hoje e o `texto`, e chega ao servidor depois de `sincronizar()`;
   - o mesmo preço num registo de outro dia (2026-10-01) → grava (2 registos na cache);
   - mesmo artigo, loja, dia e preço → devolve `false` e fica 1 só registo;
   - um registo igual mas apagado (vindo do servidor) não conta → grava;
   - preço diferente no mesmo dia → grava e `observarPrecosAtuais` passa a mostrar 199.
2. **Os testes que já existem passam sem mudanças** — CUMPRIDO. Suite completa: `+896 ~1`, sem falhas; nenhum teste existente foi alterado nem apagado (só se acrescentou o grupo novo em `sincronizacao_test.dart`).
3. **Só os ficheiros da lista mudaram** — CUMPRIDO COM NOTA. Mudaram os 4 da lista do bloco; fora da lista só `docs/ESTADO.md` (exigido pelo `AGENTS.md` em cada fim de tarefa) e este relatório (exigido pela secção 6). O `guardar` não mudou; os 3 falsos de `ArtigosRepository` dos testes usam `noSuchMethod` e não partiram (confirmado pelo `analyze` e pela suite verde).
4. **Os três comandos passam sem avisos** — CUMPRIDO. `dart format --set-exit-if-changed lib test` limpo na 2.ª passagem (0 changed), `flutter analyze` sem avisos e `flutter test` sem falhas.

## 4. Limitações, dúvidas e desvios

- Sem desvios ao plano. A 1.ª passagem do `dart format` mudou o ficheiro novo (linha >80 colunas) e a 2.ª ficou limpa; a saída real das duas está acima.
- Detalhe de implementação: o dia "de hoje" vem de `dataIso(DateTime.now())` (data local do aparelho), igual ao `guardar` existente; os testes comparam com `dataIso(DateTime.now())` no mesmo instante.
- Os testes 2 e 4 criam o registo anterior com `escreverDireto` no servidor e `sincronizar()` (fica na cache como outro dispositivo o deixaria); o teste 3 usa duas chamadas seguidas de `registarPreco` — equivalente, porque a 1.ª grava na cache o registo do dia.
- O `Escrita.inserir` envia a linha inteira sem `criado_em`/`atualizado_em` (o servidor gera os seus), como já acontece com o `guardar`; nada a fazer neste bloco.
- O bloco B (pacote e leitor) fica por fazer; nada do `pubspec.yaml`/`pubspec.lock` mudou neste bloco.

## 5. Bugs encontrados fora do âmbito

Nenhum.