# Fase 33 · Aspeto inspirado na referência

**Estado:** APROVADA a 2026-12-23 (main `13b58ba`), com A em Q1 a Q4 e as condições da secção 2. Blocos P2A → P2B → P2C → P3 → P4A → P4B → P4C (o P4A, pedido a 2026-12-27, entrou antes da folha do orçamento, que passou de P4 a P4B). **Sem migração, sem RPC, sem pacotes e sem permissões.** Decisão: [`0029`](../decisions/0029-barra-com-mais-central.md).

**Executor:** Claude Opus, a pedido do utilizador (2026-12-23). Um bloco só passa para o Kilo Code se o utilizador o disser; nesse caso, DeepSeek V4.1 Flash 1214 (`deepseek/deepseek-v4.1-flash-1214`) e, depois de duas falhas, GLM-5.3 (`z-ai/glm-5.3`).

**Commit base:** preenchido pelo executor no relatório de cada bloco. Antes de alterar qualquer ficheiro, correr `git rev-parse HEAD` e `git status --porcelain`; se o working tree não estiver limpo, PARAR e registar.

**Objetivo:** barra inferior azul com um "+" ao centro num entalhe arredondado, menu lateral com o resumo do mês, Painel com títulos em dois níveis e uma folha do orçamento com o que sobra.

**Dados privados:** o repositório é público. Nos testes, exemplos e relatórios, só valores fictícios.

## Pré-requisito 0
Cumprido a 2026-12-23: `main` local igual a `origin/main` em `13b58ba`, árvore limpa, "Build APK" e "Deploy web" desse commit com sucesso.

## 0. O que existe (confirmado no código a 2026-12-23)
### Respostas da inspeção
- **(a) Barra inferior:** aparece em Painel, Lista, Histórico e Artigos. Não aparece em **Comparar preços**, Importar e exportar e Definições (`noBarra < 0`, `shell.dart:345`). O detalhe da compra e "Concluir compra" abrem dentro do shell, por isso a barra continua à vista por baixo deles.
- **(b) Botões flutuantes:** "Importar talão" no Painel e no Histórico; "Novo artigo", "Nova categoria" ou "Nova loja" em Artigos (`artigos_page.dart:259`); nenhum na Lista. **O de Artigos entra em conflito com o "+":** a 360 px, "Nova categoria" tem cerca de 167 px de largura e chega ao centro do ecrã, 12 px abaixo do topo do "+". Tem de subir.
- **(c) Rodapé da Lista:** **não tem margem.** Tem 12 px por baixo dos botões e o "+" sobe 28 px: taparia 16 px de "Concluir compra". Precisa de 36 px.
- **(d) Sincronização:** há um estado legível: `estadoSyncProvider` → `EstadoSync` (`online`, `pendentes`, `comErro`). A `FaixaSync` já o escreve em texto e as Definições dizem "Tudo enviado".
- **(e) Previsão:** `PrevisaoFechoCartao` (`painel_page.dart:148`) e `comprasPrevisaoProvider` estão como descrito no pedido.
- **(f) Folha do "+":** "Talão em PDF", "Fotografar talão" e "Talão da galeria" (estas duas só no Android), "Outro ficheiro" e "Preço visto na loja". É aberta por `_abrirAtalhos` a partir de `botaoImportarTalao` (Painel e Histórico) e do botão do menu lateral.

### Factos que o pedido não previa
Verificados no código do Flutter 3.47.5 e num protótipo fora do repositório.
1. **Entalhe:** o `CircularNotchedRectangle` não arredonda os cantos de cima da barra e tem ombros mais fechados. É preciso um `NotchedShape` próprio (D2).
2. **Teclado:** com o teclado aberto, um botão `centerDocked` sobe e fica por cima da lista. Tem de sair (D4).
3. **Folhas:** quatro folhas (`folha_detalhe.dart`, `folha_sugestao.dart`, `folha_texto_lista.dart` e "Adicionar artigo") abrem dentro do shell. O "+" ficaria por cima delas e tocável (D6).
4. **Leitura em voz alta:** sem ordem explícita, o "+" é lido antes de "Painel". Com `OrdinalSortKey` a ordem fica certa (D5).
5. **Letra grande na barra:** a `NavigationBar` de hoje limita os nomes a 130 % (`_kMaxLabelTextScaleFactor`). Numa barra nossa, a 360 px e com o "+" ao meio, "Histórico" cabe até 130 % com espaço "Normal" e até 100 % com "Amplo" (72 px por nome). Ver Q3.
6. **Itens do menu:** o `NavigationDrawerDestination` tem altura fixa e o nome não pode ocupar duas linhas. É preciso um item próprio (D8).
7. **Títulos do Painel:** hoje são só "Por loja", "Por categoria", etc.; não existe "Por loja · Este mês" num título de secção.
8. **Voltar nos ecrãs sem barra:** o botão do Painel está no cabeçalho, e o cabeçalho sai do ecrã ao rolar em Comparar preços (`encolheAoRolar`) e em qualquer ecrã com menos de 500 px de altura (D18).
9. **"Este mês" repetido:** se esse texto aparecesse também nos títulos, `find.text('Este mês')` deixava de ser único e partia um teste da Fase 32, que não pode mudar (D11).
10. **Orçamento só por categorias:** sem total do mês não há anel no herói. A folha precisa de uma segunda entrada (D16).

## Impacto (grafo e pesquisa)
- `shell.dart`: `AppShell` é usado pelo router e por `shell_test`, `lista_test`, `comparar_page_test` e `folha_preco_visto_test`. `Pagina` é usada pelos 7 ecrãs. `botaoImportarTalao` só pelo Painel, pelo Histórico e por dois testes.
- `tema.dart`: `CoresCabaz` é usado em toda a app; só ganha um campo.
- `providers.dart`, repositórios, base local, entidades e migrações: **não mudam**.

## 1. Decisões
### Barra e "+"
- **D1 · Barra:** `BarraInferior` (`BottomAppBar`), só em ecrã estreito e nos quatro ecrãs de hoje. Cor: token novo `CoresCabaz.barraInferior`, `#0B3E9C` no claro e `#0B3A8C` no escuro (o mesmo azul do cabeçalho escuro). Ícones e nomes em `sobreGradiente`: branco a 9,6:1 e 10,5:1. Ativo: distingue-se pela **forma** (pílula à volta e ícone preenchido em vez de contorno), além do nome a `w700`; vale também quando só há ícones. Pílula em `brancoSobreAzul25` (branco por cima a 5,0:1 e 5,3:1). Raio de cima: `CoresCabaz.raioBarra = 18`.
- **D2 · Entalhe:** `EntalheBarra extends NotchedShape`, só com arcos tangentes: cantos de 18, ombros de 12 e margem de 6 à volta do "+". Não há nenhum bico.
- **D3 · "+":** `FloatingActionButton` circular de 56 px, `heroTag: null`, `primary`/`onPrimary`, `centerDocked`. Chama `_abrirAtalhos`, sem retirar nem reordenar opções. Texto do botão: Q1.
- **D4 · Quando não há "+":** ecrã largo, ecrãs sem barra (incluindo Comparar) e com o teclado aberto (`viewInsets.bottom > 0`).
- **D5 · Leitura:** cada destino é um só nó com `button`, `selected` e 48 px de toque. Ordem: Painel, Lista, "+", Histórico, Artigos.
- **D6 · Nada tapado:** `ShellScope.folgaMais` = 36 (28 que o "+" sobe + 8) **só enquanto o "+" está visível**; 0 com o teclado aberto, em ecrã largo e nos ecrãs sem barra. Não sobra espaço vazio. As quatro folhas do facto 3 passam a `useRootNavigator: true`. Por isso o erro de "Adicionar artigo" passa a aparecer dentro da folha: um aviso no rodapé do ecrã ficaria escondido atrás dela.
- **D7 · `botaoImportarTalao` sai.** O `ShellScope.importarTalao` fica, e passa a existir também no ecrã largo, porque a folha do orçamento (P4) o usa.

- **D18 · Voltar nos ecrãs sem barra:** em Comparar preços, Importar e exportar e Definições, a linha do título (☰, botão do Painel e título) fica sempre fixa em cima no ecrã estreito. Quando o cabeçalho rola, só rolam os filtros e a pesquisa. No ecrã largo, o menu fixo está sempre à vista.
- **D19 · Recuar do Android:** com uma folha aberta, o botão ou gesto de recuar fecha só a folha e o separador não muda.

### Menu lateral
- **D8 · Item próprio:** `ItemMenu`, com altura mínima de 52 px que cresce com o texto, ícone, pílula e `w700` no ativo. Um só nó com `button` e `selected`. Fica dentro do `NavigationDrawer`, que aceita qualquer widget.
- **D9 · Cabeçalho e linha final rolam com o menu.** Fixos, transbordavam com o telemóvel deitado e letra grande.
- **D10 · Ligação aos dados:** o `AppShell` continua sem Riverpod. Recebe `resumoMenu` e `estadoMenu` como widgets, a partir do router, como já faz com `faixa` e `acaoMenu`.

### Painel
- **D11 · Contexto dos títulos:** com "Este mês", o contexto é "Em dezembro" (facto 9; igual ao "Gasto em dezembro" do herói). O texto sai sempre do período escolhido, segundo a tabela abaixo. Vale para as quatro secções de `_seccao`; os cartões da previsão e do orçamento não mudam (fora o D16).

  | Período | Regra | Hoje = 23/12/2026 | Hoje = 15/01/2027 |
  |---|---|---|---|
  | Este mês | "Em" + mês | Em dezembro | Em janeiro |
  | Últimos 3 meses | "De" + primeiro + "a" + último mês | De outubro a dezembro | De novembro de 2026 a janeiro de 2027 |
  | Últimos 12 meses | igual | De janeiro a dezembro | De fevereiro de 2026 a janeiro de 2027 |
  | Este ano | "Em" + ano | Em 2026 | Em 2027 |
  | Todo o histórico | "Desde" + mês e ano do primeiro mês com dados | Desde julho de 2025 | Desde julho de 2025 |

  O ano aparece nos dois meses quando o intervalo apanha dois anos; dentro do ano atual não aparece. O Painel não deixa escolher um só mês de outro ano: esses meses só entram nos intervalos. Função pura `contextoPeriodo(Periodo, DateTime hoje, DateTime? primeiroMes)`, com um teste por célula da tabela.
- **D12 · `ValorDestaque`:** euros no tamanho pedido e ",45 €" a 50 %, alinhados em cima, num `Wrap` (se não couber, os cêntimos descem). Parte o texto de `formatarCent` na vírgula; não formata por si. Nasce no P2C, porque o menu é o primeiro a usá-lo.
- **D13 · Percentagem por loja:** `(cent * 100 / total).round()`, ou "<1 %" se for maior que 0 e arredondar a 0. A soma pode dar 99 ou 101.
- **D14 · Barras do "Gasto por mês":** gradiente da cor para a mesma cor com 10 % de branco. Contra a pista: secondary 3,92 → 3,31 e primary 5,19 → 4,25 no claro; 4,75 ou mais no escuro. Com 20 % de branco, a secondary descia para 2,81. A lista da 0021 mantém-se.

### Folha do orçamento
- **D15 · Anel do herói:** passa a botão no P4, junto com a folha que abre (no P3 seria um botão sem destino). Indicador: `Icons.chevron_right` ao lado do anel.
- **D16 · Segunda entrada:** o título "Orçamento" do cartão, com chevron, também abre a folha quando o mês tem orçamento.
- **D17 · Previsão:** a folha usa as mesmas funções do cartão, extraídas em `previsao_fecho.dart`. `previsao_logica.dart` e `test/painel/previsao_*_test.dart` não mudam.

## 2. Perguntas respondidas (2026-12-23: A em todas)
- **Q1 A · Nome do "+":** "Adicionar talão ou preço" (rejeitada: "Importar talão", que não diz que também se regista um preço).
- **Q2 A · Nomes do menu em duas linhas:** sim, no ecrã estreito e no largo (rejeitada: deixar o corte com "…").
- **Q3 A · Nomes da barra que não cabem:** ficam só os ícones, maiores (rejeitada: limitar a letra a 130 %).
- **Q4 A · Título da lista de artigos:** manter "Artigos com mais gasto" (rejeitada: "Mais comprados"; a ordem é pelo dinheiro gasto).

**Condições do utilizador:**
1. Q3: decide a largura medida dos nomes, nunca uma percentagem fixa. Se um não couber, escondem-se todos. Cada ícone mantém o nome para o leitor de ecrã e ao manter premido. O ativo distingue-se também pela forma (D1).
2. Os 36 px só existem com o "+" visível (D6).
3. Recuar com uma folha aberta fecha só a folha (D19), com teste.
4. O contexto dos títulos sai do período escolhido (tabela do D11).
5. Os ecrãs sem barra têm sempre uma forma visível de voltar (D18).
6. P2A: parar no fim, com capturas a 360 px em claro e escuro, com letra a 100 % e 200 %. Os testes da Fase 32 não mudam.

## 3. Blocos

### P2A · Barra, entalhe e "+" [x] (commit local `301ddaf`)
**Ficheiros:** `lib/core/tema.dart`; novo `lib/features/shell/entalhe_barra.dart`; novo `lib/features/shell/barra_inferior.dart`; `lib/features/shell/shell.dart`; `lib/features/painel/painel_page.dart` e `lib/features/historico/historico_page.dart` (só tirar a linha `botao:`). Testes: novo `test/barra_inferior_test.dart`, `test/shell_test.dart`, `test/folha_preco_visto_test.dart`, `test/tema_test.dart`.

**Tarefas:**
1. `tema.dart`: `Cores.barraInferior` e `Cores.barraInferiorEscura`; campo `barraInferior` no `CoresCabaz` (construtor, `claro`, `escuro`, `copyWith`, `lerp`, `==`, `hashCode`); `raioBarra = 18.0`. Tirar o `navigationBarTheme`, que fica sem uso.
2. `entalhe_barra.dart`: `EntalheBarra` com esta geometria, já testada no protótipo (`r` = raio do entalhe, `cy` = centro do "+" em relação ao topo da barra):
   ```dart
   final r = guest.width / 2;
   final cx = guest.center.dx, cy = guest.center.dy - host.top;
   final h = ombro - cy, s = r + ombro;            // ombro = 12
   final d = sqrt(s * s - h * h);                  // só se s > h.abs()
   final tx = d * r / s, ty = cy + h * r / s;
   // linha até (cx - d, topo); arco de raio ombro até (cx - tx, topo + ty);
   // arco de raio r, clockwise: false, até (cx + tx, topo + ty);
   // arco de raio ombro até (cx + d, topo).
   ```
   Sem `guest`, ou se não tocar na barra, só os cantos arredondados.
3. `barra_inferior.dart`: `BarraInferior({required int selecionado, required ValueChanged<int> aoEscolher})`. `BottomAppBar` com `shape: EntalheBarra()`, `notchMargin: 6`, `elevation: 0`, `padding: EdgeInsets.zero`. Dois destinos, 72 px livres ao centro, dois destinos (`Expanded`).
   - Medir os quatro nomes com `TextPainter` no estilo do ativo (`w700`), com o `textScaler` e os espaçamentos de `MediaQuery.maybeLetterSpacingOverrideOf`, `maybeWordSpacingOverrideOf` e `maybeLineHeightScaleFactorOverrideOf`. Se algum não couber na sua largura, nenhum aparece e os ícones passam de 24 a 28 px (Q3 A), com `Tooltip` (`excludeFromSemantics: true`).
   - Altura: a do conteúdo, no mínimo 64 px, passada em `height` (por omissão o Flutter fixa 80).
   - `Semantics` de cada destino (D5) com `OrdinalSortKey(n, name: 'barra')`: 0, 1, 3 e 4. O "+" tem o 2.
4. `shell.dart`: usar `BarraInferior` e o "+" (D3, D4); `extendBody` fica falso; tirar `botaoImportarTalao`; `importarTalao` também no ramo largo; `folgaMais` no `ShellScope` (e no `updateShouldNotify`), a 0 sempre que não há "+"; linha do título fixa nos ecrãs sem barra (D18); corrigir os comentários que falam do botão antigo.
5. Tirar o botão do Painel e do Histórico.

**Testes que mudam (o widget que verificavam deixou de existir):**
- `shell_test.dart`: `NavigationBar`/`NavigationDestination` → `BarraInferior`; a posição de "Importar talão" passa a ser a do "+" ao centro nos quatro ecrãs; "o '+' central da barra deixou de existir" passa a verificar que existe (0029); o contorno de cima passa a verificar cor e forma. "O botão flutuante esconde-se ao rolar" fica igual.
- `folha_preco_visto_test.dart`: só o arranque do teste "o atalho 'Preço visto na loja' do '+' abre a folha" (tirar `botaoImportarTalao`, tocar no "+").
- Na letra de teste, cada carácter tem a largura do tamanho: a 400 px os nomes não cabem. Tocar pelo ícone, ou usar 560 px como o teste atual.

**Testes novos (`barra_inferior_test.dart`)**, com `assets/fonts/InstrumentSans.ttf` carregado por `FontLoader('Roboto')`:
- a 360 px, os quatro nomes numa linha a 100 % e 130 %; a 200 %, nenhum nome, ícones de 28 px e os nomes na semântica;
- ordem com `tester.semantics.simulatedAccessibilityTraversal()`; `selected` só no ativo; 48 px de toque;
- o "+" abre a folha com as 5 opções no Android e 3 fora dele, pela ordem de hoje; não existe a 800 px, em `/comparar`, `/importar` e `/definicoes`, nem com o teclado aberto; volta ao fechá-lo;
- os nomes dependem da largura medida: com a mesma letra, aparecem num ecrã e não noutro mais estreito; ao manter premido um ícone sem nome, aparece o nome; o ativo tem pílula e ícone preenchido;
- `folgaMais`: 36 com "+"; 0 com teclado, em ecrã largo e sem barra;
- D18: em `/comparar`, `/importar` e `/definicoes`, o botão do Painel continua tocável depois de rolar, com 800 e com 360 px de altura;
- entalhe: ao percorrer o contorno (`computeMetrics`, passo de 0,5 px), a tangente nunca roda mais de 6° entre dois pontos seguidos no topo da barra;
- `tema_test.dart`: `sobreGradiente` sobre `barraInferior` e sobre a pílula ≥ 4,5:1, nos dois temas.

**Capturas:** 360 px, claro e escuro, letra a 100 % e 200 %, com o tipo de letra da app e dados fictícios. Ficam fora do repositório.

**Critérios de aceitação:** D1 a D5, D7 e D18 cumpridos; todas as opções da folha presentes; nenhum uso de `botaoImportarTalao` em `lib/` e `test/`.

### P2B · Nada tapado [x] (portão confirmado a 2026-12-23)
**Ficheiros (uma ou duas linhas em cada, exceto o de "Adicionar artigo"):** `shell.dart` (`Pagina`), `lista_page.dart`, `adicionar_artigo.dart`, `folha_sugestao.dart`, `folha_texto_lista.dart` e `concluir_compra_page.dart` (em `lib/features/lista/`), `lib/features/artigos/artigos_page.dart`, `lib/features/historico/detalhe_compra.dart`, `lib/features/painel/folha_detalhe.dart`. Testes: novo `test/folga_mais_test.dart`; nos existentes, só o necessário.

**Tarefas:**
1. `Pagina._botao`: margem por baixo de `max(0, folgaMais - 16)` (o Flutter já dá 16).
2. `_Rodape` da Lista: margem de baixo `max(12, folgaMais)`.
3. Artigos: as três listas passam de 96 para `96 + folgaMais` por baixo.
4. "Concluir compra" (`ListView`, :237) e `DetalheCompra` (:85): 16 px mais `folgaMais` por baixo. É a única mexida no detalhe; o Histórico não muda.
5. As quatro folhas: `useRootNavigator: true`.
6. `AdicionarArtigoSheet`: o erro de `_criar` aparece na folha, com ícone e texto em `colorScheme.error`, e sai na tentativa seguinte. Primeiro o teste que falha.

**Testes:** a 360 px, com letra a 100 % e 200 %: rodapé da Lista acima do "+", último item de Painel, Histórico e Artigos acima do "+" depois de rolar até ao fim, "Nova categoria" sem tocar no "+", "Gravar compra" acima do "+". Com cada folha aberta, o "+" não é tocável (`hitTestable`), e recuar (`tester.binding.handlePopRoute()`) fecha só a folha, no mesmo separador (D19); vale também para a folha do "+". Com o teclado aberto, o rodapé da Lista volta à margem de 12 px. No ecrã largo, as margens são as de hoje. O teste "360×760 com letra 1,3" da Lista tem de passar **sem mudar os limites**; se falhar, PARAR.

### P2C · Menu lateral e letra grande [x] (portão confirmado a 2026-12-27)
**Ficheiros:** novo `lib/features/shell/menu_lateral.dart` (`ItemMenu`, título de grupo, `EstadoMenu`); novo `lib/features/shell/resumo_menu.dart`; novo `lib/core/valor_destaque.dart`; `shell.dart`; `faixa_sync.dart`; `lib/core/router.dart`. Para as tarefas 7 e 8: novo `lib/core/medir_texto.dart`, `barra_inferior.dart` (usa a mesma medida) e `historico_page.dart`. Testes: novo `test/menu_lateral_test.dart`, novo `test/valor_destaque_test.dart`, `test/shell_test.dart`.

**Tarefas:**
1. `ValorDestaque({required int cent, required TextStyle? estilo})` (D12), algarismos tabulares e um só nó com o valor completo.
2. `ResumoMenu`: `painelProvider((periodo: Periodo.esteMes, lojaId: null))` e `orcamentosProvider`, com `compararOrcamento`. Mostra "Gasto em dezembro", o total, "de X €" e a barra (pista `brancoSobreAzul25`, progresso `anelOk`). Ultrapassado: `anelPassou` e o texto "passou X €". Sem orçamento total: só o total. A carregar, sem dados ou com erro: não ocupa espaço.
3. `faixa_sync.dart`: extrair a escolha do texto e do ícone para uma função partilhada, com "Tudo enviado" (`Icons.cloud_done_outlined`) no caso sem nada a dizer. A `FaixaSync` continua escondida nesse caso e é a única que observa o `sincronizadorProvider`. `EstadoMenu` mostra a linha (48 px, abre `DialogoPendentes`) e nada enquanto o provider não tiver valor.
4. `shell.dart`: menu com o cabeçalho e o conteúdo a rolar (D9). Grupos: "Compras" (Painel, Lista, Histórico), "Preços e artigos" (Artigos, Comparar), "Dados e app" (Importar, Definições), com `header: true`. O divisor antes de Importar fica. Ordem e destinos iguais. No ecrã estreito: com resumo e sem o botão "Importar talão". No largo: com o botão e sem resumo.
5. `rotulo` de Artigos passa a "Artigos e lojas". O título do ecrã já é esse, em `artigos_page.dart`, e não usa este campo.
6. Tirar o `ellipsis` do título, o `SizedBox` de 196 e o `maxLines: 1` (Q2 A). Tirar de `notas.md` a entrada "Fase 32 (portão, 2026-12-23)" sobre o menu.
7. Título "Comparar preços" (visto na P2A): a 360 px com letra a 200 %, parte a meio da palavra ("Compara / r"), porque o ☰ e o botão do Painel lhe tiram largura. Quando a palavra mais comprida do título não couber ao lado dos botões, o título passa para uma linha própria por baixo deles. A letra não encolhe. Vale para todos os títulos da `CabecalhoPagina`.
8. Histórico com letra a 200 % (visto no portão da P2B): o nome da loja é cortado com "…" e o local parte a meio da palavra. Com letra grande, os valores passam para baixo do nome. A 100 % e a 125 % o aspeto não muda.

**Testes que mudam:** contagem de `NavigationDrawerDestination` → `ItemMenu`; `gaveta.selectedIndex` → `selected` na semântica do item. Os 7 destinos continuam a ser percorridos.

**Testes novos:** os 7 títulos a 360 px com letra a 200 % sem partir a meio de uma palavra; ordem dos grupos e destinos; resumo com e sem orçamento, ultrapassado, sem dados e com erro; os quatro estados da sincronização; a 360 e a 1000 px com letra a 200 %, nenhum nome do menu com `didExceedMaxLines` nem transbordos; 640×360 a 200 % sem transbordos; `ValorDestaque` com 0, com milhares e negativo (comparar com `formatarCent`, não com texto fixo).

### P3 · Painel [x] (portão confirmado a 2026-12-27; a primeira prova falhou nos três cartões, ver o Pré-requisito 0 do P4A)
**Ficheiros:** `lib/core/valor_destaque.dart` e `lib/core/medir_texto.dart` (ver o relatório), `painel_page.dart` e `graficos_painel.dart` (em `lib/features/painel/`), `lib/features/estatisticas/grafico_meses.dart`, `lib/core/tema.dart`. Testes: `test/painel_page_test.dart`, `test/graficos_painel_test.dart`, `test/graficos_test.dart`, `test/tema_test.dart`.

**Tarefas:**
1. `HeroiPainel`: o total em `ValorDestaque`.
2. `_seccao(contexto, titulo, conteudo)` (D11): contexto em `bodySmall` e `onSurfaceVariant`, título em `titleMedium` a negrito com `header: true`.
3. `DonutLojas`: percentagem (D13) à direita do valor. Na legenda, nome e valores num `Wrap`: com letra grande, os valores passam para baixo do nome em vez de o partirem. Limite para ficar ao lado do anel: `escala.scale(200)` em vez de 160. Semântica: "Lidl: 123,45 €, 45 %".
4. `GraficoMeses`: `mesAtual` opcional. Barra com cantos redondos e o gradiente do D14 (função em `tema.dart`), num `FractionallySizedBox`. Mês atual em `primary` e nome a negrito; os outros em `secondary`.

**Testes que mudam:** onde se procurava o total do herói com `find.text(formatarCent(...))`, procurar pelo nó de semântica com o mesmo valor; "Lidl: 123,45 €" passa a incluir ", 100 %".

**Testes novos:** contexto e título com "Este mês" e com "Este ano"; percentagens com 1 e 4 lojas, com soma 99 ou 101 e "<1 %"; mês atual destacado; 360 px a 200 % sem transbordos; as duas pontas do gradiente contra a pista ≥ 3:1, nos dois temas. Os testes de `test/painel/` passam **sem alterações**.

### P4A · Coral e fundo areia [x] (portão confirmado no telemóvel a 2026-12-27, em claro e escuro; o Painel também a 125 % e a 200 %)
**Decisão:** [`0030`](../decisions/0030-toque-quente-coral-areia.md). **Relatório:** `fase-33-P4A-report.md`.

**Pré-requisito 0 (feito; prova no telemóvel passou a 2026-12-27):** os cartões "Compras", "Média por compra" e "Poupança" partiam palavras e valores com letra grande.
- **Causa confirmada:** `_kpis` comparava a largura com `escala.scale(100)`. No Android 14 ou mais recente a escala não é linear: a letra pequena quase duplica e 100 fica em 100, por isso os três ficavam sempre na mesma linha.
- **Correção:** a largura mínima é medida (`larguraMaiorPalavra` nos rótulos, `larguraMaior` nos valores, mais as margens). Se um não couber, passam os três a um por linha.
- **Testes:** `test/escala_android.dart` imita a escala do Android; 360 px a 100 %, 125 % e 200 %.
- **"Por loja"** (`escala.scale(200)`): o mesmo teste passou sem alterações; o código ficou igual.

**Ficheiros:** `lib/core/tema.dart`, `lib/features/shell/barra_inferior.dart`, `lib/features/estatisticas/grafico_meses.dart`, `lib/features/painel/painel_page.dart` (só `_seccao`). Testes: `tema_test.dart`, `graficos_test.dart`, `painel_page_test.dart`, `barra_inferior_test.dart`.

**Tarefas:**
1. `CoresCabaz` com `realce`, `sobreRealce`, `realceTexto` e `realceBarra`; fundo areia e neutros quentes, em claro e escuro.
2. "+" em coral; período por cima dos títulos do Painel em coral.
3. "Gasto por mês": mês atual com barra coral, nome a negrito e "este mês, até hoje".

**Confirmado pelo utilizador:** as cores ficam; os cartões ficam só com a sombra, sem contorno.

### P4B · Folha do orçamento [x] (portão confirmado no telemóvel a 2026-12-27)
**Relatório:** `fase-33-P4B-report.md`.

**Prova:** passou a 100 %, 125 % e 200 %, em claro e escuro (abrir, recuar, valores, previsão, botões, editar e o estado ultrapassado). "Sem orçamento" e os limites por categoria só estão provados nos testes.

**Ficheiros:** novo `folha_orcamento.dart`; `previsao_fecho.dart`, `orcamento_cartao.dart`, `graficos_painel.dart` e `painel_page.dart` (todos em `lib/features/painel/`). Testes: novo `test/painel/folha_orcamento_test.dart`, `test/graficos_painel_test.dart`.

**Tarefas:**
1. `previsao_fecho.dart`: extrair a leitura (compras → `calcularPrevisao`) e a escolha de texto, ícone, cor e frase. O cartão fica igual.
2. `orcamento_cartao.dart`: extrair o estado vazio e a função que abre o `DialogoOrcamento`, para os dois usarem. Título "Orçamento" com chevron e 48 px de toque quando há orçamento (D16).
3. `abrirFolhaOrcamento`: folha inferior (`isScrollControlled`, `showDragHandle`, `useSafeArea`, `useRootNavigator: true`); no ecrã largo, `Dialog` até 480 px. O conteúdo rola e lê os providers, para se atualizar depois de editar.
   - Título: "Orçamento de dezembro" / "Total do mês".
   - Anel: `min(largura disponível, escala.scale(190))`, traço de 8. Ao centro, o que sobra em `ValorDestaque`; por baixo do anel, "disponíveis de X €". Ultrapassado: anel cheio em `error` e "passou X €" ao centro. Sem total do mês: em vez do anel, "Sem total definido para dezembro."
   - Previsão: "Previsão ≈ X €" (espaço que não parte, `\u00A0`) e o estado com ícone e texto. Sem base, sem rede ou com erro: nada. Sem total: só a primeira parte.
   - Dois botões redondos com nome por baixo, cada um um só nó: "Importar talão" (fecha a folha e chama o `importarTalao`, lido do `ShellScope` **antes** de abrir) e "Editar orçamento".
   - "Por categoria" / "Limites": mini-anel de 30 px na cor da categoria, nome, "X € de Y €", e "sobram X €" ou o rótulo "passou X €" (`errorContainer`/`onErrorContainer`). Num `Wrap`, para a letra grande.
   - Sem orçamento no mês: o estado vazio do cartão.
4. `HeroiPainel`: `aoTocarAnel`. O anel e o chevron num `InkWell` com `Material` transparente (sem ele, o toque não se vê sobre o gradiente), 48 px e "Orçamento: N % gasto. Abrir orçamento". Sem `aoTocarAnel`, o rótulo de hoje.

**Testes:** dentro, ultrapassado, só com categorias e sem orçamento; os três estados da previsão e sem base; "Importar talão" abre os atalhos; editar atualiza a folha aberta; tocar no anel e no título; folha a 400 px e diálogo a 1000 px; 360 px a 200 % sem transbordos. `test/painel/previsao_*_test.dart` e `test/painel_orcamento_test.dart` passam **sem alterações**.

### P4C · Recuar, faixa dos botões e anel [x] (portão confirmado no telemóvel a 2026-12-27)
**Relatório:** `fase-33-P4C-report.md`.

1. **Recuar:** fora do Painel, recuar vai para o Painel; no Painel sai da app. O que estiver aberto (menu, folha, diálogo, página por cima) fecha-se primeiro. `PopScope` no `AppShell`.
2. **Faixa dos botões do Android:** transparente e sem o véu de contraste; ícones escuros sobre areia ou creme, claros no tema escuro ou sobre a barra azul. `estiloBarrasSistema` em `tema.dart`.
3. **Anel do Painel:** o diâmetro é medido com o texto (70 px no mínimo); com letra grande, se não couber ao lado do total, passa para baixo.

### Portão [ ] (telemóvel confirmado a 2026-12-27; falta a web)
**Revisor:** diff e verificação de cada bloco, `flutter build web` e APK release. Web (`flutter run -d chrome`): claro e escuro, abaixo e acima de 800 px.
**Utilizador, no telemóvel (APK por cima, `adb install -r`):**
1. Em Comparar preços, rolar até ao fim e voltar pelo botão do Painel. Com uma folha aberta, recuar e confirmar que só fecha a folha.
2. Painel, Lista, Histórico e Artigos em claro e escuro, com letra a 100 % e 200 % e "Espaço do texto" em Amplo.
3. Tocar no "+" e confirmar as cinco opções. Abrir "Adicionar artigo" na Lista e confirmar que o "+" não fica por cima.
4. Pesquisar em Artigos e confirmar que o "+" desaparece com o teclado.
5. Abrir o menu a partir de dois ecrãs. Tocar no anel. Rodar o telemóvel.
6. Em modo avião, abrir o menu: resumo com os dados guardados, ou escondido, sem erro.

Só depois de confirmado o portão se faz o push.

## 4. Restrições (para o executor)
- Ler `AGENTS.md`, este ficheiro e `docs/ESTADO.md`; depois só os ficheiros do bloco. `graphify explain`/`query` antes de pesquisar.
- Fazer só o bloco pedido e PARAR no fim.
- Proibido alterar ficheiros fora da lista do bloco, salvo se indispensável para os critérios (justificar no relatório).
- **Não alterar:** `folha_preco_visto.dart`, `ler_codigo.dart`, `preco_visto_logica.dart`, `previsao_logica.dart`, `lib/data/`, `lib/domain/`, Definições, Importar e exportar.
- Filtros em menus, nunca chips. Nenhuma cor, raio ou espaçamento solto: `CoresCabaz`, `Cores` ou `ColorScheme`.
- Nunca encolher nem cortar texto (`FittedBox`, `textScaler` limitado, `ellipsis` em valores).
- Nenhum teste apagado, saltado ou enfraquecido. Só mudam os indicados em "Testes que mudam"; se outro falhar, PARAR e registar.
- Proibido: pacotes, migrações, RPC ou permissões novas; `git push`/`reset`; mudar de branch; commit do código antes de o utilizador ver o bloco; qualquer comando com `-d <telemóvel>`.
- Não inventar APIs. Se o código não bater certo com este plano, PARAR e registar.
- Um bug que bloqueie o bloco seguinte entra nele como "Pré-requisito 0". Os outros só se listam.

## 5. Verificação (em cada bloco)
```
dart format --set-exit-if-changed lib test
flutter analyze
flutter test --reporter compact
graphify update .
```

## 6. Documentação (em cada bloco)
`docs/architecture/mapa.md` (ficheiros novos e `botaoImportarTalao`), `docs/ESTADO.md` e a marca do bloco neste plano. No P2A, também uma linha na decisão 0016 a apontar para a 0029.

## 7. Relatório obrigatório
`docs/planning/fase-33-<bloco>-report.md` (por exemplo `fase-33-P2A-report.md`), com:
0. commit base (`git rev-parse HEAD` e `git status --porcelain` antes de começar);
1. ficheiros criados e alterados (e porquê, se fora da lista);
2. comandos executados com a saída real colada;
3. critérios de aceitação e testes do bloco: cumprido / não cumprido, um a um;
4. testes existentes que mudaram, com o antes e o depois;
5. ecrãs afetados indiretamente, limitações, dúvidas e desvios ao plano;
6. bugs vistos fora do âmbito (só listar).
