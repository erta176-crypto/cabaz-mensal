# Fase 30 · bloco A · Relatório

## 0. Commit base

```
$ git rev-parse HEAD
869df8718ddfd0b45edae032eca7a168068bcf95
$ git status --porcelain
(sem saída: working tree limpo)
```

O plano foi confirmado sobre o `main` `443ec78`; o HEAD atual é `869df87`, sem alterações locais antes de começar.

## 1. Ficheiros alterados

- `lib/features/lista/texto_lista_logica.dart` (novo): `PedidoTexto`, `lerTextoLista` (D1–D3), `candidatosPara` (D4–D5) e `qtdParaArtigo` (D6). Usa `normalizar`/`correspondeA` de `lib/domain/texto.dart` sem os alterar.
- `test/texto_lista_logica_test.dart` (novo): 34 testes com dados fictícios.
- `docs/planning/fase-30.md`: bloco A marcado como feito.
- `docs/planning/fase-30-A-report.md` (este relatório).

Nenhum ficheiro fora da lista do bloco. `texto.dart`, `repositorios.dart`, `repositorios_locais.dart`, `providers.dart`, `pubspec.yaml` e migrações não foram tocados.

## 2. Comandos executados (saída real)

```
$ dart format --set-exit-if-changed lib test
Formatted lib\features\lista\texto_lista_logica.dart
Formatted test\texto_lista_logica_test.dart
Formatted 178 files (2 changed) in 1.31 seconds.
```

A primeira passagem reformatou os dois ficheiros novos; a segunda confirma que já não há alterações:

```
$ dart format --set-exit-if-changed lib test
Formatted 178 files (0 changed) in 1.19 seconds.
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 177.2s)
```

```
$ flutter test test/texto_lista_logica_test.dart --reporter compact
00:14 +34: All tests passed!
```

```
$ flutter test --reporter compact
03:25 +876 ~1: (tearDownAll)
03:25 +876 ~1: 1 skipped test.

03:25 +876 ~1: All other tests passed!
```

O único teste saltado é o esperado dos testes com dados reais (sem `dados-privados/`).

```
$ graphify update .
Re-extracting code files in . (no LLM needed)...
AST extraction: 5/5 uncached files (100%)
[graphify watch] Rebuilt: 3660 nodes, 5239 edges, 194 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated. For doc/paper/image changes run /graphify --update in your AI assistant.
```

## 3. Critérios de aceitação

| Critério | Estado |
|---|---|
| Partir: "leite, pão; ovos" → 3 | cumprido |
| "1,5 kg batata" → 1 com `pesoG` 1500 | cumprido |
| Linhas vazias ignoradas | cumprido |
| 61 linhas → 60 e `cortado` | cumprido |
| Marcas: "- 2 leite", "• pão", "[x] ovos", "1. arroz", "2) massa" (numeração, não quantidade) | cumprido |
| Quantidade: "2 leite", "2x leite", "leite x2", "ovos 12 un", "500 g queijo", "bananas 1kg", "Coca-Cola 2" (sem quantidade), "leite 1 l" (sem quantidade) | cumprido |
| Achar: "leites"→Leite, "limões"→Limão, "pães"→Pão, "leite 1l"→3.ª tentativa, alias, inativo nunca, "xyz" vazio | cumprido |
| Ordem: nome igual, depois linha na loja, depois preço, no máximo 6 | cumprido |
| Quantidade final: kg com peso, kg sem peso (`qtdPadrao`), un 2,5→3, un com peso→1, nada e sem linha→1 | cumprido |
| Nenhum ficheiro fora da lista | cumprido |
| Os três comandos passam sem avisos | cumprido |

## 4. Limitações, dúvidas e desvios

- **D6 nos artigos à unidade sem quantidade escrita:** usei a habitual (`qtdPadrao` da linha existente, ou 1), e não o 1 literal, porque a D6 define "a habitual" de forma geral e o teste do bloco B pede "Pão com a habitual". O caso "un com peso → 1" continua cumprido quando não há linha. Se o revisor ler "fica 1" à letra mesmo com linha existente, a decisão precisa de ser fixada antes do bloco B.
- **D5 "nome normalizado igual ao texto":** comparo com `p.nome` (o nome já sem quantidade), não com `p.escrito`, para "2 leite" não deixar de preferir "Leite".
- **Terceira tentativa da D4:** é aplicada depois de tirar o plural (palavras com dígitos removidas do termo sem plural). O termo vazio é ignorado para não devolver todos os artigos.
- **Marcas e unidades:** as marcas do início tiram-se em ciclo (ex.: "- [x] ovos"). Peso e quantidade aceitam a unidade colada ao número ("1kg", "bananas1kg"); `l`, `ml` e `cl` continuam de fora.
- **Sem desvios ao plano** além do format inicial e do HEAD ser posterior ao `443ec78` citado na secção 0.

## 5. Bugs encontrados fora do âmbito

Nenhum.

## Revisão (Claude Opus, 2026-12-08)

- Veredicto: aprovada com ressalvas, corrigidas pelo revisor a pedido do utilizador.
- Correção: uma entrada só com marcas ("-", "[ ]") ficava como um pedido com o nome vazio e contava para as 60. Agora as marcas tiram-se antes de juntar a entrada, e uma entrada vazia ignora-se. Teste novo: "entradas só com marcas são ignoradas e não contam para as 60".
- D6: a quantidade habitual num artigo à unidade com um peso escrito foi aceite; o plano foi atualizado.
- Validações do revisor: `dart format` 0 alterados; `flutter analyze` sem problemas; `flutter test` 877 passaram e 1 foi saltado.
