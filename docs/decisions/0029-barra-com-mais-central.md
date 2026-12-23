# 0029 · Barra inferior com "+" central

**Estado:** aprovada a 2026-12-23 (Fase 33; plano em `planning/fase-33.md`). Revoga a parte da 0016 que tirou o "+" da barra; o resto da 0016 mantém-se.

## Contexto
A Fase 12 pôs um "+" ao centro da barra. A decisão 0016 tirou-o, porque tapava texto e botões, e pôs "Importar talão" em baixo à direita, só no Painel e no Histórico. O utilizador mostrou uma app de referência e aprovou uma simulação com o "+" ao centro, encaixado numa barra com entalhe arredondado. Desde a Fase 28, a folha do "+" também tem "Preço visto na loja", útil em qualquer ecrã.

## Decisão
- Em ecrã estreito, a barra é uma `BottomAppBar` azul (`CoresCabaz.barraInferior`) com quatro destinos e um "+" de 56 px ao centro. O "+" abre a mesma folha de atalhos, com todas as opções.
- O botão "Importar talão" sai do Painel e do Histórico. No ecrã largo continua no topo do menu fixo.
- O "+" não aparece no ecrã largo, nos ecrãs sem barra (Comparar, Importar e exportar, Definições) nem com o teclado aberto.
- Os nomes dos destinos aparecem se os quatro couberem na largura medida; se um não couber, ficam só os ícones, maiores. O nome continua no leitor de ecrã e ao manter premido. O ativo distingue-se pela forma (pílula e ícone preenchido), não só pela cor.
- Nos ecrãs sem barra, a linha do título com o botão do Painel fica sempre à vista no ecrã estreito.
- Com uma folha aberta, recuar no Android fecha só a folha.
- O nome do "+" é "Adicionar talão ou preço".
- O entalhe é uma forma própria, só com arcos tangentes: o `CircularNotchedRectangle` do Flutter não arredonda os cantos da barra.

## Porque é seguro agora
- **Espaço reservado:** o "+" sobe 28 px acima da barra. Enquanto o "+" está visível, cada ecrã reserva 36 px (`ShellScope.folgaMais`; 0 com o teclado aberto, em ecrã largo e sem barra): rodapé da Lista, botão de Artigos, fim das listas, detalhe da compra e "Concluir compra". Há testes com letra a 100 % e 200 %.
- **Entalhe:** a barra abre espaço à volta do "+", que não cobre nenhum destino.
- **Folhas por cima de tudo:** as folhas da Lista e do Painel passam a abrir por cima da barra e do "+".

## Alternativas rejeitadas
- **Manter o botão em baixo à direita:** só existe em dois ecrãs e tapa a última linha até se rolar.
- **`CircularNotchedRectangle`:** ombros mais fechados e barra sem cantos redondos; o utilizador pediu "cantos arredondados, não bicudos".
- **`extendBody: true`:** o conteúdo passava por trás da barra e cada ecrã tinha de compensar a altura dela.
- **Nomes limitados a 130 %, como na `NavigationBar`:** contraria a regra de nunca encolher texto.

## Consequências
- A barra deixa de ser a `NavigationBar` do Material. A semântica, a ordem de leitura e o comportamento com letra grande passam a ser da app, com testes.
- Uma folha nova aberta a partir de um ecrã tem de usar `useRootNavigator: true`; senão, o "+" fica por cima dela.
- Um ecrã novo com barra tem de contar com `folgaMais` no fim da lista ou no rodapé.
