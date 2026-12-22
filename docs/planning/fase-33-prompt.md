# Prompt da Fase 33 · Aspeto inspirado na referência

*Preparado a 2026-12-22 sobre o `main` `7e8e5e7` (Fase 31) e atualizado depois do push da Fase 28 (`6e1e812`, portão parcial), que acrescentou "Preço visto na loja" ao "+", e o prompt já o prevê. Partir sempre do código mais recente. Para colar no Claude Code (revisor, Opus) ou no Antigravity. Simulação aprovada pelo utilizador: https://claude.ai/artifact/RLKGAtrCZce2iijkqkhT2W (o agente pode não a conseguir abrir; tudo o que é preciso está descrito abaixo).*

**Ordem:** fazer depois da Fase 32 (previsão do fecho do mês), porque as duas mexem no Painel. Se a Fase 32 ainda não estiver no `main`, a P4 deixa de fora a linha da previsão.

```text
P1–P4 · Fase 33 · Aspeto inspirado na referência (barra com + central, menu lateral, Painel, folha do orçamento)

CONTEXTO
- Repositório cabaz-mensal (Flutter Android + web, Riverpod, go_router, drift + Supabase). Lê primeiro AGENTS.md (regras, papéis, Segurança, comandos), docs/ESTADO.md e docs/architecture/mapa.md. AGENTS.md prevalece sobre este prompt em caso de conflito.
- Aspeto atual: decisões 0011 (paleta azul), 0016 (Herói com cor), 0021 (Gasto por mês em lista), 0022 (leitura confortável: cartões creme #FDFBF5, ✓ nos menus, "Espaço do texto") e 0024 (contraste no escuro). Tokens em lib/core/tema.dart (Cores, CoresCabaz). Não criar um segundo ThemeExtension.
- O utilizador mostrou uma app de orçamento de referência e aprovou uma simulação com estes elementos: + ao centro encaixado numa barra inferior com entalhe arredondado; cêntimos pequenos nos valores grandes; títulos de secção em dois níveis; percentagem por loja; folha do orçamento com anel grande do que sobra; menu lateral com resumo do mês e entradas agrupadas.
- Fase 32 (previsão do fecho do mês) deve estar concluída antes. Se não estiver, reporta e faz tudo menos a linha da previsão na P4.

REGRAS FIXAS (não reabrir)
- Filtros e escolhas continuam a ser menus de seleção (nada de chips nem botões segmentados).
- Nenhuma cor, raio ou espaçamento solto nos ecrãs: tudo do CoresCabaz, de Cores ou do ColorScheme.
- Sem pacotes novos, sem migrações, sem RPCs novas.
- Nunca encolher texto para caber (nada de FittedBox, textScaler limitado, ellipsis em valores). Respeitar o "Espaço do texto" (0022) e a letra do sistema a 200 %.
- Contraste ≥ 4,5:1 em texto normal e ≥ 3:1 em elementos gráficos, nos dois temas; acrescentar os casos novos ao test/tema_test.dart.
- O estado nunca é só cor: texto ou ícone também.
- Euros com algarismos tabulares.
- A 0021 mantém-se: o "Gasto por mês" continua a ser uma lista de linhas, não um gráfico de barras verticais (a simulação mostrava barras verticais; manter a lista é uma proposta do revisor por causa da dislexia, e o utilizador pode ainda pedir as verticais, o que exigiria rever a 0021).

P1 · INSPECIONAR E PLANEAR (sem alterar código)
1. Inspecionar: lib/features/shell/shell.dart (AppShell, NavigationDrawer, NavigationBar, Pagina, botaoImportarTalao, _abrirAtalhos, larguraEcraLargo, destinosBarraInferior), lib/features/painel/painel_page.dart, graficos_painel.dart (HeroiPainel, AnelOrcamento, DonutLojas), orcamento_cartao.dart (OrcamentoCartao, DialogoOrcamento), lib/features/estatisticas/grafico_meses.dart, lib/features/lista/lista_page.dart (rodapé), lib/features/artigos/artigos_page.dart (botão "Novo artigo"), lib/core/tema.dart, lib/core/formatos.dart e os testes do shell, do Painel e do tema.
2. Responder em lista curta, antes de planear: (a) que ecrãs mostram a barra inferior e quais a escondem (noBarra < 0); (b) onde estão hoje os botões flutuantes de cada ecrã e se algum fica em conflito com um + central; (c) se o rodapé da Lista tem margem para ficar acima de um botão que sobressai ~28 px da barra; (d) se a sincronização tem um estado legível que o menu possa mostrar (faixa_sync.dart); (e) se a Fase 32 já está no main; (f) que opções tem hoje a folha do "+" (incluindo as da Fase 28, "Preço visto na loja") e de onde é chamada.
3. Escrever docs/planning/fase-33.md (formato das fases anteriores: "O que existe (confirmado)", decisões, um bloco por P2–P4 com tarefas, testes e paragem, portão) e docs/decisions/0029-barra-com-mais-central.md (revoga a parte da 0016 que tirou o + da barra; regista porquê agora é seguro: espaço reservado e entalhe). A 0027 é da Fase 28 e a 0028 fica para a Fase 32; se 0029 já estiver ocupado, usar o número livre seguinte.
4. PARAR e pedir a aprovação do plano ao utilizador antes de escrever código.

P2 · BARRA INFERIOR COM + CENTRAL E MENU LATERAL
T1. Barra: em ecrã estreito, substituir a NavigationBar por uma BottomAppBar com entalhe, com os quatro destinos atuais (Painel, Lista | espaço | Histórico, Artigos), cor de fundo azul-escuro (token novo, por exemplo barraInferior ≈ #0B3E9C no claro; definir o par do escuro com contraste ≥ 3:1 para os ícones), ícones e rótulos claros, destino ativo com pílula translúcida, ícone preenchido e rótulo a negrito (0022 D5: o ativo não pode depender só da cor).
T2. Entalhe arredondado: o recorte à volta do + tem de ser suave, sem pontas (o utilizador pediu "cantos arredondados, não bicudos"). Confirmar se o CircularNotchedRectangle chega; se a transição ficar em bico, escrever um NotchedShape próprio (curva de Bézier nas duas pontas) num ficheiro em lib/features/shell/. Cantos de cima da barra arredondados (raio 18).
T3. Botão + central: FloatingActionButton circular, 56–58 px, ícone add, cor primary, com FloatingActionButtonLocation.centerDocked no Scaffold do AppShell. Abre a mesma folha de atalhos que o "+" abre hoje no código (_abrirAtalhos ou o que a substituiu), com TODAS as opções que lá estiverem: as de talão (PDF, Fotografar, Galeria, Outro ficheiro) e as que fases posteriores à 31 acrescentaram, como "Preço visto na loja" (Fase 28). Não retirar nem reordenar opções. Tooltip e semântica genéricos, que sirvam para todas, por exemplo "Adicionar talão ou preço" (confirmar o texto com o utilizador no plano da P1).
T4. Acessibilidade e semântica da barra: cada destino com 48 px de toque, Semantics(selected:, button:), ordem de leitura Painel, Lista, Importar talão, Histórico, Artigos. Escrever o teste de widget correspondente.
T5. Retirar o botaoImportarTalao do Painel e do Histórico (passa a ser o + central). O "Novo artigo" de Artigos mantém-se no canto, acima da barra, sem tocar no +.
T6. Nada pode ficar tapado: o último elemento de cada lista tem de poder rolar para cima do + e da barra (padding inferior suficiente); o rodapé da Lista ("Adicionar" e "Concluir compra") fica acima da barra com espaço para o +. Verificar Painel, Lista, Histórico e Artigos, com letra a 100 % e 200 %.
T7. Ecrã largo (≥ larguraEcraLargo): não há barra; o botão "Importar talão" continua no topo do menu fixo. Nos ecrãs sem barra (Importar e exportar, Definições) não aparece o +.
T8. Menu lateral (ecrã estreito):
  - Cabeçalho com o gradiente atual, o cesto, "Cabaz Mensal" e o modo escuro; por baixo, resumo do mês atual: rótulo "<mês>", total gasto com cêntimos pequenos (ver P3 T1), "de X €" e barra do orçamento (pista brancoSobreAzul25, progresso anelOk, anelPassou se ultrapassado). Sem orçamento: só o total. Sem dados (sem rede e sem cache): esconder o resumo, sem erro.
  - Sem o botão "Importar talão" no ecrã estreito (está no + central).
  - Entradas agrupadas com títulos pequenos: "Compras" (Painel e estatísticas, Lista do mês, Histórico), "Preços e artigos" (Artigos e lojas, Comparar preços), "Dados e app" (Importar e exportar, Definições). Ordem e destinos iguais aos de hoje.
  - O rótulo do menu "Artigos, categorias e lojas" passa a "Artigos e lojas" (aprovado pelo utilizador), para deixar de cortar com reticências; tirar o SizedBox de largura fixa com ellipsis se deixar de ser preciso. O título do ecrã de Artigos não muda, salvo se usar o mesmo campo (reportar).
  - Em baixo, uma linha discreta com o estado da sincronização, se (d) mostrar que existe um estado legível; caso contrário, não inventar e reportar.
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
  - se a Fase 32 existir: uma linha com a previsão ("Previsão ≈ X € · dentro do orçamento / pode passar / deve passar"), reutilizando a lógica e os textos da Fase 32, sem duplicar o cálculo;
  - dois botões redondos com rótulo por baixo: "Importar talão" (abre _abrirAtalhos) e "Editar orçamento" (abre o DialogoOrcamento atual);
  - "Por categoria / Limites": uma linha por categoria com orçamento, com mini-anel (30 px) na cor da categoria, nome, "gasto de limite", e à direita o que sobra ou um rótulo "passou X €" (errorContainer/onErrorContainer).
T2. Sem orçamento no mês: a folha mostra o estado vazio atual do OrcamentoCartao ("Sem orçamento para <mês>", "Definir orçamento", "Copiar de <mês anterior>").
T3. O OrcamentoCartao do Painel mantém-se (o utilizador não pediu para o tirar); o ⋮ continua a ter "Editar orçamento".
PARAGEM: verificação completa e relatório do bloco.

TESTES (escrever antes ou com cada bloco; nenhum teste é apagado ou enfraquecido)
- Barra: 4 destinos + botão central; destino ativo com selected na semântica; o + abre a folha de atalhos com todas as opções atuais (incluindo "Preço visto na loja"); barra ausente em ecrã largo e nos ecrãs sem destino.
- Nada tapado: Lista com textScaler 2,0 a 360 px, o rodapé visível acima da barra e do +; último item do Histórico rolável acima do +.
- Menu: grupos e ordem dos destinos; resumo com e sem orçamento; sem dados, sem resumo; "Artigos e lojas" sem reticências a 200 %.
- ValorDestaque: formatação (0,00 €; 1 234,56 €; negativos se existirem) e semântica com o valor completo.
- Donut: percentagens com 1 e 4 lojas.
- Folha do orçamento: dentro, ultrapassado e sem orçamento; previsão só quando a Fase 32 existir.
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
Ficheiros alterados e criados, saída real dos comandos de verificação, respostas (a)–(e) da P1, decisões tomadas (forma do entalhe, token da barra no escuro, estado da sincronização), ecrãs afetados indiretamente, bugs vistos fora do âmbito e limitações.
```
