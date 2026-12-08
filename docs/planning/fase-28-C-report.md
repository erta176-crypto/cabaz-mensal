# Fase 28 · Bloco C · Lógica pura — Relatório

## 0. Commit base

Antes de alterar qualquer ficheiro:

```
$ git rev-parse HEAD
01e05356d40e3dff18a0aae31792503de5fa0a52
$ git status --porcelain
(vazio)
```

Working tree limpo. Os blocos A e B já foram revistos e commitados pelo revisor.

## 1. Ficheiros alterados

Da lista do bloco C:

- novo `lib/features/artigos/preco_visto_logica.dart` — sem Flutter. Contém:
  - `sealed class ResultadoCodigo` com `SemCodigo`, `ArtigoAchado`, `ArtigoDesativado` e `CodigoNovo` (D4);
  - `artigoPeloCodigo(List<String> lidos, List<Artigo> artigos)` — primeiro código com `normalizarEan` não nulo; ativo ganha ao desativado; senão `CodigoNovo` com o EAN normalizado;
  - `ultimoNaLoja(List<RegistoPreco> registos, String lojaId)` — último da lista dessa loja (a lista já vem por data e `criado_em`);
  - `textoDaEmbalagem(List<RegistoPreco> registos, String lojaId)` — texto do último registo dessa loja com texto não vazio (D3);
  - `valorLojaGuardada(String lojaId, DateTime agora)` e `lojaGuardada(String? valor, DateTime agora)` — formato `<lojaId>|<ISO UTC>`, só devolve o id com menos de 2 h, valor estragado → null (D5);
  - `precoDoCampo(String texto)` — `centDeTexto` maior que 0, senão null (D6).
- novo `test/preco_visto_logica_test.dart` — 16 testes com dados fictícios (código, último registo/texto, loja guardada e preço), cobrindo todos os casos pedidos na tarefa 2.
- `docs/planning/fase-28.md` — bloco C marcado `[x]`.

Fora da lista (justificação):

- `docs/ESTADO.md` — atualização de fim de tarefa exigida pelo `AGENTS.md`: blocos A, B e C feitos; próximo é o D.
- `docs/planning/fase-28-C-report.md` — este relatório, exigido pela secção 6 do plano.

**Não mexido:** `shell.dart`, repositórios, providers, base local, router, `pubspec.yaml` e migrações. O ficheiro de lógica só importa `domain/dinheiro.dart`, `domain/ean.dart` e `domain/modelos.dart`.

## 2. Comandos executados (saída real)

### Verificação (secção 5)

```
$ dart format --set-exit-if-changed lib test
Formatted test\preco_visto_logica_test.dart
Formatted 184 files (1 changed) in 1.25 seconds.
```

A 1.ª passagem reformatou o ficheiro de teste novo (o `dart format` reescreve). 2.ª passagem:

```
$ dart format --set-exit-if-changed lib test; echo "EXIT=$LASTEXITCODE"
Formatted 184 files (0 changed) in 1.40 seconds.
EXIT=0
```

```
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 57.0s)
```

```
$ flutter test test/preco_visto_logica_test.dart --reporter compact
00:07 +16: All tests passed!
```

```
$ flutter test --reporter compact 2>&1 | Select-Object -Last 40
...
02:57 +912 ~1: 1 skipped test.
02:57 +912 ~1: All other tests passed!
```

(`~1` é o salto esperado dos testes com dados reais, que saltam sozinhos sem `dados-privados/`. A contagem subiu de +896 para +912: os 16 testes novos deste bloco.)

```
$ graphify update .
Re-extracting code files in . (no LLM needed)...
  AST extraction: 5/5 uncached files (100%)
  warning: 11 code file(s) yielded no symbols (0.03 MB) — ...
[graphify watch] community set changed since labeling (0 saved labels, 185 communities now; renamed 16 community(ies) by their hub). Run `graphify label` to refresh names with the LLM.
[graphify watch] Rebuilt: 3778 nodes, 5426 edges, 185 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated. For doc/paper/image changes run /graphify --update in your AI assistant.
```

## 3. Critérios de aceitação (um a um)

1. **Todos os casos com teste** — CUMPRIDO. 16 testes, todos os casos pedidos na tarefa 2: lista vazia e "123" → `SemCodigo`; UPC-A de 12 dígitos acha o EAN-13 com 0 à frente; o primeiro válido ganha; ativo ganha ao desativado; só desativado → `ArtigoDesativado`; nenhum → `CodigoNovo` normalizado; `ultimoNaLoja`/`textoDaEmbalagem` ignoram outras lojas, o último ganha, um registo mais recente sem texto não apaga o anterior, sem registos → null; loja guardada a 1 h 59 min → id, a 2 h → null, sem `|` ou data inválida → null, ida e volta; preço "1,29"/"1.29" → 129, "0"/""/"abc" → null.
2. **Nenhum ficheiro fora da lista** — CUMPRIDO, com as duas exceções justificadas em §1 (`docs/ESTADO.md` pela regra de fim de tarefa do `AGENTS.md`; o relatório pela secção 6 do plano).
3. **Os três comandos passam sem avisos** — CUMPRIDO. `dart format --set-exit-if-changed lib test` limpo na 2.ª passagem (0 changed, exit 0), `flutter analyze` sem avisos, `flutter test` sem falhas (+912 ~1).

## 4. Limitações, dúvidas e desvios

- Sem desvios ao plano. A 1.ª passagem do `dart format` reformatou o teste novo; a 2.ª ficou limpa — saída real acima.
- `lojaGuardada` devolve o id quando a diferença para `agora` é menor que 2 h. Um valor com data no futuro (relógio atrasado) também devolve o id; o plano só define "menos de 2 h", e este é o caso-limite aceitável.
- `textoDaEmbalagem` considera "não vazio" como `texto != null && texto.isNotEmpty` (sem `trim`), porque o `texto` dos talões já vem aparado na gravação; não inventei regra extra.
- O ficheiro de lógica não formata a data para a UI (ex.: "03/11/2026"); isso é do bloco D, que usa `lib/core/formatos.dart`.

## 5. Bugs encontrados fora do âmbito

Nenhum.
