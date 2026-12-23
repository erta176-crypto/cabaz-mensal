# Prompt da Fase 33 · Aspeto inspirado na referência

*Preparado a 2026-12-22 e revisto a 2026-12-23 contra o `main` `13b58ba` (Fase 32 concluída; Fase 28 com portão parcial). Para colar no Claude Code (revisor, Opus) ou no Antigravity. Simulação aprovada pelo utilizador: https://claude.ai/artifact/RLKGAtrCZce2iijkqkhT2W (o agente pode não a conseguir abrir; tudo o que é preciso está descrito abaixo).*

```text
P1–P4 · Fase 33 · Aspeto inspirado na referência (barra com + central, menu lateral, Painel, folha do orçamento)

CONTEXTO
- Repositório cabaz-mensal (Flutter Android + web, Riverpod, go_router, drift + Supabase). Lê primeiro AGENTS.md (regras, papéis, Segurança, comandos), docs/ESTADO.md e docs/architecture/mapa.md. AGENTS.md prevalece sobre este prompt em caso de conflito.
- Aspeto atual: decisões 0011 (paleta azul), 0016 (Herói com cor), 0021 (Gasto por mês em lista), 0022 (leitura confortável: cartões creme #FDFBF5, ✓ nos menus, "Espaço do texto") e 0024 (contraste no escuro). Tokens em lib/core/tema.dart (Cores, CoresCabaz). Não criar um segundo ThemeExtension.
- O utilizador mostrou uma app de orçamento de referência e aprovou uma simulação com estes elementos: + ao centro encaixado numa barra inferior com entalhe arredondado; cêntimos pequenos nos valores grandes; títulos de secção em dois níveis; percentagem por loja; folha do orçamento com anel grande do que sobra; menu lateral com resumo do mês e entradas agrupadas.
- Estado do main (13b58ba, 2026-12-23):
  - Fase 32 concluída: o cartão "Previsão para o fim de <mês>" (PrevisaoFechoCartao, lib/features/painel/previsao_fecho.dart) já aparece no Painel antes do OrcamentoCartao (painel_page.dart:148-149), só com "Este mês" e todas as lojas. Lógica pura em previsao_logica.dart (calcularPrevisao, PrevisaoFecho, EstadoPrevisao, estadoPrevisao); dados pelo comprasPrevisaoProvider (lib/data/providers.dart). Decisão 0028.
  - Fase 28 com portão parcial (falta confirmar no telemóvel a leitura do código de barras). O "+" de hoje (_abrirAtalhos, shell.dart:183) já tem "Preço visto na loja" (atalhoPrecoVisto → abrirFolhaPrecoVisto). Decisão 0027.
  - Decisões ocupadas até 0028: a desta fase é a 0029.

REGRAS FIXAS (não reabrir)
- Filtros e escolhas continuam a ser menus de seleção (nada de chips nem botões segmentados).
- Nenhuma cor, raio ou espaçamento solto nos ecrãs: tudo do CoresCabaz, de Cores ou do ColorScheme.
- Sem pacotes novos, sem migrações, sem RPCs novas.
- Nunca encolher texto para caber (nada de FittedBox, textScaler limitado, ellipsis em valores). Respeitar o "Espaço do texto" (0022) e a letra do sistema a 200 %.
- Contraste ≥ 4,5:1 em texto normal e ≥ 3:1 em elementos gráficos, nos dois temas; acrescentar os casos novos ao test/tema_test.dart.
- O estado nunca é só cor: texto ou ícone também.
- Euros com algarismos tabulares.
- Fora do âmbito: lib/features/artigos/folha_preco_visto.dart, ler_codigo.dart e preco_visto_logica.dart (portão da Fase 28 em aberto) e a lógica da previsão (previsao_logica.dart). Só se usam, não se alteram.
- O repositório é público: nenhum valor real do utilizador (totais, preços, artigos, ids) em código, testes, documentação ou mensagens de commit. Nos testes e exemplos, só valores fictícios.
- A 0021 mantém-se: o "Gasto por mês" continua a ser uma lista de linhas, não um gráfico de barras verticais (a simulação mostrava barras verticais; manter a lista é uma proposta do revisor por causa da dislexia, e o utilizador pode ainda pedir as verticais, o que exigiria rever a 0021).

P1 · INSPECIONAR E PLANEAR (sem alterar código)
0. Pré-requisito 0 (obrigatório): confirmar que o main local está em 13b58ba ou mais recente, com a árvore limpa, e que o CI desse commit (Build APK e Deploy web) terminou com sucesso. Se não, parar e reportar.
1. Inspecionar: lib/features/shell/shell.dart (larguraEcraLargo :12, destinosBarraInferior :91, botaoImportarTalao :137, _abrirAtalhos :183, NavigationDrawer :245 com o título e os rótulos cortados por ellipsis em :282 e :312, FilledButton "Importar talão" :294, NavigationBar :358-365, Pagina :385 com floatingActionButton :512), lib/features/painel/painel_page.dart (botão :46, previsão e orçamento :148-149, títulos das secções :320 e _seccao :449), graficos_painel.dart (HeroiPainel :14, AnelOrcamento :72, DonutLojas :155), previsao_fecho.dart e previsao_logica.dart (só leitura), orcamento_cartao.dart (OrcamentoCartao :35, editar :57, DialogoOrcamento :202), lib/features/historico/historico_page.dart (botão :256), lib/features/estatisticas/grafico_meses.dart (barra :68), lib/features/lista/lista_page.dart (rodapé :327), lib/features/artigos/artigos_page.dart (botão "Novo artigo" :259), docs/planning/notas.md (corte do menu lateral com letra a 200 %), lib/core/tema.dart, lib/core/formatos.dart e os testes do shell, do Painel e do tema.
2. Responder em lista curta, antes de planear: (a) que ecrãs mostram a barra inferior e quais a escondem (noBarra < 0); (b) onde estão hoje os botões flutuantes de cada ecrã e se algum fica em conflito com um + central; (c) se o rodapé da Lista tem margem para ficar acima de um botão que sobressai ~28 px da barra; (d) se a sincronização tem um estado legível que o menu possa mostrar (faixa_sync.dart); (e) confirmar que o PrevisaoFechoCartao e o comprasPrevisaoProvider estão como descrito acima; (f) que opções tem hoje a folha do "+" (incluindo as da Fase 28, "Preço visto na loja") e de onde é chamada.
3. Escrever docs/planning/fase-33.md (formato das fases anteriores: "O que existe (confirmado)", decisões, um bloco por P2–P4 com tarefas, testes e paragem, portão) e docs/decisions/0029-barra-com-mais-central.md (revoga a parte da 0016 que tirou o + da barra; regista porquê agora é seguro: espaço reservado e entalhe). Se 0029 já estiver ocupado, usar o número livre seguinte. No plano, apresentar como decisões a confirmar pelo utilizador: o rótulo do + (T3 da P2) e o acrescento do menu em ecrã largo (T9 da P2).
4. PARAR e pedir a aprovação do plano ao utilizador antes de escrever código.

P2 · BARRA INFERIOR COM + CENTRAL E MENU LATERAL
T1. Barra: em ecrã estreito, substituir a NavigationBar por uma BottomAppBar com entalhe, com os quatro destinos atuais (Painel, Lista | espaço | Histórico, Artigos), cor de fundo azul-escuro (token novo, por exemplo barraInferior ≈ #0B3E9C no claro; definir o par do escuro com contraste ≥ 3:1 para os ícones), ícones e rótulos claros, destino ativo com pílula translúcida, ícone preenchido e rótulo a negrito (0022 D5: o ativo não pode depender só da cor).
T2. Entalhe arredondado: o recorte à volta do + tem de ser suave, sem pontas (o utilizador pediu "cantos arredondados, não bicudos"). Confirmar se o CircularNotchedRectangle chega; se a transição ficar em bico, escrever um NotchedShape próprio (curva de Bézier nas duas pontas) num ficheiro em lib/features/shell/. Cantos de cima da barra arredondados (raio 18).
T3. Botão + central: FloatingActionButton circular, 56–58 px, ícone add, cor primary, com FloatingActionButtonLocation.centerDocked no Scaffold do AppShell. Abre a mesma folha de atalhos que o "+" abre hoje no código (_abrirAtalhos ou o que a substituiu), com TODAS as opções que lá estiverem: as de talão (PDF, Fotografar, Galeria, Outro ficheiro) e as que fases posteriores à 31 acrescentaram, como "Preço visto na loja" (Fase 28). Não retirar nem reordenar opções. Tooltip e semântica genéricos, que sirvam para todas, por exemplo "Adicionar talão ou preço" (confirmar o texto com o utilizador no plano da P1).
T4. Acessibilidade e semântica da barra: cada destino com 48 px de toque, Semantics(selected:, button:), ordem de leitura Painel, Lista, Importar talão, Histórico, Artigos. Escrever o teste de widget correspondente.
T5. Retirar o botaoImportarTalao do Painel (painel_page.dart:46) e do Histórico (historico_page.dart:256): passa a ser o + central. Se a função ficar sem uso, removê-la (só o que esta alteração deixar órfão). O "Novo artigo" de Artigos mantém-se no canto, acima da barra, sem tocar no +.
T6. Nada pode ficar tapado: o último elemento de cada lista tem de poder rolar para cima do + e da barra (padding inferior suficiente); o rodapé da Lista ("Adicionar" e "Concluir compra") fica acima da barra com espaço para o +. Verificar Painel, Lista, Histórico e Artigos, com letra a 100 % e 200 %.
T7. Ecrã largo (≥ larguraEcraLargo): não há barra; o botão "Importar talão" continua no topo do menu fixo. Nos ecrãs sem barra (Importar e exportar, Definições) não aparece o +.
T8. Menu lateral (ecrã estreito):
  - Cabeçalho com o gradiente atual, o cesto, "Cabaz Mensal" e o modo escuro; por baixo, resumo do mês atual: rótulo "<mês>", total gasto com cêntimos pequenos (ver P3 T1), "de X €" e barra do orçamento (pista brancoSobreAzul25, progresso anelOk, anelPassou se ultrapassado). Sem orçamento: só o total. Sem dados (sem rede e sem cache): esconder o resumo, sem erro.
  - Sem o botão "Importar talão" no ecrã estreito (está no + central).
  - Entradas agrupadas com títulos pequenos: "Compras" (Painel e estatísticas, Lista do mês, Histórico), "Preços e artigos" (Artigos e lojas, Comparar preços), "Dados e app" (Importar e exportar, Definições). Ordem e destinos iguais aos de hoje.
  - O rótulo do menu "Artigos, categorias e lojas" passa a "Artigos e lojas" (aprovado pelo utilizador), para deixar de cortar com reticências; tirar o SizedBox de largura fixa com ellipsis se deixar de ser preciso. O título do ecrã de Artigos não muda, salvo se usar o mesmo campo (reportar).
  - Em baixo, uma linha discreta com o estado da sincronização, se (d) mostrar que existe um estado legível; caso contrário, não inventar e reportar.
T9. Acrescento (sugerido pelo revisor, a confirmar pelo utilizador na aprovação do plano; se não for confirmado, fica só em notas.md): com letra a 200 %, o menu lateral corta nomes compridos com "…" (shell.dart:282 e :312, registado em notas.md na Fase 32). No menu redesenhado, os rótulos e o título "Cabaz Mensal" passam a poder ocupar duas linhas (sem maxLines: 1, sem ellipsis e sem a largura fixa de 196 px), no ecrã estreito e no largo. Teste de widget com textScaler 2,0 a 1000 px e a 360 px: nenhum rótulo do menu cortado. Ao fechar, retirar a entrada de notas.md.
PARAGEM: verificação completa e relatório do bloco.

P3 · PAINEL
T1. Cêntimos pequenos: novo widget (por exemplo ValorDestaque em lib/core ou lib/features/painel) que escreve "123" no tamanho grande e ",45 €" a ~50 % do tamanho, elevado, com algarismos tabulares, a partir de cêntimos inteiros e da formatação de core/formatos.dart (pt-PT). Um só nó de semântica com o valor completo ("123,45 €"). Usar no herói do Painel, no resumo do menu e na folha do orçamento. Não usar nos valores pequenos das listas.
T2. Títulos em dois níveis em todas as secções do Painel: em cima, pequeno e em texto secundário, o contexto (por exemplo o período, "Este mês"); em baixo, o assunto a negrito ("Por loja", "Por categoria", "Gasto por mês", "Mais comprados"). Substitui o atual "Por loja · Este mês". Semântica como cabeçalho (header: true) no título.
T3. "Por loja": acrescentar a percentagem de cada loja na legenda do donut, à direita do valor, arredondada à unidade, com a soma a fazer sentido (diferenças de arredondamento aceitáveis, mas documentadas no teste). Sem rótulos com setas à volta do gráfico.
T4. "Gasto por mês": manter a lista da 0021. Só o acabamento: barras horizontais com cantos totalmente arredondados e preenchimento em gradiente (da cor cheia para uma versão mais clara da mesma cor, sem baixar o contraste da barra abaixo de 3:1 contra a pista), e o mês atual destacado (gradiente em primary e rótulo a negrito; os outros em secondary). Se o LinearProgressIndicator não aceitar gradiente, usar um Container com BoxDecoration(gradient:) dentro de um FractionallySizedBox, mantendo a semântica atual. Nada de gráfico vertical.
T5. No anel do herói, um indicador discreto de que é tocável (por exemplo "tocar ›" ou chevron), e o anel passa a ser um botão (48 px de toque, semântica "Orçamento: N % gasto. Abrir orçamento") que abre a folha da P4.
PARAGEM: verificação completa e relatório do bloco.

P4 · FOLHA DO ORÇAMENTO
T1. Ao tocar no anel do herói (e na entrada "Orçamento" do cartão, se fizer sentido), abrir uma folha inferior (showModalBottomSheet com isScrollControlled e showDragHandle; em ecrã largo, um Dialog) com:
  - título em dois níveis: "Orçamento de <mês>" / "Total do mês";
  - anel grande (180–200 px, traço fino) com o que SOBRA ao centro, em ValorDestaque, e "disponíveis de X €" por baixo; ultrapassado: anel em vermelho e "passou X €" (texto, não só cor);
  - uma linha curta com a previsão ("Previsão ≈ X €" e o estado com ícone e texto), reutilizando calcularPrevisao, estadoPrevisao, comprasPrevisaoProvider e os mesmos textos do PrevisaoFechoCartao ("Deve ficar dentro do orçamento", "Pode passar o orçamento", "Deve passar o orçamento em ≈ X"), sem duplicar o cálculo nem a escolha dos textos: extrair para uma função partilhada em previsao_fecho.dart só o que for preciso para não copiar, sem mudar o aspeto nem o comportamento do cartão do Painel. Sem base, sem rede ou com erro: a linha não aparece (como no cartão);
  - dois botões redondos com rótulo por baixo: "Importar talão" (abre _abrirAtalhos) e "Editar orçamento" (abre o DialogoOrcamento atual);
  - "Por categoria / Limites": uma linha por categoria com orçamento, com mini-anel (30 px) na cor da categoria, nome, "gasto de limite", e à direita o que sobra ou um rótulo "passou X €" (errorContainer/onErrorContainer).
T2. Sem orçamento no mês: a folha mostra o estado vazio atual do OrcamentoCartao ("Sem orçamento para <mês>", "Definir orçamento", "Copiar de <mês anterior>").
T3. O OrcamentoCartao e o PrevisaoFechoCartao do Painel mantêm-se, na mesma ordem (o utilizador não pediu para os tirar); o ⋮ continua a ter "Editar orçamento". Os testes da Fase 32 têm de continuar verdes sem alterações.
PARAGEM: verificação completa e relatório do bloco.

TESTES (escrever antes ou com cada bloco; nenhum teste é apagado ou enfraquecido)
- Barra: 4 destinos + botão central; destino ativo com selected na semântica; o + abre a folha de atalhos com todas as opções atuais (incluindo "Preço visto na loja"); barra ausente em ecrã largo e nos ecrãs sem destino.
- Nada tapado: Lista com textScaler 2,0 a 360 px, o rodapé visível acima da barra e do +; último item do Histórico rolável acima do +.
- Menu: grupos e ordem dos destinos; resumo com e sem orçamento; sem dados, sem resumo; "Artigos e lojas" sem reticências a 200 %; se T9 for confirmado, nenhum rótulo cortado a 200 % em ecrã largo e estreito.
- ValorDestaque: formatação (0,00 €; 1 234,56 €; negativos se existirem) e semântica com o valor completo.
- Donut: percentagens com 1 e 4 lojas.
- Folha do orçamento: dentro, ultrapassado e sem orçamento; linha da previsão com os três estados e ausente sem base; os testes da Fase 32 inalterados e verdes.
- Contraste dos tokens novos nos dois temas em test/tema_test.dart.

VERIFICAÇÃO (em cada bloco)
dart format --set-exit-if-changed lib test
flutter analyze
flutter test --reporter compact
graphify update .
Manual: APK release (adb install -r) e web (flutter run -d chrome): Painel, Lista, Histórico e Artigos com a barra nova, claro e escuro, letra a 100 % e 200 %, "Espaço do texto" Amplo; abrir o menu a partir de dois ecrãs; tocar no anel e no +; rodar o telemóvel para ecrã largo.

RESTRIÇÕES
- Mudanças mínimas e só no âmbito; não mexer na lógica de dados, no Histórico (além de tirar o botão), nas Definições nem em Importar e exportar.
- Não fazer commit nem push (AGENTS.md, Segurança).
- Bugs encontrados que bloqueiem o bloco seguinte: corrigir no início desse bloco como "Pré-requisito 0" e reportar. Os outros: só listar.

RELATÓRIO FINAL (por bloco: docs/planning/fase-33-<bloco>-report.md)
Ficheiros alterados e criados, saída real dos comandos de verificação, respostas (a)–(f) da P1, decisões tomadas (forma do entalhe, token da barra no escuro, estado da sincronização), ecrãs afetados indiretamente, bugs vistos fora do âmbito e limitações.
```
