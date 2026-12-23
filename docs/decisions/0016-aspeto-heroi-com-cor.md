# 0016 · Aspeto "Herói com cor" (completa a 0011)

**Estado:** em vigor desde 2026-11-29 (Fase 17; plano em `planning/fase-17.md`).

## Contexto
Com a paleta azul (0011), fundo e cartões eram ambos brancos e só um contorno de 1 px os separava; o cabeçalho ocupava cerca de 31 % do ecrã; o "+" central encaixado na barra tapava texto e botões; as cores das lojas não eram iguais em todo o lado. O utilizador escolheu a direção B, "Herói com cor" (2026-11-26).

## Opções consideradas
- **A — manter a 0011** e corrigir só os botões que tapam texto.
- **B — "Herói com cor":** fundo cinzento-azulado com cartões brancos com sombra, cabeçalho compacto, total em destaque no cabeçalho, botão "Importar talão" contextual, cores de loja e de categoria por uma só regra.

## Decisão
Opção B, com as cores da 0011 (que continua em vigor).
- Tokens novos no `CoresCabaz` (não há segundo ThemeExtension): `fundo` (`#F2F5FA` no claro), `sombraCartao`, `divisorSuave`, `anelOk`, `brancoSobreAzul16/25`; raios `raioCartao` 16 e `raioKpi` 14. Cores primitivas (lojas e categorias) em `Cores`.
- Cartões sem contorno, com a sombra de elevação 1 do `CardTheme` na cor `sombraCartao` (em vez das duas `BoxShadow` da maquete: dá o mesmo limite sem um widget de cartão próprio nem mexer em todos os cartões).
- *(Revogado pela 0029, Fase 33: o "+" voltou à barra.)* O "+" central sai da barra. Painel e Histórico têm "Importar talão" em baixo à direita (só no ecrã estreito; no largo o botão está no topo do menu fixo), que abre os mesmos atalhos. Qualquer botão flutuante da `Pagina` esconde-se ao rolar para baixo e volta ao rolar para cima. Substitui a D2 da Fase 12.
- Cabeçalho: título 22 px numa linha, ☰ com 36 px à vista e 48 px de toque. Histórico e Artigos: o cabeçalho sai ao rolar para baixo e volta ao rolar para cima (`NestedScrollView` com `floatHeaderSlivers`). Revoga a D6 da Fase 6 quanto à altura fixa do cabeçalho.
- Cor da loja: `corDaLoja` é a única regra — a cor guardada; sem ela, a da cadeia pelo nome (Lidl, Mercadona, Pingo Doce, Intermarché); senão `primary`. As cores guardadas não se mudam.
- Cor da categoria: `coresCategoria` pelo nome (as mesmas palavras-chave do emoji), com par neutro para as outras. O âmbar da maquete (`#F29900`) dá 2,3:1 contra o cartão branco; usa-se o âmbar do tema (`#B06000`, 4,6:1).
- Nada de encolher texto para caber; euros com algarismos tabulares.
- Painel (bloco B): o total sai do cartão "Total gasto" para o herói do cabeçalho, com o anel do orçamento (`CircularProgressIndicator` do SDK). O anel ultrapassado usa `anelPassou` (`#FFCDC7`): o vermelho do tema não se vê sobre o azul. "Por loja" passa a donut (`CustomPainter`) e "Por categoria" a linhas com o quadrado da categoria; as `BarrasHorizontais` deixam de existir. Com letra acima de 130 % o donut mostra só o número de lojas (o leitor de ecrã lê "N lojas"). Lado a lado, "Por loja" e "Por categoria" deixam de ter a mesma altura (o donut escolhe o arranjo pela largura e o `LayoutBuilder` não dá alturas intrínsecas).

- Histórico (bloco C): mini-gráfico dos meses no cabeçalho (totais agrupados na app; tocar rola até ao mês), um cartão por mês e linha com o logótipo da loja (iniciais em letra grande, ≥ 3:1). Os cabeçalhos de mês deixam de ficar fixos no topo. A pesquisa passa para uma lupa; fechar limpa a pesquisa.
- Lista (bloco D): progresso no cabeçalho ("X de N" no carrinho, estimado, barra), só no modo Supermercado; os totais saem do rodapé. Grupos em cartões com a faixa da categoria; a pré-visualização dos artigos só com o grupo fechado. Rodapé com "Adicionar" e "Concluir compra" a 48 px, em coluna quando não cabem (sem encolher o texto).

## Consequências
- `test/tema_test.dart` verifica também o texto sobre o `fundo` (≥ 4,5:1) e o anel sobre o gradiente (≥ 3:1); `graficos_test.dart` verifica o realce das categorias contra o cartão (≥ 3:1) nos dois temas.
- O âmbar (`tertiary`) dá 4,25:1 sobre o `fundo` cinzento: só deve aparecer como texto dentro de cartões.
- Os ecrãs que não fazem parte da fase (Artigos, Definições, Importar e exportar, gaveta) mudam pela base: fundo, cartões, cabeçalho e ☰.
- No escuro, os cartões têm contorno de 1 px: ver 0024.
