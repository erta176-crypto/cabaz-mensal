# Fase 30 · Lista a partir de texto

**Estado:** CONCLUÍDA a 2026-12-08 (portão confirmado pelo utilizador). Aprovada a 2026-12-08. Respostas do utilizador: **A em Q1, Q2 e Q3** (secção 2). Ideia 4 do [`roteiro-ideias-supersave.md`](roteiro-ideias-supersave.md). Blocos A → B → C, um por conversa. **Sem migração, sem RPC, sem pacotes e sem permissões.**

**Executor:** DeepSeek V4.1 Flash (A e B). Se um bloco falhar a revisão, repete-se com GLM 5.3. **Revisor:** Claude Opus.

**Commit base:** preenchido pelo executor. Antes de alterar qualquer ficheiro, correr `git rev-parse HEAD` e `git status --porcelain`; se o working tree não estiver limpo, PARAR e registar no relatório.

**Objetivo:** escrever ou colar uma lista em texto ("2 leite", "bananas 1 kg", "pão") e juntá-la à Lista do mês de uma vez: a app acha o artigo de cada linha, mostra o que achou para confirmar e junta os marcados, com "Anular".

## Pré-requisito 0
Nenhum.

## 0. O que existe (confirmado a 2026-12-08, main `443ec78`)
- `ListaRepository.incluir({lojaId, artigoId, qtd})` (`lib/data/repositorios.dart:126`; implementação em `lib/data/local/repositorios_locais.dart:414-431`): cria ou reativa a linha `loja|artigo` com `incluido: true` e **`comprado: false`**. Sem rede vai para a cache e a fila.
- `repor(anterior)` e `definirIncluido(item, incluido: false)` servem para o "Anular" (`repositorios.dart:136-140`).
- A Fase 19 já faz o mesmo fluxo: folha `abrirFolhaSugestao` (`lib/features/lista/folha_sugestao.dart`) com lógica pura em `sugestao_logica.dart`, e `_sugerir` em `lib/features/lista/lista_page.dart:157-191` junta as linhas e mostra a SnackBar com "Anular". Esta fase copia esse padrão.
- Pesquisa de artigos: `normalizar` e `correspondeA(termo, textos)` em `lib/domain/texto.dart` (todas as palavras do termo aparecem no nome ou nos aliases, sem acentos). A folha "Adicionar artigo" usa `correspondeA(termo, [a.nome, ...?aliases[a.id]])` só com `a.ativo` (`lib/features/lista/adicionar_artigo.dart:116-121`).
- `correspondeA("leites", ["Leite meio-gordo"])` dá **false** (procura "leites" dentro do texto): o plural tem de ser tratado.
- Quantidades: `ItemLista.qtd`/`qtdPadrao` em unidades (`un`) ou em kg (`kg`, ex.: 0,5). `lerQuantidade`, `qtdParaCampo` e `DialogoQuantidade` em `lib/features/lista/dialogos_lista.dart`; `formatarQtd(qtd, unidade)` em `lib/features/lista/lista_logica.dart:168`.
- Ações do cabeçalho da Lista: `acoes:` em `lista_page.dart:243-257` (✨ "Sugerir lista do mês" e "Partilhar lista"). Loja escolhida na Lista: `_prefs.lojaId` (null = "Todas as lojas").
- Providers que a folha usa (todos já existem): `artigosProvider`, `aliasesProvider`, `lojasProvider`, `itensListaProvider`, `precosAtuaisProvider`.

## 1. Decisões (registar no bloco B numa decisão nova `0025-lista-a-partir-de-texto.md`)

- **D1 · Partir o texto.** Uma entrada por linha. Dentro da linha, partir também em `;` e em `,` que **não** esteja entre dois dígitos ("1,5 kg" fica inteiro). Espaços à volta cortados; entradas vazias ignoradas. No máximo **60** entradas; as seguintes ignoram-se e a folha diz "Só li as primeiras 60 linhas."
- **D2 · Marcas no início** (tiram-se antes de ler a quantidade): `-`, `*`, `•`, `·`, `☐`, `☑`, `✓`, `✔`, `[ ]`, `[x]`/`[X]`, e numeração `1.` ou `1)` seguida de espaço.
- **D3 · Quantidade** (a primeira regra que bater; o resto é o nome):
  1. peso, no início ou no fim: número (vírgula ou ponto) + `kg` ou `g`, com ou sem espaço ("1 kg bananas", "bananas 1,5kg", "500 g queijo") → `pesoG`;
  2. no início: número + espaço, ou número + `x`/`un`/`unid`/`unidades` ("2 leite", "2x leite", "3 un iogurte") → `qtd`;
  3. no fim: `x` + número, ou número + `x`/`un`/`unid`/`unidades` ("leite x2", "ovos 12 un") → `qtd`.
  - Um número no fim sem `x` nem unidade **não** é quantidade ("Coca-Cola 2" fica no nome).
  - `l`, `ml` e `cl` não são quantidade: ficam no nome.
- **D4 · Achar o artigo** (só `a.ativo`; a primeira tentativa que der pelo menos um artigo ganha):
  1. `correspondeA(nome, [a.nome, ...aliases[a.id]])`;
  2. o mesmo com o plural tirado em cada palavra de 4 ou mais letras: termina em `oes` ou `aes` → `ao`; senão, termina em `s` → sem o `s` (depois de `normalizar`: "limões" → "limao", "pães" → "pao", "bananas" → "banana", "leites" → "leite");
  3. o mesmo sem as palavras que têm dígitos ("leite 1l" → "leite").
- **D5 · Ordem dos candidatos** (no máximo 6): nome normalizado igual ao texto; depois os que já têm linha na lista da loja escolhida (incluída ou não); depois os que têm preço nessa loja (`precosAtuais`); depois o nome mais curto; depois a ordem alfabética. O primeiro fica escolhido.
- **D6 · Quantidade final por artigo:**
  - artigo `kg`: `pesoG / 1000` se houver peso; senão a habitual;
  - artigo `un`: `qtd` se houver (inteiro; um número com casas decimais arredonda para cima, mínimo 1); senão a habitual. Um peso escrito ("queijo 500 g") não conta: fica a habitual (alterado na revisão do bloco A, a 2026-12-08, com o acordo do utilizador; antes dizia "fica 1");
  - "a habitual" = `qtdPadrao` da linha que já existe nessa loja, ou 1.
- **D7 · Estado na lista:** como na Fase 19. Se a linha já está incluída e por comprar, mostra "na lista: N"; se está no carrinho (`incluido` e `comprado`), mostra "no carrinho: N" e começa **desmarcada** (juntar tirava-a do carrinho). As outras começam marcadas.
- **D8 · Juntar:** para cada linha marcada, `incluir(lojaId, artigoId, qtd)`. Duas linhas com o mesmo artigo somam as quantidades e juntam-se uma vez. SnackBar "N artigos juntos à lista." com "Anular", igual ao `_sugerir` (repor a linha anterior ou `definirIncluido(false)`).
- **D9 · Textos** (pt-PT, por extenso, alinhados à esquerda): título "Lista a partir de texto"; campo "Um artigo por linha" com o exemplo "2 leite / bananas 1 kg / pão"; botões "Procurar artigos", "Voltar ao texto" e "Juntar N à lista"; linha sem artigo: "Não encontrei «texto escrito»" (fica de fora); escrito à frente de cada linha: "Escreveste: «2 leites»".

## 2. Perguntas respondidas (2026-12-08: A em Q1, Q2 e Q3)
As decisões D1 a D9 já seguem as respostas A. O executor não as muda.

**Q1 · Para que loja vão os artigos**
- Opção A — Uma loja para a lista toda, num menu no topo da folha. Começa na loja escolhida na Lista; com "Todas as lojas", na primeira loja ativa. Vantagem: simples e igual a "Adicionar artigo"; uma lista escrita é quase sempre para uma ida às compras. Desvantagem: para dividir por lojas, faz-se duas vezes.
- Opção B — Cada artigo vai para a loja onde o compras mais vezes (como a sugestão da Fase 19). Vantagem: divide sozinho. Desvantagem: precisa do histórico por loja de cada artigo (outra RPC ou contas na cache) e é mais difícil de conferir.
- **Recomendação: A.**

**Q2 · Linhas sem artigo**
- Opção A — Mostrar "Não encontrei «…»" e não as juntar; o artigo cria-se depois com "Adicionar artigo". Vantagem: nunca cria artigos repetidos por um erro de escrita. Desvantagem: um artigo novo dá um passo a mais.
- Opção B — Oferecer "Criar artigo «…»" na própria linha. Vantagem: tudo de uma vez. Desvantagem: mais código (categoria, unidade, artigos eliminados com o mesmo nome) e risco de repetidos ("leit" cria um artigo novo).
- **Recomendação: A.**

**Q3 · Onde fica o botão**
- Opção A — No cabeçalho da Lista, ao lado do ✨, com o ícone `Icons.edit_note` e a dica "Lista a partir de texto". Vantagem: à vista, como a sugestão. Desvantagem: três ícones no cabeçalho.
- Opção B — Dentro da folha "Adicionar artigo", num botão "Colar uma lista". Vantagem: o cabeçalho fica igual. Desvantagem: mais escondido.
- **Recomendação: A.**

## 3. Blocos

### A · Lógica pura [x]
**Modelo:** DeepSeek V4.1 Flash — 1 ficheiro novo de lógica pura e o seu teste; sem peças partilhadas.

**Ficheiros:**
- novo `lib/features/lista/texto_lista_logica.dart`;
- novo `test/texto_lista_logica_test.dart`;
- `docs/planning/fase-30.md` (marcar o bloco).

**Tarefas:**
1. Em `texto_lista_logica.dart` (sem Flutter, como `sugestao_logica.dart`):
   - `class PedidoTexto { final String escrito; final String nome; final num? qtd; final int? pesoG; }` (`escrito` é a entrada original, sem as marcas da D2);
   - `({List<PedidoTexto> pedidos, bool cortado}) lerTextoLista(String texto)`: D1 a D3 (`cortado` = havia mais de 60 entradas);
   - `List<Artigo> candidatosPara(PedidoTexto p, {required List<Artigo> artigos, required Map<String, List<String>> aliases, required String lojaId, required List<ItemLista> itens, required List<PrecoAtual> precos})`: D4 e D5;
   - `num qtdParaArtigo(PedidoTexto p, Artigo a, ItemLista? existente)`: D6.
   Usar `normalizar` e `correspondeA` de `lib/domain/texto.dart`; não os alterar.
2. Testes (dados fictícios), pelo menos:
   - partir: "leite, pão; ovos" → 3; "1,5 kg batata" → 1 com `pesoG` 1500; linhas vazias ignoradas; 61 linhas → 60 e `cortado`;
   - marcas: "- 2 leite", "• pão", "[x] ovos", "1. arroz", "2) massa" (o "2)" é numeração, não quantidade);
   - quantidade: "2 leite", "2x leite", "leite x2", "ovos 12 un", "500 g queijo", "bananas 1kg", "Coca-Cola 2" (sem quantidade, nome "Coca-Cola 2"), "leite 1 l" (sem quantidade);
   - achar: "leites" acha "Leite meio-gordo"; "limões" acha "Limão"; "pães" acha "Pão"; "leite 1l" acha "Leite meio-gordo" pela 3.ª tentativa; um alias acha o artigo; artigo inativo nunca aparece; "xyz" → lista vazia;
   - ordem: nome igual primeiro; depois o que já tem linha na loja; depois o que tem preço na loja; no máximo 6;
   - quantidade final: `kg` com peso; `kg` sem peso usa `qtdPadrao` da linha; `un` com 2,5 → 3; `un` com peso → 1; sem nada e sem linha → 1.

**Critérios de aceitação:** todos os casos acima com teste; nenhum ficheiro fora da lista; os três comandos passam sem avisos.

### B · Folha e botão na Lista [x]
**Modelo:** DeepSeek V4.1 Flash — 1 folha nova, 1 ecrã e os seus testes; uma só camada (UI), sem peças partilhadas.

**Ficheiros:**
- novo `lib/features/lista/folha_texto_lista.dart`;
- `lib/features/lista/lista_page.dart` (botão e `_juntarTexto`);
- novo `test/folha_texto_lista_test.dart` (modelo: `test/sugestao_lista_test.dart`, incluindo o `_ListaFalsa`);
- novo `docs/decisions/0025-lista-a-partir-de-texto.md` (D1 a D9 e as respostas Q1 a Q3);
- `docs/architecture/mapa.md` (os 2 ficheiros novos);
- `docs/planning/fase-30.md` (marcar o bloco).

**Tarefas:**
1. `folha_texto_lista.dart`: `Future<List<LinhaTextoJuntar>?> abrirFolhaTextoLista(BuildContext context, {String? lojaInicial})`, com `showModalBottomSheet` como `abrirFolhaSugestao` (`isScrollControlled`, `showDragHandle`, 85 % da altura, `useSafeArea`). Devolve null se fechar sem juntar. `LinhaTextoJuntar` leva `artigo`, `lojaId`, `qtd` e `anterior` (o `ItemLista` que já existia, para o "Anular").
2. Passo 1 da folha: título; `DropdownMenu` "Loja" (só lojas ativas; começa como na Q1); `TextField` com várias linhas (D9, `minLines: 6`); botão "Procurar artigos" (desligado com o campo vazio).
3. Passo 2: uma linha por pedido, com "Escreveste: «…»"; se houver candidatos: `Checkbox` (com `Semantics` com o nome do artigo), o artigo (texto se for 1 candidato, `DropdownMenu` se forem vários), "Quantidade: <formatarQtd>" com o sufixo da D7 e um botão "Alterar" que abre o `DialogoQuantidade`; sem candidatos: "Não encontrei «…»", sem checkbox. Mudar a loja ou o artigo volta a calcular a quantidade e o estado dessa linha. Em baixo: "Voltar ao texto" e "Juntar N à lista" (desligado com 0 marcadas). Se `cortado`, o aviso da D1.
4. `lista_page.dart`: em `acoes`, antes do ✨, `IconButton` com `Icons.edit_note` e `tooltip: 'Lista a partir de texto'`. `_juntarTexto()` igual ao `_sugerir` (D8), com `lojaInicial: _prefs.lojaId`.
5. Testes de widget (repositório falso, sem rede):
   - o botão abre a folha; "Procurar artigos" desligado com o campo vazio;
   - "2 leites\npão\nxyz" mostra Leite com 2 un, Pão com a habitual, e "Não encontrei «xyz»";
   - um artigo no carrinho começa desmarcado e diz "no carrinho";
   - escolher outro artigo no `DropdownMenu` muda o que se junta;
   - "Juntar 2 à lista" chama `incluir` com a loja, os artigos e as quantidades certas; duas linhas do mesmo artigo somam-se;
   - "Anular" chama `repor` (linha que existia) e `definirIncluido(false)` (linha nova);
   - com texto ×2 (`MediaQuery` com `textScaler: TextScaler.linear(2)`) e 360 × 640, a folha não dá overflow.
6. Decisão 0025 e `mapa.md`.

**Critérios de aceitação:** os testes acima passam; os testes que já existem passam sem mudanças; só os ficheiros da lista mudaram; os três comandos passam sem avisos.

### C · Revisão e portão [x]
**Revisor e utilizador.**
1. Revisor: diff, os três comandos, builds da web e do APK release, `adb install -r` por cima (confirmar antes e depois que `pt.cabazmensal.app` está instalado).
2. Utilizador: no telemóvel e no Chrome, colar uma lista real (de uma nota ou de uma mensagem), conferir os artigos achados, juntar e "Anular". Confirmar o portão.

## 4. Restrições (para o executor)
- Ler `AGENTS.md`, este ficheiro (secções 0, 1 e o bloco atual) e `docs/ESTADO.md`; depois só os ficheiros e as linhas indicados. `graphify explain`/`query` antes de pesquisar.
- Fazer só o bloco atual e só nos ficheiros listados. Proibido alterar ficheiros fora da lista, salvo se for indispensável para os critérios de aceitação (justificar no relatório). Não alterar `texto.dart`, `repositorios.dart`, `repositorios_locais.dart` nem `providers.dart`.
- Não mudar D1 a D9 nem as respostas Q1 a Q3.
- Proibido: pacotes novos, mudanças no `pubspec.yaml`, migrações, `git commit`/`push`/`reset`, mudar de branch, qualquer comando com `-d <telemóvel>`, ids ou valores reais do utilizador no repositório.
- Não inventar APIs. Se um símbolo, campo ou linha não estiver como este plano diz, PARAR e registar.

## 5. Verificação (em cada bloco)
```
dart format --set-exit-if-changed lib test
flutter analyze
flutter test --reporter compact
graphify update .
```

## 6. Relatório obrigatório
Escrever `docs/planning/fase-30-<bloco>-report.md` com:
0. commit base (`git rev-parse HEAD` e `git status --porcelain` antes de começar);
1. ficheiros alterados (e porquê, se fora da lista);
2. comandos executados com a saída real colada (não resumir "passou");
3. critérios de aceitação: cumprido / não cumprido, um a um;
4. limitações, dúvidas e desvios ao plano;
5. bugs encontrados fora do âmbito (não corrigir, só registar).
