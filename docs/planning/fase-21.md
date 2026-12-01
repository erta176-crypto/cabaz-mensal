# Fase 21 · Leitura confortável

**Estado:** concluída (portão confirmado pelo utilizador a 2026-12-01). Plano aprovado pelo utilizador a 2026-12-01, com a opção A em Q1, Q2 e Q3 (em baixo). Pedido do utilizador: uma app mais fácil de ler para quem tem dislexia, depois da Fase 20. Três partes:
1. cartões sem branco puro;
2. estado ativo marcado por mais do que a cor (contorno ou ✓);
3. opção de espaçamento do texto nas Definições.

Blocos A → B1 → B2 → C. A, B1 e B2 são do executor; o C (portão) é do revisor e do utilizador.

| Bloco | O quê | Modelo executor | Porquê |
|---|---|---|---|
| A | Cores e estado ativo | DeepSeek V4.1 Flash 1017 | 6 ficheiros, só UI e tema, sem dados |
| B1 | Preferência "Espaço do texto" guardada | GLM 5.3 | mexe na persistência local (`base_local.dart`) e em peças partilhadas (domínio e providers) |
| B2 | Aplicar o espaço e menu nas Definições | DeepSeek V4.1 Flash 1017 | 6 ficheiros, uma camada (UI), segue o padrão do menu Tema |

**Commit base (cada bloco):** preenchido pelo executor. Antes de alterar qualquer ficheiro, correr `git rev-parse HEAD` e `git status --porcelain`. Se o working tree não estiver limpo, PARAR e registar no relatório.

## Questões (aprovadas a 2026-12-01: A em Q1, Q2 e Q3)
- **Q1 · Cor dos cartões no tema claro.**
  - Opção A — creme suave `#FDFBF5`. Vantagem: tira o brilho do branco, como recomendam os guias para dislexia. Desvantagem: obriga a escurecer um pouco o âmbar e o verde das categorias (D2) para manter o contraste.
  - Opção B — branco-sujo neutro `#FBFBFA`. Vantagem: muda menos o aspeto. Desvantagem: quase não se nota a diferença do branco.
  - Recomendação: **A**.
- **Q2 · Onde marcar o estado ativo com ✓ ou contorno.**
  - Opção A — só onde o estado fica à vista: o menu das pílulas do cabeçalho (✓), a compra aberta no Histórico em ecrã largo (contorno) e o menu lateral (negrito). Vantagem: 3 sítios, uma peça partilhada (`FiltroPilula`). Desvantagem: os outros menus (`DropdownButtonFormField` e menus "⋮"; 37 usos em 16 ficheiros, contando com a pílula) continuam a marcar a escolha só com um fundo leve quando abertos.
  - Opção B — também todos esses menus. Vantagem: tudo igual. Desvantagem: mexe em cerca de 15 ficheiros; seria uma fase própria.
  - Recomendação: **A**. Nos menus suspensos, o valor escolhido já está escrito no campo fechado.
- **Q3 · Valores do "Amplo".** Linhas a 1,5 × a letra, +1,5 px entre letras e +3 px entre palavras. A altura 1,5 é a do critério 1.4.12 do WCAG; o espaço entre letras fica perto dos 0,12 em desse critério (1,7 px a 14 px); entre palavras fica o dobro do das letras, porque os guias para dislexia pedem mais espaço entre palavras do que entre letras. Recomendação: estes valores; ajustam-se no portão se for preciso.

## Pré-requisito 0
Nenhum. A Fase 20 ficou concluída e publicada a 2026-12-01 (`17ad02e`).

## 0. Contexto (confirmado a 2026-12-01, main `17ad02e`)

### Cores
- `lib/core/tema.dart:21`: `Cores.fundo = Color(0xFFFFFFFF)`. No tema claro é usado em `surface`, `surfaceContainerLowest`, `surfaceContainerLow` (`_esquema`, linhas 272 a 276) e em `CoresCabaz.claro.fundoFiltro` (linha 128). Os cartões, o menu lateral, os diálogos e os campos usam `surfaceContainerLow` (`construirTema`, linha 352: `superficieCartao`). Fora do `tema.dart`, `Cores.fundo` não é usado (`estatisticas/cores.dart:44` tem o seu próprio `branco`, para o texto sobre as cores das lojas; fica).
- O tema escuro não tem branco puro (cartões `#1A1F27`, texto `#E4E7EC`). Não muda.
- Contrastes calculados pelo revisor (WCAG) contra o creme `#FDFBF5`:

  | Cor | Hoje | Contra `#FFFFFF` | Contra `#FDFBF5` | Mínimo |
  |---|---|---|---|---|
  | `Cores.ambar` (`tertiary`) | `#B06000` | 4,65 | **4,49** | 4,5 (texto) |
  | `Cores.categoriaVerde` (realce) | `#34A853` | 3,06 | **2,95** | 3 (barras) |
  | `Cores.ambar` novo | `#A85C00` | — | 4,84 (4,58 sobre o `fundo` `#F2F5FA`; branco por cima: 5,00) | 4,5 |
  | `Cores.categoriaVerde` novo | `#2E9C4B` | — | 3,40 | 3 |
  | `textoSecundario` `#5F6368` | | 6,05 | 5,85 | 4,5 |
  | `verde` (`ok`) `#1E7E34` | | 5,14 | 4,96 | 4,5 |

  Por isso a D2 escurece o âmbar e o verde das categorias.
- Testes: `test/tema_test.dart` (contrastes ≥ 4,5 por pares, linhas 18 a 82; valores fixos no teste "paleta azul do plano", linhas 117 a 133, que esperam `0xFFFFFFFF` e `0xFFB06000`) e `test/graficos_test.dart:120` ("realce ≥ 3:1 contra o cartão").

### Estado ativo
- `lib/features/shell/filtro_pilula.dart:44-52`: o menu da pílula é um `PopupMenuButton<int>` com `initialValue` e `PopupMenuItem`s. O Flutter só pinta o item atual com `Theme.highlightColor` (cor, mais nada). O Flutter tem `CheckedPopupMenuItem` (`checked: true` mostra o ícone `Icons.done`), confirmado no SDK 3.47.5 (`material/popup_menu.dart:548`). A pílula é usada no Painel, Histórico, Lista e Artigos.
- `lib/features/historico/historico_page.dart:449-457` (`_linhaCompra`): em ecrã largo, a compra aberta à direita só se distingue pelo fundo `secondaryContainer`.
- `lib/core/tema.dart:400-421` (`navigationDrawerTheme`): o item escolhido do menu lateral tem a pílula `primaryContainer` e `FontWeight.w500`. A barra de baixo (`navigationBarTheme`, linha 389) já usa `w700`.
- Ficam como estão: o mini-gráfico do Histórico (`grafico_historico.dart`; barra cheia contra 25 %, com `Semantics(selected:)`), a barra de baixo (pílula e negrito) e os menus suspensos (Q2).

### Espaço do texto
- O tema do aparelho já segue este padrão, que o B1 e o B2 copiam:
  - `ModoTema` (`lib/domain/preferencias.dart:6`);
  - `temaProvider` e `TemaNotifier` (`lib/data/providers.dart:89-111`), guardado na tabela `estado`, chave `tema`;
  - `MenuTema` (`lib/features/shell/tema_controlos.dart:28`), na secção "Aparência" das Definições (`lib/features/definicoes/definicoes_page.dart:160-162`);
  - `BaseLocal.limparTudo` (`lib/data/local/base_local.dart:157-161`) apaga a tabela `estado` menos a chave `tema`; `limparCache` só apaga `cursor:%` e `painel:%`.
- O Flutter 3.47.5 tem `MediaQuery.applyTextStyleOverrides({lineHeightScaleFactorOverride, letterSpacingOverride, wordSpacingOverride, paragraphSpacingOverride, child})` (`widgets/media_query.dart:1404`), e `MediaQuery.maybeLetterSpacingOverrideOf(context)` (linha 2189) e afins para ler. Os valores aplicam-se a todos os `Text`, `SelectableText` e `EditableText` por baixo, mesmo com estilos próprios. O espaço entre letras e entre palavras é em píxeis lógicos; a altura é um múltiplo do tamanho da letra. Não chegam ao texto pintado à mão com `TextPainter` (o centro do donut do Painel, os eixos do `GraficoPreco`).
- `lib/app.dart:31`: `builder: (_, filho) => CamadaBloqueio(child: filho!)`. O `MaterialApp` já põe um `MediaQuery` por cima do `builder`.
- Testes: `test/tema_preferencia_test.dart` (o padrão do `TemaNotifier` e do `limparTudo`), `test/tema_controlos_test.dart` (helper `abrir`, linha 34), `test/painel_page_test.dart` (helper `abrir`, linha 92) e `test/historico_page_test.dart` (helper `abrir`, linha 136, com `letra`).

## 1. Decisões (registar em `docs/decisions/0022-leitura-confortavel.md` no bloco A)
- **D1.** No tema claro, os cartões, o menu lateral, os diálogos, os campos, a barra de baixo e as pílulas do cabeçalho deixam de ser branco puro: `Cores.fundo` passa a `#FDFBF5` (creme suave). O fundo dos ecrãs (`#F2F5FA`) e o tema escuro não mudam.
- **D2.** Para manter os contrastes com o creme: `Cores.ambar` passa a `#A85C00` e `Cores.categoriaVerde` a `#2E9C4B`. O âmbar passa também a ter ≥ 4,5:1 sobre o fundo dos ecrãs (4,58), o que fecha a ressalva da decisão 0016.
- **D3.** O menu das pílulas do cabeçalho marca a opção atual com ✓ (`CheckedPopupMenuItem`), além do fundo.
- **D4.** Histórico em ecrã largo: a compra aberta tem, além do fundo, um contorno de 2 px na cor `primary` e é anunciada como selecionada (`Semantics(selected: true)`).
- **D5.** Menu lateral: o item escolhido passa a negrito `w700`, como na barra de baixo.
- **D6.** Os menus suspensos, o mini-gráfico do Histórico e a barra de baixo ficam como estão (Q2).
- **D7.** Nova preferência do aparelho "Espaço do texto", com "Normal" (por omissão) e "Amplo". Não sincroniza e fica depois de sair da conta, como o tema. Fica na tabela `estado`, chave `espacamento`.
- **D8.** "Amplo" envolve a app em `MediaQuery.applyTextStyleOverrides` com linhas a 1,5 × a letra, +1,5 px entre letras, +3 px entre palavras e `paragraphSpacingOverride: null` (Q3). Fica por cima da `CamadaBloqueio`, para valer também no ecrã de bloqueio. "Normal" não envolve nada, para não tapar o que o sistema já pedir.
- **D9.** Nas Definições → Aparência, por baixo do "Tema", um menu suspenso "Espaço do texto" com "Normal" e "Amplo".

## 2. Impacto (graphify e pesquisa, 2026-12-01)
- `lib/core/tema.dart`: o `construirTema` é usado pela app e por quase todos os testes de widgets. A D1 muda a cor de todos os cartões da app; a D2 muda o âmbar de todo o tema claro (`tertiary`: avisos do orçamento, padaria e pastelaria) e o verde das frutas e legumes. Os testes comparam com as constantes `Cores.*`, por isso só os valores fixos do `tema_test.dart` mudam.
- `lib/features/shell/filtro_pilula.dart`: Painel, Histórico, Lista e Artigos.
- `lib/domain/preferencias.dart`: importado por providers, app, Lista, Definições e testes. O B1 só acrescenta um `enum`.
- `lib/data/providers.dart`: o B1 só acrescenta um provider ao lado do `temaProvider`.
- `lib/data/local/base_local.dart`: o `limparTudo` é chamado ao sair da conta e ao apagar tudo (`definicoes_page.dart`) e nos testes `bloqueio_test`, `camada_bloqueio_test` e `tema_preferencia_test`. Sem mudanças nas tabelas drift nem no `.g.dart`.
- `lib/app.dart`: só o `main.dart` o usa.

## 3. Blocos

### A · Cores e estado ativo [x] (2026-12-01)
**Estado:** feito a 2026-12-01; ver `fase-21-A-report.md`. Revisto e aprovado pelo revisor no mesmo dia: format sem alterações, analyze sem problemas, 780 testes a passar e 1 saltado (já o estava). A ressalva (`Semantics(selected: false)` também nas linhas do ecrã estreito) foi corrigida pelo revisor a pedido do utilizador, com teste (`de6ecb1`).
**Modelo executor:** DeepSeek V4.1 Flash 1017.

**Ficheiros afetados**
- `lib/core/tema.dart`: `Cores.fundo`, `Cores.ambar`, `Cores.categoriaVerde` (D1, D2); comentários das linhas 5 e 6 ("fundo e cartões brancos" → creme); `navigationDrawerTheme.labelTextStyle` (D5).
- `lib/features/shell/filtro_pilula.dart`: `_FiltroPilulaState.build`, o `itemBuilder` (D3).
- `lib/features/historico/historico_page.dart`: `_linhaCompra` (D4).
- `test/tema_test.dart`, `test/filtro_pilula_test.dart`, `test/historico_page_test.dart`.
- `docs/decisions/0022-leitura-confortavel.md` (novo), `docs/ESTADO.md` e este ficheiro.

**Tarefas**
1. **T1.** Ler o `AGENTS.md` (Segurança, Código, UI/UX), este plano por completo e os ficheiros da secção 0, nas linhas indicadas. Antes de qualquer grep, usar o graphify (`graphify explain "CoresCabaz"`, `graphify explain "FiltroPilula"`, `graphify explain "_linhaCompra"`).
2. **T2.** `tema.dart`:
   - `Cores.fundo = Color(0xFFFDFBF5)`, `Cores.ambar = Color(0xFFA85C00)`, `Cores.categoriaVerde = Color(0xFF2E9C4B)`;
   - comentário de `Cores` e de `fundo` a dizer creme suave (decisão 0022);
   - no `navigationDrawerTheme`, `FontWeight.w500` → `FontWeight.w700`.
   Nada mais muda no tema.
3. **T3.** `filtro_pilula.dart`: no `itemBuilder`, trocar `PopupMenuItem(value: i, child: Text(...))` por `CheckedPopupMenuItem(value: i, checked: i == valores.indexOf(widget.valor), child: Text(...))`. Manter o `initialValue`. Não mexer na pílula fechada.
4. **T4.** `historico_page.dart`, `_linhaCompra`: quando `selecionada`, o `Material` passa a ter `shape: RoundedRectangleBorder(side: BorderSide(color: esquema.primary, width: 2), borderRadius: BorderRadius.circular(8))` (sem contorno quando não está selecionada) e o conjunto fica dentro de `Semantics(selected: selecionada, child: ...)`. O fundo `secondaryContainer` fica.
5. **T5.** Testes:
   - `tema_test.dart`, "paleta azul do plano": `tertiary` → `0xFFA85C00`, `surface` e `surfaceContainerLow` → `0xFFFDFBF5`. Estas mudanças vêm da decisão 0022, não enfraquecem o teste.
   - `tema_test.dart`, teste novo "sem branco puro nas superfícies do tema claro": `surface`, `surfaceContainerLowest`, `surfaceContainerLow` e `fundoFiltro` são diferentes de `0xFFFFFFFF`.
   - `tema_test.dart`, nos pares "texto fora dos cartões" (o bloco com o comentário da decisão 0016), acrescentar `tertiary` contra `c.fundo` (≥ 4,5).
   - `filtro_pilula_test.dart`: ao abrir o menu com o valor B escolhido, há um só `Icons.done`, na linha de B.
   - `historico_page_test.dart`, ecrã largo: depois de tocar numa compra, a linha dela tem `Semantics` com `selected` e o `Material` tem contorno `primary`; as outras não.
   - Os testes existentes de contraste (`tema_test.dart`) e o "realce ≥ 3:1 contra o cartão" (`graficos_test.dart:120`) passam sem mudanças.
6. **T6.** Correr a verificação (secção 4) e o `graphify update .`.
7. **T7.** Documentação:
   - criar `docs/decisions/0022-leitura-confortavel.md` com D1 a D9, o porquê (dislexia; brilho do branco; estado só pela cor) e as alternativas recusadas (Q1 B, Q2 B);
   - na decisão 0016 não mexer (a 0022 completa-a);
   - marcar o bloco A neste ficheiro e, em `docs/ESTADO.md`, "Fase atual: Fase 21 · bloco A feito; a seguir B1".

**Critérios de aceitação**
1. No tema claro, nenhuma superfície (`surface`, `surfaceContainerLowest`, `surfaceContainerLow`, `fundoFiltro`) é `#FFFFFF`; o tema escuro não mudou (`git diff` do `tema.dart` só toca nas 3 constantes, nos comentários e no `w700`).
2. Todos os testes de contraste passam, incluindo o novo `tertiary` contra o `fundo`.
3. O menu das pílulas mostra ✓ só na opção atual.
4. No Histórico largo, a compra aberta tem contorno e `selected` na semântica.
5. O item escolhido do menu lateral está a `w700`.
6. Nenhum teste apagado, saltado nem enfraquecido; `dart format`, `flutter analyze` (sem avisos) e `flutter test` passam.
7. Decisão 0022 criada; `ESTADO.md` e este plano atualizados.

### B1 · Preferência "Espaço do texto" guardada [x] (2026-12-01)
**Estado:** feito a 2026-12-01; ver `fase-21-B1-report.md`. Revisto e aprovado pelo revisor no mesmo dia: format sem alterações, analyze sem problemas, 786 testes a passar e 1 saltado (já o estava); `base_local.g.dart` sem mudanças. Desvios aceites: uma linha em `sincronizacao.md` e o comentário do `BloqueioNotifier`. Falta B2.
**Modelo executor:** GLM 5.3.

**Ficheiros afetados**
- `lib/domain/preferencias.dart`: `enum EspacamentoTexto` novo.
- `lib/data/providers.dart`: `espacamentoProvider` e `EspacamentoNotifier` novos, por baixo do `TemaNotifier`.
- `lib/data/local/base_local.dart`: `limparTudo`.
- `test/tema_preferencia_test.dart`.
- `docs/ESTADO.md` e este ficheiro.

**Tarefas**
1. **T1.** Ler o `AGENTS.md`, este plano e a secção 0 ("Espaço do texto"). Graphify antes de qualquer grep: `graphify explain "TemaNotifier"`, `graphify explain "limparTudo"`.
2. **T2.** `preferencias.dart`, logo a seguir ao `ModoTema`:
   ```dart
   /// Espaço entre letras, palavras e linhas neste aparelho (não sincroniza;
   /// decisão 0022).
   enum EspacamentoTexto {
     normal('Normal'),
     amplo('Amplo');

     const EspacamentoTexto(this.rotulo);
     final String rotulo;
   }
   ```
3. **T3.** `providers.dart`: `espacamentoProvider = NotifierProvider<EspacamentoNotifier, EspacamentoTexto>(...)` e `EspacamentoNotifier`, cópia do `TemaNotifier`: chave `espacamento`, omissão `EspacamentoTexto.normal`, `_escolhido` para a escolha feita antes da leitura inicial prevalecer, método `escolher(EspacamentoTexto e)`. Não fazer uma abstração comum aos dois.
4. **T4.** `base_local.dart`, `limparTudo`: manter as chaves `tema` e `espacamento` (`e.chave.isIn(const ['tema', 'espacamento']).not()`). Atualizar o comentário do método. Não mexer nas tabelas nem correr o `build_runner`.
5. **T5.** `tema_preferencia_test.dart`, um `group('espaçamento', ...)` com os mesmos casos do tema: por omissão `normal`; escolher `amplo` grava `'amplo'` e um arranque novo lê-o; valor desconhecido dá `normal`; `limparTudo` mantém `espacamento` (e o `tema`); `limparCache` mantém-no.
6. **T6.** Verificação (secção 4) e `graphify update .`.
7. **T7.** Marcar o bloco B1 neste ficheiro; `ESTADO.md`: "Fase 21 · B1 feito; a seguir B2".

**Critérios de aceitação**
1. `EspacamentoTexto` existe com `normal` e `amplo` e os rótulos "Normal" e "Amplo".
2. O `espacamentoProvider` lê e grava a chave `espacamento` como o `temaProvider` faz com `tema`.
3. `limparTudo` mantém `tema` e `espacamento` e apaga as outras chaves (os testes do `bloqueio_test` continuam a passar).
4. Nada mais muda em `base_local.dart`; o `base_local.g.dart` não muda.
5. Testes de T5 a passar; nenhum teste apagado, saltado nem enfraquecido; os três comandos passam.

### B2 · Aplicar o espaço e menu nas Definições [x] (2026-12-01)
**Estado:** feito a 2026-12-01; ver `fase-21-B2-report.md`. Revisto e aprovado pelo revisor no mesmo dia: format sem alterações, analyze sem problemas, 790 testes a passar e 1 saltado (já o estava). Falta o portão (C).
**Modelo executor:** DeepSeek V4.1 Flash 1017.
**Pré-requisito:** B1 aprovado pelo revisor.

**Ficheiros afetados**
- `lib/features/shell/tema_controlos.dart`: `MenuEspacamento` e `EspacoDoTexto` novos.
- `lib/app.dart`: o `builder`.
- `lib/features/definicoes/definicoes_page.dart`: secção "Aparência".
- `test/tema_controlos_test.dart`, `test/painel_page_test.dart`, `test/historico_page_test.dart`.
- `docs/architecture/mapa.md` (se tiver a linha do `tema_controlos.dart`), `docs/ESTADO.md` e este ficheiro.

**Tarefas**
1. **T1.** Ler o `AGENTS.md`, este plano e a secção 0. Graphify: `graphify explain "MenuTema"`, `graphify explain "CabazMensalApp"`.
2. **T2.** `tema_controlos.dart`:
   - `MenuEspacamento` (`ConsumerWidget`): cópia do `MenuTema`, com `DropdownButtonFormField<EspacamentoTexto>`, `labelText: 'Espaço do texto'`, a mesma `ValueKey` e `espacamentoProvider`;
   - `EspacoDoTexto` (`ConsumerWidget`, com `final Widget child`): se o `espacamentoProvider` for `amplo`, devolve `MediaQuery.applyTextStyleOverrides(lineHeightScaleFactorOverride: 1.5, letterSpacingOverride: 1.5, wordSpacingOverride: 3, paragraphSpacingOverride: null, child: child)`; se for `normal`, devolve `child` sem nada à volta (D8). Os três valores como constantes privadas com nome, com um comentário que aponta para a decisão 0022.
3. **T3.** `app.dart`: `builder: (_, filho) => EspacoDoTexto(child: CamadaBloqueio(child: filho!))`.
4. **T4.** `definicoes_page.dart`, cartão "Aparência": depois do `const MenuTema()`, `const SizedBox(height: 16)` e `const MenuEspacamento()`.
5. **T5.** Testes:
   - `tema_controlos_test.dart`: escolher "Amplo" no menu muda o provider e o menu mostra "Amplo"; `EspacoDoTexto` com `amplo` dá `MediaQuery.maybeLetterSpacingOverrideOf` = 1.5, `maybeWordSpacingOverrideOf` = 3 e `maybeLineHeightScaleFactorOverrideOf` = 1.5 a um filho; com `normal` dá `null` nos três.
   - `painel_page_test.dart` e `historico_page_test.dart`: um teste em cada, com o ecrã a 360 px de largura, letra a 1,3 e o "Amplo" (envolver o ecrã com `MediaQuery.applyTextStyleOverrides` com os mesmos valores; pode ser um parâmetro novo opcional no helper `abrir`, sem mudar os testes que já existem). Esperar `t.takeException()` nulo.
   - Se algum destes testes encontrar um erro de layout num ecrã, **PARAR**: não corrigir o ecrã (está fora da lista), registar no relatório o ecrã, o widget e a mensagem.
6. **T6.** Verificação (secção 4) e `graphify update .`.
7. **T7.** Documentação: no `mapa.md`, se houver a linha do `tema_controlos.dart`, acrescentar "menu Espaço do texto e `EspacoDoTexto` (decisão 0022)"; marcar o B2 neste ficheiro; `ESTADO.md`: "Fase 21 · B2 feito; a seguir o portão (C)".

**Critérios de aceitação**
1. Nas Definições → Aparência há "Tema" e, por baixo, "Espaço do texto" com "Normal" e "Amplo".
2. Com "Amplo", os `Text` da app recebem linhas a 1,5, +1,5 px entre letras e +3 px entre palavras; com "Normal", a app não tem `MediaQuery` a mais.
3. Painel e Histórico com "Amplo", 360 px e letra a 1,3: sem exceções de layout.
4. Os testes existentes do `painel_page_test` e do `historico_page_test` não mudaram de comportamento; nenhum teste apagado, saltado nem enfraquecido; os três comandos passam.

**Restrições (todos os blocos)**
- Inspecionar o código existente antes de alterar qualquer ficheiro.
- Proibido alterar ficheiros fora da lista do bloco, salvo se for indispensável para os critérios de aceitação. Se acontecer, justificar no relatório.
- Proibido adicionar ou atualizar dependências (`pubspec.yaml`) e alterar a configuração de build. Sem `build_runner`.
- Proibido inventar APIs, métodos ou opções. Na dúvida, parar e registar.
- Nada de `FittedBox`, `withClampedTextScaling`, `textScaleFactor` nem `maxLines`/`ellipsis` novos (decisão 0016).
- Cumprir a secção "Segurança" do `AGENTS.md`: nada de `flutter run`, `flutter install` nem `flutter test` com `-d`; sem `git commit`, `push` nem `reset`.
- Se algo no código não bater certo com a secção 0, PARAR, não improvisar e registar no relatório.

### C · Portão [x] (2026-12-01; builds web e APK release sem erros, APK instalado com `adb install -r` com `pt.cabazmensal.app` instalado antes e depois; o utilizador confirmou o portão no telemóvel e na web)
Do revisor e do utilizador; o executor não entra aqui.
- O revisor revê o diff de cada bloco, volta a correr os três comandos, faz os builds web e APK release (`AGENTS.md`, "Portão da fase"), instala o APK com `adb install -r` (com `pt.cabazmensal.app` instalado antes e depois) e abre a web com `flutter run -d chrome --dart-define-from-file=env/local.json`.
- O utilizador vê no telemóvel e na web, em claro e escuro, abaixo e acima de 800 px:
  - cartões creme no claro (Painel, Histórico, Lista, Artigos, Definições, menu lateral, diálogos) e se o âmbar e o verde das categorias se leem bem;
  - ✓ na opção atual ao abrir uma pílula do cabeçalho; negrito no menu lateral; contorno da compra aberta no Histórico em ecrã largo (web acima de 800 px);
  - Definições → "Espaço do texto" → "Amplo": a app toda muda logo, sem cortes nem sobreposições (Painel, Histórico, Lista, Comparar, Definições, ecrã de bloqueio); fecha e reabre a app e continua "Amplo";
  - com a letra do sistema no máximo e "Amplo";
  - TalkBack: a compra aberta no Histórico é lida como selecionada.
- Depois da confirmação, o revisor atualiza os docs, faz o commit e o push.

## 4. Verificação (blocos A, B1 e B2)
```
dart format --set-exit-if-changed lib test
flutter analyze
flutter test --reporter compact
graphify update .
```
Nunca comandos sobre o telemóvel.

## 5. Relatório obrigatório
Escrever `docs/planning/fase-21-<bloco>-report.md` (`fase-21-A-report.md`, `fase-21-B1-report.md`, `fase-21-B2-report.md`) com:
0. o commit base (saída de `git rev-parse HEAD` e `git status --porcelain` antes de começar);
1. os ficheiros alterados e, se algum estiver fora da lista do bloco, porquê;
2. os comandos executados, com a **saída real** colada (as últimas linhas de cada um; não resumir com "passou");
3. os critérios de aceitação do bloco: cumprido ou não cumprido, um a um;
4. as limitações, dúvidas e desvios ao plano;
5. os bugs encontrados fora do âmbito (não corrigir, só registar).
