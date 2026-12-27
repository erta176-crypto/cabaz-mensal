# 0022 · Leitura confortável

**Estado:** aprovada a 2026-12-01 (Fase 21; plano em `planning/fase-21.md`). Pedido do utilizador para uma app mais fácil de ler para quem tem dislexia, depois da Fase 20. A [0030](0030-toque-quente-coral-areia.md) muda o fundo dos ecrãs para areia (`#F9F4EA`); os cartões continuam creme.

## Contexto
Três problemas de leitura:
1. o branco puro dos cartões e superfícies no tema claro cansa a vista; os guias para dislexia recomendam um fundo mais suave;
2. o estado ativo de menus e listas distinguia-se sobretudo pela cor (fundo ou `Theme.highlightColor`), o que falha para quem não distingue bem cores;
3. o texto não tinha uma opção de espaçamento mais folgado, que os guias também pedem.

O branco puro não podia desaparecer sem ajustar as cores que se leem por cima dele: o âmbar (`tertiary`) ficava a 4,49:1 contra o creme e o verde das categorias a 2,95:1, abaixo dos mínimos (4,5 para texto, 3 para barras).

## Decisão
- **D1.** No tema claro, os cartões, o menu lateral, os diálogos, os campos, a barra de baixo e as pílulas do cabeçalho deixam de ser branco puro: `Cores.fundo` passa a `#FDFBF5` (creme suave). O fundo dos ecrãs (`#F2F5FA`) e o tema escuro não mudam.
- **D2.** Para manter os contrastes com o creme: `Cores.ambar` passa a `#A85C00` e `Cores.categoriaVerde` a `#2E9C4B`. O âmbar passa também a ter ≥ 4,5:1 sobre o fundo dos ecrãs (4,58), o que fecha a ressalva da decisão 0016.
- **D3.** O menu das pílulas do cabeçalho marca a opção atual com ✓ (`CheckedPopupMenuItem`), além do fundo.
- **D4.** Histórico em ecrã largo: a compra aberta tem, além do fundo, um contorno de 2 px na cor `primary` e é anunciada como selecionada (`Semantics(selected: true)`).
- **D5.** Menu lateral: o item escolhido passa a negrito `w700`, como na barra de baixo.
- **D6.** Os menus suspensos, o mini-gráfico do Histórico e a barra de baixo ficam como estão (Q2).
- **D7.** Nova preferência do aparelho "Espaço do texto", com "Normal" (por omissão) e "Amplo". Não sincroniza e fica depois de sair da conta, como o tema. Fica na tabela `estado`, chave `espacamento`.
- **D8.** "Amplo" envolve a app em `MediaQuery.applyTextStyleOverrides` com linhas a 1,5 × a letra, +1,5 px entre letras, +3 px entre palavras e `paragraphSpacingOverride: null` (Q3). Fica por cima da `CamadaBloqueio`, para valer também no ecrã de bloqueio. "Normal" não envolve nada, para não tapar o que o sistema já pedir.
- **D9.** Nas Definições → Aparência, por baixo do "Tema", um menu suspenso "Espaço do texto" com "Normal" e "Amplo".

## Alternativas recusadas
- **Q1 opção B — branco-sujo neutro `#FBFBFA`.** Muda menos o aspeto, mas quase não se nota a diferença do branco. Escolhida a opção A (creme `#FDFBF5`), com o ajuste do âmbar e do verde para manter contrastes.
- **Q2 opção B — marcar também todos os menus suspensos e os "⋮".** Ficaria tudo igual, mas mexia em cerca de 15 ficheiros; seria uma fase própria. Nos menus suspensos o valor escolhido já está escrito no campo fechado. Escolhida a opção A, só nos três sítios onde o estado fica à vista.

## Implementação (blocos)
O bloco A da Fase 21 aplica D1 a D5 e os testes de tema, pílula e Histórico. Os blocos B1 e B2 tratam de D7 a D9 (preferência guardada e menu nas Definições). O bloco C é o portão do revisor e do utilizador.
