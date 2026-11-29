# Prompts da Fase 18

*Preparados a 2026-11-29, no portão da Fase 17. Dois passos, como manda o `CLAUDE.md` ("Opus planeia e revê; Sonnet executa o plano"):*

1. **Planear, com o Opus:** uma conversa nova com o prompt 1. Termina com o `fase-18.md` escrito e as decisões respondidas pelo utilizador. Não mexe em código.
2. **Executar, com o Sonnet:** uma conversa nova por bloco (`/clear` entre blocos), com o prompt 2 e o número do bloco.

As capturas do utilizador não passam para a conversa nova; estão descritas no prompt 1.

## Prompt 1 · Planear (Opus)

```text
Retomar o Cabaz Mensal. Ler docs/ESTADO.md, docs/planning/fase-17.md e a decisão
docs/decisions/0016-aspeto-heroi-com-cor.md (aspeto atual: fundo cinzento, cartões
brancos, cabeçalho azul com herói, "Importar talão" no Painel e Histórico).

Tarefa desta conversa: planear a Fase 18, sem alterar código. Investigar o que for
preciso, escrever docs/planning/fase-18.md (formato das fases anteriores: "O que
existe (confirmado)", decisões, um bloco por ponto com tarefas, testes e paragem,
portão) e apresentar as decisões em aberto no formato do AGENTS.md (Opção A/B com
vantagem e desvantagem, recomendação). Parar e esperar pelas respostas. Depois de
respondidas, registá-las no plano, marcá-lo como aprovado e fazer commit só do
plano. Cada bloco tem de poder ser executado sozinho numa conversa nova pelo
Sonnet: tarefas concretas, ficheiros, testes a escrever e o que provar no
telemóvel (APK release + adb install -r; nunca flutter test no telemóvel).

Pedido do utilizador (2026-11-29), depois de ver a Fase 17 no telemóvel:

## Ponto 1 · Título ao lado do ☰ (Painel, Lista, Histórico, Artigos)
O título está numa linha própria por baixo do ☰ (CabecalhoPagina em
lib/features/shell/shell.dart: linha com ☰ e ações, depois título, filtros,
pesquisa e herói). Pedido: pôr o título na linha do ☰ para o resto subir e se ver
mais conteúdo. A ter em conta: no ecrã largo (≥ 800 px) não há ☰; nas páginas sem
barra inferior há também o botão do Painel; as ações à direita (partilhar na Lista,
lupa no Histórico) têm de caber; com letra a 130 % e 200 % o título não encolhe
(decisão 0016): se não couber, parte ou passa para baixo. shell_test.dart tem
testes da altura do cabeçalho, do ☰ com 48 px e da letra ×2.

## Ponto 2 · Lista do mês
Captura do utilizador (telemóvel, letra grande): cabeçalho com os 3 filtros em 2
linhas + herói ("No carrinho 0 de 51", "Estimado 127,30 €", 0,00 €, barra) ≈ 45 %
do ecrã; rodapé (linha do orçamento em 2 linhas a vermelho + "Adicionar" e
"Concluir compra") ≈ 25 %; vê-se só o cabeçalho de um grupo e um artigo.
a) Ver mais lista. Junto com o ponto 1. Possibilidades a avaliar (não são a
   solução): herói numa linha; cabeçalho a encolher ao rolar
   (Pagina.encolheAoRolar, como no Histórico); rodapé mais baixo; filtros mais
   compactos. Sem encolher texto.
b) Compra concluída sem talão. Confirmado a 2026-11-29: "Concluir compra"
   (ConcluirCompraPage → RPC concluir_compra; repositório em
   lib/data/local/repositorios_locais.dart) grava uma compra com origem 'lista'
   que conta logo no Painel, Histórico e orçamento (no servidor há 1 compra
   'lista' e 162 'importacao'). Pedido: a compra concluída só conta quando o
   talão for importado; até lá fica com a observação "falta talão", ou o
   utilizador escolhe contá-la mesmo sem talão. Confirmar antes de propor:
   (1) o que acontece hoje ao importar o talão de uma compra já concluída pela
   Lista (mesma loja e data): fica repetida? comprasExistentesDe apanha-a?
   (2) que RPCs e vistas contam as compras (painel, historico_compras,
   artigos_do_painel, resumo_por_loja) e o orçamento; (3) se registos_preco e
   precos_atuais recebem os preços da compra 'lista'. É decisão de dados: uma
   coluna nova vai numa migração que o utilizador aplica no SQL Editor
   (decisão 0002).

## Ponto 3 · Ver artigo: gráfico cortado e preço por kg/un
Captura do utilizador ("Arroz basmati", DialogoVerArtigo em
lib/features/artigos/ver_artigo.dart, GraficoPreco em
lib/features/estatisticas/grafico_preco.dart): a dica do último ponto ("Lidl
19 set. 2026 3,29 €") sai do diálogo e fica cortada à direita; o último ponto e a
linha vertical ficam colados à margem.
Preço: 3,29 € foi uma campanha de 2 kg; o gráfico mistura embalagens diferentes e
devia comparar €/kg (ou €/un quando o artigo é à unidade). Confirmado a
2026-11-29: registos_preco tem só preco_cent por unidade comprada (sem peso nem
tamanho da embalagem); artigos.unidade é 'un' ou 'kg'; linhas_compra tem
quantidade, peso_g e preco_unit_cent. Não há o peso da embalagem em lado nenhum.
Investigar de onde pode vir (texto do talão como "2KG", introduzido à mão, no
registo ou no artigo), como mostrar os pontos sem peso conhecido, e o que o P2
da comparação de preços precisa (produtos_online.medida, ex. "0.5 Kg | 3,88
€/Kg"), para usar a mesma ideia. É decisão de dados e de importação.

Sugestão de blocos (ajustar se a investigação mostrar melhor): A = pontos 1 e
2a (aspeto, só Dart); B = corte do gráfico (só Dart, rápido); C = ponto 2b;
D = preço por kg. Os blocos só de Dart primeiro.
```

## Prompt 2 · Executar um bloco (Sonnet)

Trocar `<X>` pela letra do bloco. Uma conversa por bloco.

```text
Retomar o Cabaz Mensal. Ler docs/ESTADO.md e docs/planning/fase-18.md (plano
aprovado). Executar só o bloco <X>, tarefa a tarefa, como está escrito no plano:
não reabrir decisões do plano nem acrescentar âmbito; se o plano não chegar para
decidir algo com impacto em dados, arquitetura ou UX, parar e perguntar.
No fim do bloco: verificação do AGENTS.md (dart format, flutter analyze,
flutter test), marcar o bloco no plano e atualizar ESTADO.md e mapa.md, commit,
graphify update, APK release instalado no telemóvel com adb install -r, e
relatório curto (o que mudou, resultado real dos comandos, o que ver no
telemóvel). Se o bloco tiver migração, escrevê-la e parar: o utilizador
aplica-a no SQL Editor e depois verifico no servidor (SQL, get_advisors).
Push só depois de o utilizador confirmar o portão da fase.
```
