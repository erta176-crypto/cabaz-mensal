# Fase 17 · Aspeto "Herói com cor"

**Estado:** concluída (portão confirmado pelo utilizador no telemóvel a 2026-11-29; publicada). Pedidos seguintes em [`fase-18-prompt.md`](fase-18-prompt.md). Só Dart; sem migração, sem pacotes novos, sem mudanças nos dados. Depois de aprovado, as tarefas avançam sem pedir aprovação (decisão 0005), com paragem e verificação no fim de cada bloco (A a D).

**Objetivo:** aplicar a direção "Herói com cor" (escolhida pelo utilizador a 2026-11-26) à base comum (fundo, cartões, cabeçalho, ação principal) e ao Painel, Histórico e Lista, sem alterar dados, regras de negócio nem navegação.

Origem: `prompt-aspeto-heroi-cor.md` (fora do repositório; maquete num artifact e capturas fora do git). Os blocos A–D correspondem ao P1–P4 desse prompt (aqui com letras para não se confundirem com o P1–P4 da comparação de preços). Adaptações ao projeto: as regras são as de `AGENTS.md` (não `.agent/rules/`), as notas vão para `planning/notas.md`.

## 0. O que existe (confirmado, 2026-11-29)
- **(a) ThemeExtension:** `CoresCabaz` em `lib/core/tema.dart` com `gradienteInicio`, `gradienteFim`, `sobreGradiente`, `ok`, `pista`, `fundoFiltro`, `textoFiltro` (claro e escuro). As cores base estão em `Cores` (azul, azul2, azulEscuro, azulClaro, azulSuave, âmbar, vermelho, verde, fundo, texto, textoSecundario, contorno, pista, e as do escuro). `CardTheme`: `surfaceContainerLow` (branco no claro), raio 18, contorno `outlineVariant`; `scaffoldBackgroundColor` = `surface` (branco). `test/tema_test.dart` verifica os contrastes.
- **(b) "+" central:** `_BotaoImportar` em `lib/features/shell/shell.dart` (posição `_CentroAcimaDaBarra`), só no ecrã estreito e nos destinos da barra. Chama `_abrirAtalhos`: folha com "Talão em PDF", "Fotografar talão" e "Talão da galeria" (só Android) e "Outro ficheiro", que fazem `context.go('/importar?tipo=…')`. A gaveta tem o botão "Importar talão" com a mesma ação. Cada página pode ter o seu FAB pela `Pagina.botao`.
- **(c) Cor da loja:** só dos dados (`lojas.cor`, `#rrggbb`), por `corDaLoja`/`corDeHex` em `lib/features/estatisticas/cores.dart`; sem cor usa `primary`. Há também um `Colors.green.shade700` solto na Lista (`lista_page.dart:476`) a ver no bloco A. **Nos dados:** Lidl e Intermarché têm a mesma cor (`#2a78d6`), parecida com o azul da app; E.Leclerc `#0b5fb0`; Mercadona `#1baf7a`; Pingo Doce `#eb6834`. Como as 5 lojas têm cor, o fallback por nome nunca seria usado hoje.
- **(d) Categorias:** o modelo `Categoria` tem só `id`, `nome`, `ordem` (sem cor nem ícone). Há uma tabela de emojis por nome, `emojiCategoria` em `lib/export/texto_lista.dart` (usada no texto da lista partilhada).
- **(e) Totais por mês:** a RPC `painel` devolve `por_mes` (`TotalMes`, usado no gráfico do Painel) e o Histórico já agrupa as compras carregadas por mês com `porMes(compras)` (`lib/domain/estatisticas.dart:346`). O mini-gráfico usa a agregação local; sem RPC nova.
- **(f) Gráficos:** `fl_chart` 1.2.0 já está no `pubspec.yaml` (gráficos do Painel e do preço). O anel e o donut podem usá-lo (`PieChart`) ou um `CustomPainter`; escolho na execução o que der menos código.
- **Filtros:** `FiltroPilula` (`lib/features/shell/filtro_pilula.dart`) é um botão em pílula que abre um `PopupMenuButton`: já é um menu de seleção e mantém-se.
- **Cabeçalho:** `CabecalhoPagina` em `shell.dart` (gradiente, raio 24 em baixo, ☰ 48 px, título `headlineSmall`, filtros em `Wrap`, pesquisa por baixo). A `Pagina` põe-no fixo por cima do corpo; abaixo de 500 px de altura rola com o conteúdo (`NestedScrollView`). O Histórico já usa slivers (`SliverPersistentHeader` por mês).

## 1. Decisões
| # | Decisão |
|---|---|
| D1 | Tokens novos entram no `CoresCabaz` (não há segundo ThemeExtension): `fundo`, `cartao`, `sombraCartao`, `raioCartao` 16, `raioKpi` 14, `divisorSuave`, `anelOk`, `brancoSobreAzul16`, `brancoSobreAzul25`, cores de loja por nome (fallback) e pares de categoria. Valores do prompt para o claro; no escuro, valores que mantenham o contraste (não se redesenha). `tema_test.dart` passa a verificar as combinações novas (texto sobre as cores das lojas, anel sobre o azul). |
| D2 | O "+" central sai. Painel e Histórico: `FloatingActionButton.extended` "Importar talão" em baixo à direita, que abre a mesma folha `_abrirAtalhos` (passa pelo `ShellScope`); esconde-se ao rolar para baixo e volta ao rolar para cima. Lista: sem FAB. Artigos: só o "Novo artigo". A gaveta mantém "Importar talão". Substitui a D2 da Fase 12. |
| D3 | Cor da loja: uma só função (`corDaLoja`) — cor guardada, ou fallback pelo nome (Lidl, Mercadona, Pingo Doce, Intermarché), ou azul. Usada em todo o lado; o verde solto da Lista sai. Não se mudam as cores guardadas: Lidl e Intermarché iguais ficam ao critério do utilizador (Artigos → Lojas). |
| D4 | Cor e ícone por categoria: função pelo nome normalizado (a mesma regra do `emojiCategoria`), com par neutro para as restantes. Sem coluna nova na base. |
| D5 | Histórico: o ⋮ de cada compra mantém-se (o mais simples; o toque longo não acrescenta nada). |
| D6 | Nada de `FittedBox`, `textScaler` limitado nem reticências em valores; com letra grande o layout passa a coluna ou mostra menos texto. Euros com `FontFeature.tabularFigures()`. |
| D7 | Decisão nova `docs/decisions/0016-aspeto-heroi-com-cor.md` (completa a 0011 e revoga a D6 da Fase 6 quanto à altura do cabeçalho). |

## A · Base comum [x] (2026-11-29; visto no telemóvel pelo utilizador)
- Feito: tokens no `CoresCabaz`/`Cores`; fundo `#F2F5FA`; cartões sem contorno, raio 16, sombra de elevação 1 pelo `CardTheme` (sem `CartaoCabaz`); cabeçalho com título 22 px e ☰ 36/48 px; `encolheAoRolar` no Histórico e em Artigos; "+" central retirado, `botaoImportarTalao` no Painel e Histórico (só ecrã estreito), botão flutuante escondido ao rolar para baixo; `corDaLoja` com a cor da cadeia pelo nome (também em Artigos → Lojas, onde era cinzento); `coresCategoria`; os verdes soltos da Lista passaram a `CoresCabaz.ok`. Decisão 0016.
- Desvios do prompt: sombra por elevação em vez de duas `BoxShadow`; âmbar da categoria `#B06000` em vez de `#F29900` (2,3:1 contra o branco); o botão "Importar talão" não aparece no ecrã largo (lá está no topo do menu fixo).
- Testes: `tema_test` (texto sobre o fundo, anel sobre o gradiente, cartões sem contorno), `graficos_test` (cor da cadeia pelo nome, cor guardada vence, categorias e contraste do realce nos dois temas), `shell_test` (botão só no Painel e Histórico, por cima da barra, atalhos, ecrã largo sem botão, cabeçalho que sai e volta, botão que se esconde e volta). `flutter test` 575 passam.
- Mudam também pela base: Artigos, Definições, Importar e exportar, gaveta e Entrar (fundo, cartões, cabeçalho e ☰).

- T1. Fundo `#F2F5FA`; cartões brancos sem contorno, com `sombraCartao` e raio 16, pelo `CardTheme` (e um `CartaoCabaz` em `lib/core/` só se a sombra não couber no `CardTheme`).
- T2. Cabeçalho compacto: título 20–22 px numa linha, ☰ 36 px visível com área de toque de 48 px, filtros numa linha (`Wrap` só se não couberem). Histórico e Artigos: o cabeçalho encolhe ao rolar (`NestedScrollView`/`SliverAppBar` na `Pagina`), com os filtros acessíveis e sem conteúdo cortado.
- T3. FAB (D2).
- T4. Cor da loja (D3). T5. Cor e ícone por categoria (D4).
- Testes: tokens e contrastes; FAB só no Painel e Histórico e abre a folha; `corDaLoja` com cor, sem cor e por nome.

## B · Painel [x] (2026-11-29; visto no telemóvel pelo utilizador)
- Feito: `graficos_painel.dart` (`HeroiPainel` com "Gasto em <mês>" ou "Gasto · <período>", total em `headlineLarge`, "faltam X de Y"/"passou X" e `AnelOrcamento` de 70 px; `DonutLojas` de 92 px com traço 7, nº de lojas ao centro e legenda arredondada ao euro; `LinhasCategoria` com quadrado de 28 px, valor e barra de 5 px); `Pagina.heroi` e `cartoesSobreCabecalho` (56 px; só com o cabeçalho fixo); três KPIs (numa linha se couberem com a letra atual, senão um por linha); `formatarEuros`; token `anelPassou`. Saiu `barras_horizontais.dart` (sem uso); os testes dela passaram para as `LinhasCategoria`.
- Testes novos: `graficos_painel_test.dart` (anel dentro do limite, ultrapassado e sem orçamento; letra ×2; donut com 1 e 4 lojas, fatias seguidas e proporcionais, toque; legenda por baixo com letra ×2; categorias); `painel_page_test` (total no cabeçalho, cartões por cima do azul, 3 KPIs, letra ×2); `painel_orcamento_test` (percentagens dentro do cartão e no anel; "passou"). `flutter test` 585 passam.

- T1. Herói no cabeçalho: "Gasto em <período>", total 30–34 px, "faltam X € de Y €" ou "passou X €"; anel do orçamento (66–72 px, traço 4) com a percentagem; sem orçamento, sem anel nem linha.
- T2. Cartões sobrepostos ao cabeçalho (~50 px). T3. Três KPIs numa linha (Compras, Média por compra, Poupança); sai o cartão "Total gasto"; o cartão do orçamento mantém-se (barras de 6 px).
- T4. "Por loja" em donut (92 px) com legenda; o toque abre o detalhe como hoje. T5. "Por categoria" com quadrado da categoria, barra de 5 px; o valor nunca parte.
- Testes: anel (dentro, ultrapassado, sem orçamento); donut com 1 e 4 lojas.

## C · Histórico [x] (2026-11-29; visto no telemóvel pelo utilizador)
- Feito: `grafico_historico.dart` (`MiniGraficoMeses` no herói do cabeçalho, com os meses de `mesesDoGrafico` e os totais agrupados na app a partir das compras carregadas, sem RPC nova; `LogoLoja` de 34 px); um cartão por mês (`DecoratedSliver` com o cabeçalho "novembro" / "N compras" / total e as compras, divisor suave); linha com logótipo, loja, "22 nov. · <local sem a loja> · N art.", valor tabular e poupança "−X €" a verde só quando > 0; ⋮ mantido (D5); pesquisa atrás da lupa (fechar limpa a pesquisa); `localSemLoja`, `mesesDoGrafico`, `iniciaisLoja`, `textoSobre`; `CampoPesquisa.autofocus`.
- Desvios: os cabeçalhos de mês deixaram de ficar fixos no topo ao rolar (agora são o topo de cada cartão); as iniciais do logótipo são letra grande (22 px negrito, basta 3:1), porque com o verde do Mercadona nem o branco nem o escuro chegam a 4,5:1; com letra acima de 115 % o logótipo mostra só a primeira inicial; as barras do mini-gráfico têm ≈ 27 px de largura (12 num telemóvel), abaixo dos 44 px — a lista dos meses continua a ser o caminho acessível.
- Visto pelo caminho: `Scrollable.ensureVisible` dentro do cabeçalho que encolhe (`NestedScrollView`) anima também o scroll de fora e anula o da lista; usa-se `position.ensureVisible` só da lista.
- Testes: `historico_logica_test.dart` (local sem a loja, meses do gráfico, iniciais, contraste das iniciais); `historico_page_test` (cartão do mês, lupa e fechar, linha sem repetir a loja e poupança só > 0, 3 linhas com letra a 130 % a 360 px, mini-gráfico no cabeçalho e tocar rola até ao mês). `flutter test` 596 passam.

- T1. Mini-gráfico de até 12 meses no cabeçalho (agregação local); tocar numa barra rola até ao mês.
- T2. Cabeçalho de mês num cartão: mês e total (o nº de compras pode ir para a 2.ª linha).
- T3. Linha: logótipo 34 px (iniciais, cor da loja, texto branco ou escuro pelo contraste), título = loja, subtítulo "22 nov. · <local sem a loja> · N art.", valor 14 px tabular, poupança em verde se > 0, ⋮, divisor suave.
- T4. Pesquisa atrás de uma lupa no cabeçalho (o comportamento não muda).
- Testes: local sem o nome da loja; poupança só > 0; 3 linhas no máximo com letra a 130 %.

## D · Lista do mês [x] (2026-11-29; visto no telemóvel pelo utilizador)
- Feito: `_HeroiLista` no cabeçalho (só no modo Supermercado: "No carrinho" "X de N" com o valor do carrinho, "Estimado" e barra de 6 px em `anelOk` sobre `brancoSobreAzul25`); os totais saíram do rodapé. `_CartaoGrupo`: cada grupo num cartão com faixa de 4 px no realce da categoria, nome, "comprados/total" e, fechado, a pré-visualização (`GrupoLista.previsao`: "Abacate · Banana · Cenoura · +8"); sem organizar por categoria, um cartão sem cabeçalho. Rodapé: "Adicionar" (tonal, com +) e "Concluir compra" a 48 px, lado a lado se couberem com a letra atual, senão em coluna; saiu o `FittedBox` que encolhia os rótulos; a linha do orçamento mantém-se. `ListaMontada.nIncluidos`.
- Decisão de execução: a pré-visualização só aparece com o grupo fechado (aberto, os artigos estão por baixo).
- Testes: `lista_test` (previsão; cabeçalho com "X de N", estimado, carrinho e progresso; Planear sem progresso; faixa da categoria e pré-visualização ao fechar; botões lado a lado com 48 px; letra ×2 a 360 px em coluna, sem `FittedBox`). `flutter test` 600 passam.

- T1. Cabeçalho com "No carrinho X de N", "Estimado" e barra de progresso; os três filtros numa linha.
- T2. Grupo em cartão com faixa de 4 px da categoria, contador e pré-visualização ("Abacate · Banana · +8"); expandir/recolher como hoje.
- T3. Rodapé: "+ Adicionar" (tonal) e "Concluir compra" lado a lado, 48 px; com letra grande em coluna; linha curta do orçamento.
- Testes: rodapé com `textScaler` 2,0 sem overflow.

## Portão
- Feito (2026-11-29): os 4 blocos vistos pelo utilizador no telemóvel (APK release, `adb install -r`, dados mantidos); `dart format`, `flutter analyze` e `flutter test` (600 passam, 1 saltado) verdes. A web não foi vista por dentro (a entrada pede a conta do utilizador). No portão o utilizador pediu mais mudanças (títulos ao lado do ☰, mais lista visível, compras sem talão, preço por kg no Ver artigo): ficam para a Fase 18 (`fase-18-prompt.md`).
- `dart format --set-exit-if-changed .`, `flutter analyze` sem avisos, `flutter test` verde.
- Web (`flutter run -d chrome`) abaixo e acima de 800 px, claro e escuro.
- Telemóvel (APK `adb install -r`, nunca `flutter test` no aparelho): Painel, Histórico e Lista com letra a 100 % e 130 %; rolar listas compridas (cabeçalho encolhe, FAB esconde-se); mudar período e loja; escuro sem texto ilegível; nenhum botão flutuante tapa texto ou botões.
- Ecrãs que mudam só pela base (A): Artigos, Definições, Importar e exportar, gaveta — listados no relatório.

## Fora do âmbito
Artigos, Definições, Importar/exportar e a gaveta (exceto o efeito da base); mudar as cores guardadas das lojas; redesenhar o tema escuro.
