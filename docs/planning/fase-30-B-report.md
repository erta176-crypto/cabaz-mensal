# Fase 30 · bloco B · Relatório

## 0. Commit base

```
$ git rev-parse HEAD
8f087e30b08ec507910017aaa183aaaf283bc7f3
$ git status --porcelain
(sem saída: working tree limpo)
```

O bloco A já estava committed no HEAD `8f087e3`, sem alterações locais antes de começar.

## 1. Ficheiros alterados

- `lib/features/lista/folha_texto_lista.dart` (novo): `LinhaTextoJuntar`, `abrirFolhaTextoLista` e a folha (loja, texto, "Procurar artigos", passo 2 com `Checkbox`, artigo, quantidade, "Alterar", "Voltar ao texto" e "Juntar N à lista"). Usa `texto_lista_logica.dart` e `DialogoQuantidade`.
- `lib/features/lista/lista_page.dart`: import da folha, `IconButton` `Icons.edit_note` com a dica "Lista a partir de texto" antes do ✨ e `_juntarTexto()` (igual ao `_sugerir`, com `repor`/`definirIncluido(false)` no "Anular").
- `test/folha_texto_lista_test.dart` (novo): 7 testes de widget com `_ListaFalsa`, sem rede.
- `docs/decisions/0025-lista-a-partir-de-texto.md` (novo): D1 a D9 e as respostas Q1 a Q3 (A).
- `docs/architecture/mapa.md`: os dois ficheiros novos na entrada `lista`.
- `docs/planning/fase-30.md`: bloco B marcado como feito.

Nenhum ficheiro fora da lista do bloco; `texto.dart`, `repositorios.dart`, `repositorios_locais.dart`, `providers.dart`, `pubspec.yaml` e as migrações não foram tocados.

## 2. Comandos executados (saída real)

```
$ dart format --set-exit-if-changed lib test
Formatted 180 files (0 changed) in 1.27 seconds.
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 12.4s)
```

```
$ flutter test test/folha_texto_lista_test.dart --reporter compact
00:11 +7: (tearDownAll)
00:11 +7: All tests passed!
```

```
$ flutter test --reporter compact
02:47 +884 ~1: (tearDownAll)
02:47 +884 ~1: 1 skipped test.

02:47 +884 ~1: All other tests passed!
```

O único teste saltado é o esperado dos testes com dados reais (sem `dados-privados/`); os testes que já existiam passaram sem mudanças.

```
$ graphify update .
AST extraction: 6/6 uncached files (100%)
[graphify watch] Rebuilt: 3732 nodes, 5355 edges, 202 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated. For doc/paper/image changes run /graphify --update in your AI assistant.
```

## 3. Critérios de aceitação

| Critério | Estado |
|---|---|
| O botão abre a folha; "Procurar artigos" desligado com o campo vazio | cumprido |
| "2 leites\npão\nxyz" mostra Leite com 2 un, Pão com a habitual e "Não encontrei «xyz»" | cumprido (no teste, a habitual do Pão é 3) |
| Artigo no carrinho começa desmarcado e diz "no carrinho" | cumprido |
| Escolher outro artigo no `DropdownMenu` muda o que se junta | cumprido |
| "Juntar N à lista" chama `incluir` com a loja, os artigos e as quantidades certas | cumprido |
| Duas linhas do mesmo artigo somam-se (2 + 1 → `incluir ... leite 3`) | cumprido |
| "Anular" chama `repor` (linha que existia) e `definirIncluido(false)` (linha nova) | cumprido |
| Texto ×2 e 360×640 sem overflow | cumprido |
| Os testes que já existem passam sem mudanças | cumprido (884 passaram, 1 saltado esperado) |
| Só os ficheiros da lista mudaram | cumprido |
| Os três comandos passam sem avisos | cumprido |

## 4. Limitações, dúvidas e desvios

- **Cabeçalho a rolar:** o título e o menu "Loja" ficam dentro da área que rola, nos dois passos, e só o rodapé é fixo. A primeira versão mantinha o cabeçalho fixo e transbordava 37 px com letra ×2 em 360×640; a estrutura final cumpre o critério. O menu da loja continua visível no passo 2, por isso mudar de loja volta a calcular candidatos, quantidade e estado de todas as linhas (D5, D6 e D7).
- **Botão "Procurar artigos" fixo no passo 1:** com letra ×2 o botão ficava fora do ecrã no fim do campo de 6 linhas; passou para o rodapé do passo 1. O `TextField` ganhou `onChanged` com `setState`, senão o botão nunca ligava ao escrever (apanhado pelo primeiro teste).
- **"Alterar" quantidade:** atualiza só a quantidade e mantém a marca da linha como estava. O plano não diz se deve marcar; a folha da Fase 19 marca, mas aqui não se copiou esse efeito. Se o revisor preferir marcar, é uma linha em `_alterarQtd`.
- **`LinhaTextoJuntar.anterior` é nullable:** as linhas novas não têm item anterior; é o mesmo modelo do `_sugerir` (`repor` quando existe, `definirIncluido(false)` quando não).
- **D6 nos artigos à unidade sem quantidade lida:** usa a habitual (já registado no relatório do bloco A e na decisão 0025); "queijo 500 g" sem linha continua a dar 1.
- **Sem teste próprio** para "Voltar ao texto" nem para o aviso das 60 linhas (estão implementados, mas não constavam da lista de testes obrigatórios). As provas no Chrome e no telemóvel são do portão (bloco C).

## 5. Bugs encontrados fora do âmbito

Nenhum.

## Revisão (Claude Opus, 2026-12-08)

- Veredicto: aprovada com ressalvas, corrigidas pelo revisor a pedido do utilizador (só em `folha_texto_lista.dart` e no seu teste):
  1. "Juntar N à lista" conta os artigos diferentes, como a mensagem a seguir (antes "2 leite" e "leite" davam "Juntar 3" e "2 artigos juntos");
  2. "Alterar" a quantidade marca a linha, como na sugestão da Fase 19;
  3. o exemplo do campo tem um artigo por linha (`hintMaxLines: 3`);
  4. o botão "Alterar" diz ao leitor de ecrã "Alterar a quantidade de <artigo>".
- Testes: o de "juntar soma" passou a esperar "Juntar 2 à lista" (é a mudança pedida); teste novo para os pontos 2 e 4. Os dois falharam antes da correção.
- Validações do revisor: `dart format` 0 alterados; `flutter analyze` sem problemas; `flutter test` 885 passaram e 1 foi saltado.
- A ver no portão: a folha com o telemóvel deitado e o teclado aberto; "Voltar ao texto" e o aviso das 60 linhas (sem teste).
