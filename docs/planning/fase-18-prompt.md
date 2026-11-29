# Prompt para uma conversa nova · Fase 18

*Preparado a 2026-11-29, no portão da Fase 17. Colar o bloco abaixo numa conversa nova.*

```text
Retomar o Cabaz Mensal. Ler docs/ESTADO.md, docs/planning/fase-17.md e a decisão
docs/decisions/0016-aspeto-heroi-com-cor.md (aspeto atual: fundo cinzento, cartões
brancos, cabeçalho azul com herói, "Importar talão" no Painel e Histórico).

Pedido do utilizador (2026-11-29), depois de ver a Fase 17 no telemóvel. Fazer
primeiro o plano docs/planning/fase-18.md (decisão 0005: aprovado por fase) e só
depois executar. Os três pontos podem ser blocos separados, com paragem e APK no
telemóvel no fim de cada um (adb install -r; nunca flutter test no telemóvel).

## 1. Cabeçalho: título ao lado do ☰ (Painel, Lista, Histórico, Artigos)
O título está numa linha própria por baixo do ☰ (CabecalhoPagina em
lib/features/shell/shell.dart: linha com ☰/ações, depois o título, filtros,
pesquisa e herói). Pedido: pôr o título na mesma linha do ☰ para o resto subir e
se ver mais conteúdo. Cuidados: no ecrã largo (≥ 800 px) não há ☰ (o título fica
à esquerda); nas páginas sem barra inferior há também o botão do Painel; as ações
à direita (partilhar na Lista, lupa no Histórico) têm de caber; com letra a 130 % e
a 200 % o título não pode ser encolhido (regra da 0016): se não couber, parte em 2
linhas ou passa para baixo. Testes de shell_test.dart a rever (altura do
cabeçalho, ☰ com 48 px de toque, letra ×2 sem transbordos).

## 2. Lista do mês: ver mais lista; compra concluída sem talão
Captura do utilizador (telemóvel, letra grande): cabeçalho com 3 filtros em 2
linhas + herói ("No carrinho 0 de 51", "Estimado 127,30 €", 0,00 €, barra) ocupa
≈ 45 % do ecrã; o rodapé (linha do orçamento em 2 linhas a vermelho + "Adicionar"
e "Concluir compra") ≈ 25 %; vê-se só o cabeçalho de um grupo e um artigo.
a) Mostrar mais lista: propor (com o ponto 1) por ex. herói numa linha só
   ("0 de 51 · 0,00 € · estimado 127,30 €") ou o cabeçalho a encolher ao rolar
   (Pagina.encolheAoRolar, como no Histórico), rodapé mais baixo (orçamento numa
   linha curta), filtros mais compactos. Sem encolher texto.
b) Compra concluída sem talão. Hoje "Concluir compra" (ConcluirCompraPage →
   RPC concluir_compra; repositório em lib/data/local/repositorios_locais.dart)
   grava uma compra com origem 'lista' que conta logo no Painel, Histórico e
   orçamento (no servidor há 1 compra 'lista' e 162 'importacao'). Pedido: a
   compra concluída só deve contar quando o talão for importado; até lá fica com
   uma observação "falta talão", ou o utilizador escolhe contar mesmo sem talão.
   Antes de propor, confirmar: (1) o que acontece hoje quando se importa o talão
   de uma compra já concluída pela Lista (mesma loja e data): fica repetida? a
   deteção de repetidos (comprasExistentesDe) apanha-a?; (2) que RPCs e vistas
   contam as compras (painel, historico_compras, artigos_do_painel,
   resumo_por_loja) e o orçamento; (3) se registos_preco/precos_atuais também
   recebem os preços da compra 'lista'. Depois apresentar opções (A/B com
   vantagens e desvantagens), por exemplo: estado "sem talão" na compra (coluna
   nova, migração aplicada pelo utilizador no SQL Editor, decisão 0002) excluída
   das contas até haver talão ou até o utilizador a confirmar; ou juntar a
   compra 'lista' ao talão importado (substituir). É uma decisão de dados: parar
   e perguntar.

## 3. Ver artigo: gráfico cortado e preço por kg/un
Captura do utilizador ("Arroz basmati", diálogo DialogoVerArtigo em
lib/features/artigos/ver_artigo.dart, gráfico GraficoPreco em
lib/features/estatisticas/grafico_preco.dart): a dica do último ponto ("Lidl 19
set. 2026 3,29 €") sai do diálogo e fica cortada à direita; o último ponto e a
linha vertical ficam colados à margem. Corrigir o corte (margem à direita,
dica dentro da área, testes de widget com o diálogo a 360 px e letra a 130 %).
Preço: 3,29 € foi uma campanha de 2 kg; o gráfico mistura embalagens diferentes
e devia comparar €/kg (ou €/un quando o artigo é à unidade). Confirmado a
2026-11-29: registos_preco tem só preco_cent por unidade comprada (sem peso nem
tamanho da embalagem); artigos.unidade é 'un' ou 'kg'; linhas_compra tem
quantidade, peso_g, preco_unit_cent. Não há onde está o peso da embalagem.
Investigar e propor opções antes de mexer: por ex. peso/volume da embalagem no
registo de preço (lido do talão quando o texto o diz, como "2KG", ou
introduzido à mão), ou no artigo (um artigo por embalagem), e como mostrar
pontos sem peso conhecido. É mudança de dados e de importação: parar e
perguntar. Ver também o P2 da comparação de preços (produtos_online tem
"medida", ex. "0.5 Kg | 3,88 €/Kg"), para usar a mesma ideia.

## Regras (AGENTS.md)
graphify antes de ler código; dizer o impacto antes de mexer em ficheiros
partilhados; código mínimo; teste primeiro nos erros; dinheiro em cêntimos e
pesos em gramas; dart format, flutter analyze e flutter test verdes; docs
atualizados (fase-18.md, ESTADO.md, mapa.md, decisões novas); commits pequenos;
push só depois de o utilizador confirmar o portão.
```
