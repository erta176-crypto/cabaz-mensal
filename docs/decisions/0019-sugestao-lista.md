# 0019 · Sugestão da lista do mês pela média

**Estado:** aprovada a 2026-11-29 (Fase 19, blocos A a D; plano em `planning/fase-19.md`, secções 1 e 2). A migração do bloco A (RPC `sugestao_lista`) foi aplicada e verificada a 2026-11-29.

## Contexto
A Lista do mês é preenchida à mão, artigo a artigo. As compras de talão já têm a data e a quantidade de cada artigo, e os mesmos artigos repetem-se todos os meses com quantidades parecidas. Faltava uma forma de, com um toque, juntar à lista o que se costuma comprar, na quantidade média.

A compra da Lista de 23/10/2026 repetia o talão do Lidl e inflacionava a média da Banana; o utilizador elimina-a no Histórico antes do bloco A (Q1 A).

## Decisão
- **D1** — Janela de dias 20 a 27, inclusive. Parâmetros `p_dia_ini` e `p_dia_fim` (por omissão 20 e 27), para se poder mudar sem migração.
- **D2** — Meses: os `p_meses` (4) mais recentes cuja janela já terminou. Se o dia de hoje for ≤ `p_dia_fim`, o mês atual não conta. Último mês = `date_trunc('month', (p_hoje - p_dia_fim)::timestamp)`.
- **D3** — Média = soma da quantidade do artigo na janela ÷ `p_meses` (um mês sem compra conta 0). 'un' → `quantidade`; 'kg' → `peso_g / 1000`.
- **D4** — Só são sugeridos os artigos comprados em pelo menos 2 dos 4 meses.
- **D5** — Arredondamento no Dart. 'un': ao inteiro mais próximo (0,5 sobe), mínimo 1. 'kg': em gramas inteiras, aos 100 g mais próximos (50 g sobe), mínimo 100 g.
- **D6** — Loja: a loja com mais compras distintas do artigo na janela; em caso de empate, a da compra mais recente. Lojas arquivadas ou eliminadas não entram nesta escolha (passa-se à seguinte). Sem nenhuma, o artigo não é sugerido. A média conta as compras de todas as lojas.
- **D7** — Artigos eliminados ficam de fora (`artigos.apagado_em`).
- **D8** — Aplicar mexe só nos artigos marcados: `ListaRepository.incluir(qtd: sugestão)`. Não há caminho de escrita novo nem tabela nova. Os artigos não sugeridos e o `qtd_padrao` dos artigos que já existiam ficam como estão.
- **D9** — Artigo já na lista da loja (`incluido`, ainda não comprado): a folha mostra a quantidade na lista. Se a sugestão for maior, a linha vem marcada com a sugestão. Se for igual ou menor, vem desmarcada com a quantidade atual (mantém-se a maior). Artigo já no carrinho (`incluido` e `comprado`): aparece **desmarcado**, com "no carrinho: Y" (Q4 B). Se o utilizador o marcar, o `incluir` põe `comprado = false` e o artigo sai do carrinho com a quantidade escolhida.
- **D10** — A RPC não devolve `ultima_compra`: o desempate (D6) faz-se no SQL e a data não aparece na folha. Fica fora por ser código sem uso.
- **D11** — O método fica em `EstatisticasRepository` (`sugestaoLista`), porque reutiliza `_rpc`, `_comRede` e o limite de tempo. Um repositório só para isto seria uma abstração de um só uso. Custo: um método a lançar `UnimplementedError` nas 4 implementações falsas com `implements`.

## Respostas às perguntas (2026-11-29)
- **Q1 A** — Contam as mesmas compras do Painel: sem as eliminadas e sem as que estão à espera do talão. A compra da Lista de 23/10/2026 conta, a menos que o utilizador a elimine no Histórico por repetir um talão. Com ela eliminada, a Banana fica em 1,6 kg.
- **Q2 A** — O botão fica no cabeçalho da Lista, num ícone antes do de partilhar (`Icons.auto_awesome_outlined`, dica "Sugerir lista do mês").
- **Q3 A** — É sempre a folha inferior, como o detalhe do Painel (o Material 3 limita-lhe a largura a 640 px no ecrã largo); não há diálogo acima de 800 px.
- **Q4 B** — O artigo sugerido que já está no carrinho aparece desmarcado, com "no carrinho: Y". Se for marcado, o `incluir` põe `comprado = false` e o artigo sai do carrinho com a quantidade escolhida.
- **Q5 A** — O "Anular" de um artigo que não estava na lista dessa loja usa `definirIncluido(incluido: false)`, que o deixa como habitual da loja. Não há método novo no `ListaRepository`.

## Consequências
- `sugestao_lista` é uma RPC só de leitura, `security invoker`, com `search_path = ''`, e só funciona com rede; não passa pela cache drift nem pela fila.
- Não há tabela nem caminho de escrita novos: aplicar usa o `ListaRepository.incluir` que já existia e "Anular" usa `repor`/`definirIncluido`.
- A média conta todas as lojas, mas a loja sugerida é a mais frequente (empate: a da compra mais recente); pode não ser a última onde o artigo foi comprado.
- Artigos comprados num só mês, artigos eliminados e lojas arquivadas ou eliminadas (na escolha da loja) ficam de fora.
- Uma compra da Lista que repita um talão conta a dobrar (Q1 A); resolve-se eliminando-a no Histórico.
- Sem a compra da Lista de 23/10/2026, a janela de 2026-08-01 a 2026-11-30 dá 41 artigos sugeridos e a Banana em 1,641 kg/mês.