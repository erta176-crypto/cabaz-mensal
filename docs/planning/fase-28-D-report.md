# Fase 28 · Bloco D · Folha "Preço visto na loja" e atalho — Relatório

## 0. Commit base

Antes de alterar qualquer ficheiro:

```
$ git rev-parse HEAD
a4f13dd3ebde513e683c631e16adc40b0e6b6e96
$ git status --porcelain
(vazio)
```

Working tree limpo. Os blocos A, B e C já foram revistos e commitados pelo revisor.

## 1. Ficheiros alterados

Da lista do bloco D:

- novo `lib/features/artigos/folha_preco_visto.dart` — `lojaPrecoVistoProvider` (D5, tabela `estado`, chave `preco_visto_loja`, por omissão `baseLocalProvider.lerEstado/gravarEstado`, substituído nos testes), a constante `atalhoPrecoVisto` (`'preco-visto'`) e `abrirFolhaPrecoVisto` (folha inferior como `abrirFolhaSugestao`: `isScrollControlled`, `showDragHandle`, `useSafeArea`, 85 % da altura, `ListView` que rola). A `_FolhaPrecoVisto` (stateful) com:
  - menu `Loja` (`DropdownMenu`, só lojas não arquivadas, `hintText: 'Escolhe a loja'`, começa como na D5, com `key: ValueKey('loja-…')` para a leitura guardada — que chega depois da 1.ª frame — refazer o menu);
  - os botões "Ler código de barras" (com `widget.comCodigo ?? fotosNoAparelho`) e "Procurar pelo nome" (`DialogoLigar`), "Artigo: <nome>" com "Trocar", e as mensagens da D4 com ícone e texto;
  - com loja e artigo: "Último preço nesta loja: …" ou "Ainda sem preço nesta loja." (por `registosPrecoProvider(artigo.id)` observado, `ultimoNaLoja`) e a `CheckboxListTile` da D3 quando há `textoDaEmbalagem`;
  - campo "Preço" (`numberWithOptions(decimal: true)`, sufixo "€" ou "€/kg" com ajuda "Preço por kg da etiqueta" nos `kg`, erro "Valor inválido (ex.: 1,29)." só depois de escrever), "Guardar preço" (`FilledButton`, desligado sem loja, artigo ou preço válido) e "Fechar";
  - guardar (D2, D4, D5, D7): EAN pendente num artigo sem EAN → `guardar(Artigo(..., ean: ean))` sem `precosCent`; `registarPreco`; gravar a loja (`valorLojaGuardada`); mensagem da D7 (ou "Esse preço já estava guardado hoje."); limpam o artigo, o preço, o EAN pendente e a mensagem do código. Cada `await` seguido de `mounted` antes de mexer no estado.
- `lib/features/shell/shell.dart` — `_abrirAtalhos`: `ListTile` novo "Preço visto na loja" (`Icons.sell_outlined`, último da lista, D8); a folha devolve `escolha`, e `atalhoPrecoVisto` abre `abrirFolhaPrecoVisto(context)` em vez de `context.go`.
- novo `test/folha_preco_visto_test.dart` — 17 testes de widget com `lojasProvider`, `artigosProvider`, `registosPrecoProvider` (familia, filtra pelo `artigoId`), `artigosRepositoryProvider` (falso que regista `guardar` e `registarPreco`), `leitorCodigoProvider` e `lojaPrecoVistoProvider` substituídos. Todos os casos da tarefa 5 (ver §3.1).
- novo `docs/decisions/0027-preco-visto-na-loja.md` — D1 a D10 e as respostas A a Q1–Q5, com a implementação de A a D e os testes.
- `docs/architecture/mapa.md` — os ficheiros novos de B, C e D: linha de `shell` (atalho da D8) e linha de `artigos` (`ler_codigo.dart`, `preco_visto_logica.dart`, `folha_preco_visto.dart`).
- `docs/planning/fase-28.md` — bloco D marcado `[x] (2026-12-08)`.

Fora da lista (justificação):

- `docs/ESTADO.md` — atualização de fim de tarefa exigida pelo `AGENTS.md`: blocos A, B, C e D feitos; próximo é o E.
- `docs/planning/fase-28-D-report.md` — este relatório, exigido pela secção 6 do plano.

**Não mexidos:** repositórios (o `registarPreco` é do bloco A), providers, base local, router, `pubspec.yaml` e migrações. Os testes do shell não mudaram (ver §4.3).

## 2. Comandos executados (saída real)

### Verificação (secção 5)

```
$ dart format --set-exit-if-changed lib test
Formatted 186 files (0 changed) in 1.44 seconds.
EXIT=0
```

(1.ª passagem, antes: `Formatted 186 files (2 changed)` — os dois ficheiros novos; depois de escritos formatados, 0 changed.)

```
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 14.8s)
```

```
$ flutter test --reporter compact 2>&1 | Select-Object -Last 4
03:14 +929 ~1: C:/Users/erta1/AndroidStudioProjects/cabaz-mensal/cabaz-mensal/test/ver_artigo_test.dart: (tearDownAll)
03:14 +929 ~1: 1 skipped test.

03:14 +929 ~1: All other tests passed!
```

(`~1` é o salto esperado dos testes com dados reais, que saltam sozinhos sem `dados-privados/`. A contagem subiu de +912 para +929: os 17 testes novos deste bloco.)

```
$ flutter test test/folha_preco_visto_test.dart --reporter compact 2>&1 | Select-Object -Last 3
00:15 +17: (tearDownAll)
00:15 +17: All tests passed!
```

```
$ graphify update .
  AST extraction: 6/6 uncached files (100%)
[graphify watch] Rebuilt: 3840 nodes, 5526 edges, 196 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
```

### Outros

- `graphify query`/`explain` antes de cada pesquisa (secção 4 do plano): folha de sugestão, `_abrirAtalhos`, `registarPreco`, `DialogoLigar`, providers.
- `dart run probe_fmt.dart` (ficheiro apagado de seguida): confirmou que o `formatarCent` põe um espaço inseparável (U+00A0) antes do `€`, para os literais dos testes.

## 3. Critérios de aceitação (um a um)

### 3.1 Os testes da tarefa 5 passam — CUMPRIDO (17 testes)

1. **abrir pelo atalho do "+" mostra a folha** — app de shell com `ProviderScope`, "Importar talão" → "Preço visto na loja" → título, "Guardar preço" e "Fechar" na folha.
2. **"Guardar preço" desligado sem loja, sem artigo ou com preço "0"** — nos três estados (`onPressed == null`) e com o erro "Valor inválido (ex.: 1,29)."; com "1,29" liga.
3. **loja guardada há 1 h começa escolhida; há 3 h começa vazia** — mais o caso "arquivada não conta" (D5: "se ainda estiver ativa").
4. **"Procurar pelo nome" → escolher → "1,29" → guardar** — `registarPreco('leite', 'lidl', 129, 'LEITE UHT 1L')` (o `texto` do último talão dessa loja), `guardados` vazio, "Guardado: Leite, 1,29 € no Lidl." (espaço inseparável antes do `€`), o artigo e o preço limpam-se, a loja fica e a loja foi gravada (`'lidl|…'`).
5. **caixa desligada → `texto` null** — `registados.single.texto` null.
6. **`registarPreco` false** — "Esse preço já estava guardado hoje."; a loja fica gravada e o formulário limpa-se.
7. **código de artigo ativo** — fica escolhido ("Artigo: Iogurte") sem abrir o `DialogoLigar`.
8. **código novo** — mensagem "O código 0012345678905 ainda não está em nenhum artigo…", o `DialogoLigar` abre logo, e ao guardar `guardar` recebe o artigo com `ean: '0012345678905'` e `precosCent` vazio (além do `registarPreco`).
9. **artigo que já tem outro EAN** — não chama `guardar`, mostra "O artigo já tem o código 5901234123457; este não fica guardado." e grava só o preço.
10. **nenhum código válido** — "Não consegui ler o código de barras. …", sem artigo escolhido; **câmara fechada (null)** — nada muda (sem mensagens, sem artigo).
11. **artigo `kg`** — sufixo "€/kg" e ajuda "Preço por kg da etiqueta" (com "Último preço nesta loja: 1,99 € a …").
12. **letra ×2 e 360 × 640** — sem exceções de transbordo (`takeException()` null) com a leitura do código, o preço escrito e o guardado (o campo e o botão chegam com `scrollUntilVisible`).
13. **fora do Android (como na web)** — sem "Ler código de barras", só "Procurar pelo nome" (D8), com `debugDefaultTargetPlatformOverride = TargetPlatform.iOS` reposto em `finally`.

### 3.2 Os testes que já existem passam — CUMPRIDO

Suite completa verde (+929 ~1) sem mudar nenhum teste existente; os do shell contam itens específicos (`findsOneWidget` por rótulo), não totais, por isso o item novo não os parte.

### 3.3 Só os ficheiros da lista mudaram — CUMPRIDO, com as duas exceções justificadas em §1

`git status --porcelain` ao fim: os 4 da lista (+ `fase-28.md` marcado) e só `docs/ESTADO.md` (regra de fim de tarefa do `AGENTS.md`) e este relatório (secção 6 do plano).

### 3.4 Os três comandos passam sem avisos — CUMPRIDO

`dart format --set-exit-if-changed lib test` limpo (0 changed, exit 0), `flutter analyze` sem avisos, `flutter test` sem falhas. `graphify update .` corrido (§2).

## 4. Limitações, dúvidas e desvios ao plano

1. **`{bool? comCodigo}` em `abrirFolhaPrecoVisto`** — o plano previu o parâmetro "só de teste" porque assumiu que `fotosNoAparelho` é falso na máquina; no `flutter test` o `defaultTargetPlatform` é Android (é por isso que os testes do shell de Fase 12 vêem os atalhos de fotografia sem `override`), por isso `fotosNoAparelho` dá **verdadeiro** nos testes. O parâmetro fica na mesma e serve os casos do código à revelia da plataforma do anfitrião; a guarda real `fotosNoAparelho` está testada no caso 13 (com o `override` reposto). Em produção é sempre `null` e vale o aparelho.
2. **A folha "atalhos" devolve `'preco-visto'`** (tarefa 4) e o shell chama `abrirFolhaPrecoVisto`; o `await` fica dentro do `_abrirAtalhos` (não há nada depois dele no branch).
3. **Testes do shell intocados** — nenhum precisou do item novo (§3.2).
4. **A mensagem D4 "o artigo já tem o código X"** aparece **ao guardar** (como o plano pede: "Ao guardar o preço… se já tiver outro, a folha diz…"), por isso sobrevive à limpeza da mensagem do código que acontece no mesmo `setState`: limpa-se a mensagem da leitura e põe-se a do guardar. As mensagens da leitura (desativado / código novo / sem código) limpam-se ao guardar e ao escolher um artigo.
5. **`registosPrecoProvider` é observado** (só com artigo escolhido) e `artigosProvider` passa a ser observado na `build` — sem o `watch` o `ref.read(...).value` podia vir null à primeira (fornecedor sem dado entregue) e o `DialogoLigar` e o `artigoPeloCodigo` viam listas vazias. Os botões recebem a lista observada como argumento.
6. **Espaço inseparável (U+00A0)** antes do `€` no `formatarCent`; os literais dos testes usam `\u00A0` (confirmado com um `dart run` de uma sonda, §2).
7. **A loja grava-se também quando `registarPreco` devolve `false`** — a tarefa 3 manda gravar a loja "depois" sem condições: o utilizador escolheu a loja na mesma (D5, "Guarda-se ao gravar um preço"; gravar = o ato de guardar). Testado no caso 6.
8. **O teste D5 em três testWidgets separados** — primeiro escrevi os 3 casos num só `testWidgets` com um ciclo de `abrir`, mas o `pumpWidget` atualiza a árvore no sítio e a folha modal da 1.ª iteração ficava empilhada (o `Navigator` mantém as rotas); cada caso é agora um teste com a árvore nova.
9. **O `DropdownMenu` leva `key: ValueKey('loja-…')`**: a leitura guardada (assíncrona) chega depois da 1.ª frame e o `initialSelection` só semeia o campo quando o menu é construído; a chave obriga a reconstrução quando a seleção inicial muda (o mesmo truque do `concluir_compra_page.dart`).
10. **Câmara fechada sem fotografia** — o `leitorCodigoProvider` devolve `null` e o método sai antes de mexer no estado, sem mensagens (D4); testado com o leitor substituído.
11. **O plano pede `useSafeArea` na folha** — a `abrirFolhaSugestao` real não o tem; pus `useSafeArea: true` como o texto da tarefa 2 (e como `abrirFolhaTextoLista` da Fase 30).

## 5. Bugs encontrados fora do âmbito

Nenhum. Nota, não bug: o plano diz que nos testes "`fotosNoAparelho` é falso"; no `flutter test` é verdadeiro (§4.1).