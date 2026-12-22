# Fase 32 · Bloco A — relatório

## 0. Commit base
```
$ git rev-parse HEAD
c91355d7c34057943ec01bc756dcca23043eb4d0
$ git status --porcelain
(sem saída — working tree limpo)
```

## 1. Ficheiros criados e alterados
- criado `lib/features/painel/previsao_logica.dart`: D1 a D8 (`EstadoPrevisao`, `PrevisaoFecho`, `calcularPrevisao`, `estadoPrevisao`).
- criado `lib/features/painel/previsao_fecho.dart`: D10 a D12 (`PrevisaoFechoCartao`).
- alterado `lib/data/providers.dart`: D9, `comprasPrevisaoProvider` a seguir a `painelProvider`.
- alterado `lib/features/painel/painel_page.dart`: import de `previsao_fecho.dart` e `PrevisaoFechoCartao(hoje: DateTime.now())` dentro de `if (_comOrcamento)`, antes do `OrcamentoCartao`; mais nada.
- criado `test/painel/previsao_logica_test.dart`.
- criado `test/painel/previsao_fecho_test.dart`.
- atualizados `docs/architecture/mapa.md` (ficheiros e provider novos), `docs/ESTADO.md` e `docs/planning/fase-32.md` (bloco A marcado).
- criado este relatório `docs/planning/fase-32-A-report.md` (secção 6 do plano).

Nenhum ficheiro fora da lista foi alterado. `HeroiPainel` e `OrcamentoCartao` não foram tocados.

## 2. Comandos executados e saída real

### Testes da lógica antes da implementação (falharam)
```
$ flutter test test/painel/previsao_logica_test.dart --reporter compact
...
  test/painel/previsao_logica_test.dart:364:17: Error: Method not found: 'calcularPrevisao'.
        final p = calcularPrevisao(compras, hoje)!;
                  ^^^^^^^^^^^^^^^^
...
00:10 +0 -1: Some tests failed.
```

### Testes da lógica depois da implementação
```
$ flutter test test/painel/previsao_logica_test.dart --reporter compact
...
00:12 +23: All tests passed!
```

### Testes do cartão e do Painel
```
$ flutter test test/painel/previsao_fecho_test.dart --reporter compact
...
00:13 +19: All tests passed!
```

### Formatação
Primeira verificação (reformatou 4 ficheiros novos/alterados):
```
$ dart format --set-exit-if-changed lib test
Formatted lib\data\providers.dart
Formatted lib\features\painel\previsao_fecho.dart
Formatted test\painel\previsao_fecho_test.dart
Formatted test\painel\previsao_logica_test.dart
Formatted 190 files (4 changed) in 1.42 seconds.
```
Verificação final:
```
$ dart format --set-exit-if-changed lib test
Formatted 190 files (0 changed) in 1.88 seconds.
EXIT=0
```

### Análise estática
```
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 55.8s)
EXIT=0
```

### Todos os testes
```
$ flutter test --reporter compact
...
05:29 +972 ~1: 1 skipped test.
05:29 +972 ~1: All other tests passed!
EXIT=0
```
(A primeira tentativa de correr o conjunto completo foi interrompida pelo limite de 120 s do terminal; repetida com mais tempo, passou.)

### Graphify
```
$ graphify update .
Re-extracting code files in . (no LLM needed)...
  AST extraction: 9/9 uncached files (100%)
[graphify watch] Rebuilt: 3915 nodes, 5635 edges, 197 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated.
```

## 3. Critérios de aceitação
- **Os testes da lógica falhavam antes e passam depois; os testes que já existiam passam sem mudanças:** cumprido (falha de compilação por `calcularPrevisao` inexistente; 23/23 depois; 972 testes do projeto passam, 1 teste de dados reais saltado como antes; nenhum teste existente alterado).
- **A previsão só aparece com "Este mês", "Todas as lojas", rede e 3 ou mais meses de base:** cumprido (testes de desaparecimento com outro período e com uma loja; Painel da cache não mostra nem chama `compras`; sem base e com erro não mostra; lógica devolve `null` com menos de 3 meses).
- **Estado do orçamento em texto e ícone:** cumprido (três estados com frase, ícone e cor testados, mais o nó de semântica completo).
- **`HeroiPainel` e `OrcamentoCartao` sem alterações:** cumprido.
- **Só mudaram os ficheiros da lista; `dart format`, `flutter analyze` e `flutter test` passam sem avisos:** cumprido (além dos ficheiros do bloco, o relatório obrigatório e as atualizações de documentação previstas).
- **Nenhum valor real em ficheiros do repositório:** cumprido (todos os valores usados são os fictícios do plano).

## 4. Limitações, dúvidas e desvios ao plano
- Sem desvios ao plano.
- `PrevisaoFechoCartao` é montado dentro de `if (_comOrcamento)` e devolve `SizedBox.shrink()` sem dados, sem base ou com erro; com outro período ou loja o widget nem é montado. Os testes de "não aparece" verificam a ausência de `Card` e do nó de semântica.
- Dúvidas: nenhuma.

## 5. Bugs vistos fora do âmbito
- Nenhum bug confirmado. Só avisos já conhecidos dos testes: drift a avisar de várias instâncias de `BaseLocal` e `tap()` em itens de menu.
