# 0030 · Toque quente: coral e fundo areia

**Estado:** aceite a 2026-12-27 (Fase 33, bloco P4A; plano em `planning/fase-33.md`). Muda valores da 0011, da 0022 e da 0024; o resto dessas decisões mantém-se.

## Contexto
O utilizador acha a app bonita, mas quer "algo mais quente". Viu uma simulação do Painel com três cores quentes e escolheu a opção E: coral com fundo areia.

## Decisão
- **O azul continua a ser a base:** cabeçalho, barra inferior, botões, ligações e barras dos outros meses.
- **Uma só cor quente, o coral, só em três sítios:**
  1. o "+" da barra inferior (`realce`, com o ícone em `sobreRealce`);
  2. o período por cima dos títulos do Painel (`realceTexto`);
  3. o mês atual em "Gasto por mês": barra (`realceBarra`), nome e o texto "este mês, até hoje" (`realceTexto`).
- **Os avisos continuam âmbar** (`tertiary`) e a poupança continua verde. As cores das lojas não mudam.
- **O estado nunca é só pela cor:** o mês atual tem também o nome a negrito e o texto "este mês, até hoje".
- **Fundo dos ecrãs em areia**, em vez de cinzento-azulado. Os neutros azulados (pista, divisores, contornos e superfícies, claros e escuros) passam ao mesmo tom quente. Os cartões continuam creme (0022) e sem contorno no claro (0016).

## Valores
| Papel | Claro | Escuro | Contraste mais baixo |
|---|---|---|---|
| `realce` / `sobreRealce` | `#CC4B2B` / `#FFFFFF` | iguais | 4,56:1 |
| `realceTexto` | `#B8432A` | `#FFA27F` | 4,94:1 na areia; 8,46:1 no cartão escuro |
| `realceBarra` | `#CC4B2B` | `#FFA27F` | 3,11:1 na ponta clara do gradiente; 5,03:1 no escuro |
| Fundo dos ecrãs | `#F9F4EA` | `#15120F` | âmbar 4,57:1 e verde 4,68:1 sobre a areia |
| Pista das barras | `#EBE4D9` | `#4A423A` | azul das barras 3,23:1; pista contra o cartão escuro 1,68:1 |
| Cartões | `#FDFBF5` (igual) | `#221E1A` | |
| Contorno do cartão escuro | — | `#5E564D` | 2,59:1 contra o fundo |

A areia não pode ficar mais escura: o âmbar e o verde perdiam os 4,5:1 sobre o fundo.

## Alternativas rejeitadas
- **Framboesa:** "muito vermelha", nas palavras do utilizador.
- **Terracota:** confunde-se com o âmbar dos avisos, e o texto terracota sobre a areia fica em 4,4:1, abaixo do mínimo.

## Consequências
- O coral não entra em mais nenhum sítio sem uma decisão nova.
- No claro, o cartão creme e a areia ficam muito próximos (1,06:1). O limite dos cartões vem da sombra.
- `test/tema_test.dart` verifica os contrastes nos dois temas.
