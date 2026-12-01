# Fase 24 · bloco A · Relatório

## 0. Commit base

Antes de alterar qualquer ficheiro:

```
$ git rev-parse HEAD
964222c340bf21422ad3e35c48eedbc77e35a25d

$ git status --porcelain
(sem saída — working tree limpo)
```

## 1. Ficheiros alterados

Todos dentro da secção 2 do bloco A:

- `lib/data/supabase/supabase_repositorios.dart` — `'orcamentos'` na lista `tabelas`, logo a seguir a `'categorias'`.
- `lib/import/exportar.dart` — `montarExportacao` calcula `orcamentos` (linhas ativas de categorias ativas ou do total, sem `id`), escreve a lista entre `'precos'` e `'controlo'` e conta em `controlo.orcamentos`.
- `test/copia_orcamentos_test.dart` — ficheiro novo com o `group('cópia JSON: exportar orçamentos', ...)` e os 3 testes do T3.
- `docs/planning/fase-24.md` — bloco A marcado e linha de estado.
- `docs/ESTADO.md` — "Fase atual": "Fase 24 · bloco A feito; a seguir o bloco B (restaurar os orçamentos)".

Nenhum ficheiro fora da secção 2.

**Impacto segundo o grafo (peça partilhada `tabelas`):** o grafo liga `tabelas` só a `supabase_repositorios.dart`, e `tabelas` só é lida em `lerTudo()`; `lerTudo()` serve a cópia JSON (que passa a levar os orçamentos, o objetivo) e a exportação de compras CSV/XLSX, que só lê `compras` e `linhas_compra` e ignora a chave nova.

## 2. Comandos executados e saída real

### Falha dos testes antes da mudança (T2)

```
$ flutter test test/copia_orcamentos_test.dart --reporter compact
...
cópia JSON: exportar orçamentos a lista de tabelas lidas do servidor inclui os orçamentos [E]
  Expected: contains 'orcamentos'
    Actual: ['lojas', 'categorias', 'artigos', 'aliases', 'compras',
             'linhas_compra', 'registos_preco', 'itens_lista']
     Which: does not contain 'orcamentos'
...
cópia JSON: exportar orçamentos exporta os orçamentos ativos, sem id [E]
  Expected: [{'mes': '2026-11-01', 'categoria_id': null, 'valor_cent': 40000},
             {'mes': '2026-11-01', 'categoria_id': 'c1', 'valor_cent': 5000}]
    Actual: <null>
     Which: is not Iterable
...
cópia JSON: exportar orçamentos sem orçamentos, a lista vai vazia [E]
  Expected: []
    Actual: <null>
     Which: is not Iterable
...
00:08 +0 -3: Some tests failed.
EXIT=1
```

### Depois da mudança

```
$ dart format --set-exit-if-changed lib test
Formatted 174 files (0 changed) in 1.40 seconds.
EXIT=0
```

```
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 48.8s)
EXIT=0
```

```
$ flutter test test/copia_orcamentos_test.dart --reporter compact
00:03 +3: All tests passed!
EXIT=0
```

```
$ flutter test --reporter compact
04:27 +797 ~1: 1 skipped test.
04:27 +797 ~1: All other tests passed!
EXIT=0
```

```
$ graphify update .
Re-extracting code files in . (no LLM needed)...
  AST extraction: 6/6 uncached files (100%)
[graphify watch] Rebuilt: 3517 nodes, 5059 edges, 183 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated.
```

## 3. Critérios de aceitação (A)

1. **Cumprido.** Os 3 testes do T3 falharam antes da mudança (saída colada: `-3`, `Some tests failed`) e passam depois (`+3: All tests passed!`).
2. **Cumprido.** A cópia exportada tem `orcamentos` só com os orçamentos ativos de categorias ativas (ou do total), sem `id`, na ordem das tabelas de entrada, e `controlo.orcamentos` com o número certo (2 no caso b) e 0 no caso c).
3. **Cumprido.** Os testes existentes passam sem mudanças: a suite completa dá 797 a passar e 1 saltado (o salto já existia).
4. **Cumprido.** `git diff --stat` mostra só `docs/ESTADO.md`, `docs/planning/fase-24.md`, `lib/data/supabase/supabase_repositorios.dart` e `lib/import/exportar.dart`; o `test/copia_orcamentos_test.dart` é o ficheiro novo também previsto na secção 2 (ainda untracked, por isso não aparece no `diff --stat`).
5. **Cumprido.** `dart format` (0 alterações), `flutter analyze` (sem avisos) e `flutter test` passam.

## 4. Limitações, dúvidas e desvios

- **Nenhum desvio.** Não mexi em `verificarControlo`, `test/fakes.dart`, `test/fixtures/seed_mini.json`, `apagar_todos_dados` nem `importar_lote`, e a versão do ficheiro continua 2.
- **Ordem das tabelas.** `'orcamentos'` ficou entre `'categorias'` e `'artigos'`, como o T4 pedia ("a seguir a `'categorias'`"); a leitura não depende da ordem.
- **Sem `id` na cópia.** O `id` uuid v5 é recalculado na importação (bloco B); a lista exportada leva só `mes`, `categoria_id` e `valor_cent`.
- **`graphify`.** Grafo local atualizado; `docs/` está fora do grafo (decisão 0004).

## 5. Bugs fora do âmbito

Nenhum encontrado. Não corrigi nada fora da secção 2.
