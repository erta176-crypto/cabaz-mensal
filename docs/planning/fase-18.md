# Fase 18 · Mais lista, compras sem talão e preço por kg

**Estado:** concluída (portão confirmado pelo utilizador a 2026-11-29; publicada). Plano aprovado (2026-11-29; decisões da secção 2 respondidas pelo utilizador: A em todas). Blocos pela ordem A → B → C → D, um por conversa. A e B são só Dart; C e D têm migração, aplicada pelo utilizador no SQL Editor (decisão 0002). D vem depois de C, porque ambos redefinem `importar_lote` e `importar_seed`. Depois de aprovado, as tarefas avançam sem pedir aprovação (decisão 0005).

**Objetivo:** ver mais conteúdo (sobretudo na Lista com letra grande), não cortar o gráfico do preço, só contar uma compra da Lista com o talão (ou por escolha) e sem a duplicar, e comparar preços por kg ou por litro.

## 0. O que existe (confirmado, 2026-11-29)

### Cabeçalho e Lista
- `CabecalhoPagina` (`lib/features/shell/shell.dart`): linha do ☰ (☰, botão do Painel nas páginas sem barra, `Spacer`, ações); título por baixo (`titleLarge`, 1 linha, reticências); filtros em `Wrap`; pesquisa; `heroi`. A linha de cima só existe quando há ☰ ou ações. Sem filtros nem herói, a 400 px e letra 1,0, o cabeçalho tem ≈ 96 px mais a margem do sistema.
- Títulos das `Pagina`: "Painel e estatísticas", "Lista do mês", "Histórico", "Artigos e lojas", "Importar e exportar", "Definições". Só a Lista (partilhar) e o Histórico (lupa) têm ações, uma cada.
- `Pagina.encolheAoRolar` já existe (Histórico e Artigos): o cabeçalho vai num `NestedScrollView` com `floatHeaderSlivers`.
- Lista (`lib/features/lista/lista_page.dart`):
  - 3 `FiltroPilula` (Loja, Organizar, Modo).
  - `_HeroiLista`, só no modo Supermercado: duas colunas de 3 linhas e a barra.
  - `_Rodape`: a linha do orçamento (`_linhaOrcamento`, a vermelho quando passa) e "Adicionar" + "Concluir compra", em coluna quando `(largura − 12) / 2 < escala(150)`, ou seja, já com letra a 130 % a 360 px. No Planear só tem "Adicionar".
- `Escrita.atualizar` envia as colunas que recebe, e `LocalArtigosRepository.guardar` envia `artigo.toMap()` inteiro. Uma coluna nova do artigo que entre no `toMap` é apagada ao editar o artigo.

### Compras concluídas pela Lista
- RPC `concluir_compra` (`20261015120000_fase1a.sql`):
  - grava a compra com `origem = 'lista'` e as linhas;
  - grava os preços em `registos_preco` com **`origem = 'manual'`** (os `efeitos` de `LocalComprasRepository.concluir` gravam o mesmo na cache);
  - repõe os itens da lista.
  É idempotente pelo id e vai pela fila. Os preços entram logo no preço atual e no gráfico.
- **Importar o talão dessa compra hoje:** `analisarLidos` (`lib/import/taloes/importar_taloes.dart`) só marca "Já importado" com a mesma loja, data e **total ao cêntimo**, e `comprasExistentesDe` inclui as compras `lista`. Com total diferente (o normal) **a compra fica repetida**. Com total igual o talão não entra, e perdem-se as linhas, os descontos e os preços dele. `analisar_compras.dart` (CSV/XLSX) usa a mesma regra.
- **Quem conta as compras:**
  - RPCs `painel`, `historico_compras` e `artigos_do_painel` e a vista `resumo_por_loja` (versões atuais em `20261126000000_fase15_eliminar_compra.sql`; só filtram `apagado_em`);
  - o orçamento (cartão do Painel e linha da Lista) usa a `painel`;
  - os totais por mês e o mini-gráfico do Histórico são somados na app (`porMes`, `lib/domain/estatisticas.dart`);
  - leem também `compras`: `contarCompras`, `comprasDaLoja` (impede eliminar a loja), `locaisUsados`, `temDados`, `resumoDados` e `lerTudo` (cópia JSON em `exportar.dart`, exportação em `tabelasCompras`).
- No servidor há 1 compra `lista` e 162 `importacao`.
- `registos_preco.origem` aceita `talao`, `manual` e `lista`; os `lista` que existem vêm da app antiga, todos com datas antigas.
- `importar_seed` e `importar_lote` (versões atuais em `20261025000000_p0_ean.sql`) têm a lista de colunas explícita. O upsert de artigos do `importar_lote` reescreve as colunas que lista.

### Gráfico e preço por kg
- `DialogoVerArtigo` → `GraficoPreco` (`fl_chart` 1.2.0): o `LineTouchTooltipData` não usa `fitInsideHorizontally`/`fitInsideVertically` (existem na versão instalada e estão a `false`); a margem lateral é de 4 % do intervalo de datas.
- `registos_preco` só tem `preco_cent` (preço unitário, por kg nos artigos `kg`), sem o texto do talão nem a compra. Liga-se à linha da compra por artigo, loja, data e preço unitário: quase todos os registos `talao` têm linha, e só 2 têm dois textos.
- `linhas_compra` está só no servidor; o gráfico usa a cache de `registos_preco` e funciona sem rede.
- Cerca de 26 % das linhas de artigos à unidade têm a medida no texto (Pingo Doce ≈ metade, Lidl ≈ 1 em 8). Juntando o nome do artigo, cerca de 40 % dos artigos à unidade.
- O mesmo artigo tem embalagens de tamanhos diferentes que **só o texto distingue**, às vezes sem peso ("ARROZ BASMATI" e "ARROZ BASMATI XXL"). Um tamanho por artigo não chega.
- Armadilhas no texto:
  - "OVOS 12L" (tamanho L, não litros) e sacos do lixo "30L";
  - "2X250" sem unidade;
  - quantidade e preço colados ("200ML 3 X 0,89", "250 G1,59 x 2");
  - nomes cortados sem unidade.
- P1: `produtos_online.medida` é texto livre ("0.5 Kg | … €/Kg", "1 L | …", "40 Dos | …", "0.16 Kg").

## 1. Decisões
| # | Decisão |
|---|---|
| F1 | Nada de encolher texto (`FittedBox`, `textScaler` limitado); mantém-se a decisão 0016. |
| F2 | Título na linha do ☰, num `Expanded` que parte por palavras (sem reticências nem medições). No cabeçalho, o Painel passa a "Painel": "estatísticas" a 200 % não cabe e partiria a meio. O pedido aceita "parte ou passa para baixo"; escolho o que dá menos código. |
| F3 | Uma compra à espera do talão não entra em totais nem contagens: Painel, orçamento, resumo por loja, totais e número de compras do mês no Histórico, exportação CSV/XLSX. Aparece na lista do Histórico, entra na cópia JSON e continua a impedir que a loja seja eliminada. |
| F4 | Sem tabelas novas nem pacotes novos. As apps antigas continuam a funcionar com o servidor novo: um campo que falte no payload mantém o comportamento de hoje. |
| F5 | A medida é um só tipo no domínio (`lib/domain/medida.dart`: quantidade inteira em g ou ml), calculada na leitura. Só se guarda o que o utilizador define à mão. O P2 usa o mesmo leitor para `produtos_online.medida`; doses e unidades ficam para lá. |

## 2. Decisões respondidas (2026-11-29)
**Escolhida a opção A em Q1 a Q8.** As opções ficam abaixo como registo; não se reabrem.

**Q1 · Cabeçalho da Lista**
- Opção A — herói compacto, e o cabeçalho sai ao rolar para baixo e volta ao rolar para cima (`encolheAoRolar`). Vantagem: ao rolar fica quase o ecrã todo para a lista, sem perder os filtros. Desvantagem: ao rolar deixa de se ver o progresso.
- Opção B — cabeçalho fixo, com herói compacto. Vantagem: progresso sempre à vista. Desvantagem: com letra grande ganha pouco (os filtros continuam em 2 linhas).
- Recomendação: A.

**Q2 · Rodapé e linha do orçamento**
- Opção A — o rodapé fica numa linha: "+" só com ícone (48 px, dica e leitor "Adicionar artigo") e "Concluir compra". A linha do orçamento passa para o herói (nos dois modos; no Planear o herói mostra só "Estimado" e o orçamento). Vantagem: o rodapé baixa para ≈ 70 px. Desvantagem: o "+" não tem rótulo à vista, e o orçamento sai do ecrã ao rolar.
- Opção B — mantém-se "Adicionar" com rótulo e a linha do orçamento no rodapé, só encurtada. Vantagem: mais explícito. Desvantagem: com letra grande o rodapé continua com ≈ 150 px.
- Recomendação: A.

**Q3 · Onde se escolhe contar uma compra sem talão**
- Opção A — interruptor "Contar já, sem esperar pelo talão" em Concluir compra (desligado), e "⋮ → Contar sem talão / Esperar pelo talão" no Histórico. Vantagem: decide-se na hora ou depois. Desvantagem: mais um controlo em Concluir compra.
- Opção B — fica sempre à espera e só se muda no Histórico. Vantagem: Concluir compra não muda. Desvantagem: mais passos numa loja que nunca dá talão.
- Recomendação: A.

**Q4 · Importar o talão de uma compra da Lista** (mesma loja, data a ± 1 dia, a contar ou não)
- Opção A — o cartão do talão mostra "Substitui a compra da Lista de <data> (<valor>)", já marcado; ao importar, essa compra é eliminada na mesma transação. Vantagem: sem duplicados, e controlo quando há duas idas à loja. Desvantagem: mais uma linha no cartão.
- Opção B — substitui sem perguntar. Vantagem: nada a fazer. Desvantagem: duas idas à loja no mesmo dia (ou no seguinte) perdem uma compra sem aviso.
- Opção C — o utilizador elimina a duplicada no Histórico. Vantagem: quase sem código. Desvantagem: fácil de esquecer; os totais ficam a dobrar.
- Recomendação: A.

**Q5 · Os preços da compra da Lista quando o talão a substitui**
- Opção A — Concluir compra passa a gravar os preços com `origem = 'lista'` (hoje `manual`); ao substituir, esses preços (mesma loja, data e artigos da compra) são eliminados e ficam os do talão. Vantagem: o gráfico fica só com preços reais; até ao talão, a Lista usa o preço escrito. Desvantagem: mais uma regra na RPC.
- Opção B — ficam como hoje. Vantagem: nada a fazer. Desvantagem: o gráfico fica com o preço estimado e o real no mesmo dia.
- Recomendação: A.

**Q6 · A compra da Lista que já existe**
- Opção A — continua a contar (pode passar a "à espera" no Histórico). Vantagem: nenhum total muda sozinho. Desvantagem: fica diferente da regra nova.
- Opção B — a migração passa-a para "à espera". Vantagem: uma regra só. Desvantagem: o total desse mês baixa.
- Recomendação: A.

**Q7 · Onde se guarda o tamanho definido à mão**
Em todas as opções, `registos_preco` ganha o `texto` do talão (preenchido na importação e, nos antigos, a partir das linhas), e a leitura procura por esta ordem: definido à mão (mesma loja e texto) → medida no texto → medida no nome do artigo → desconhecido.
- Opção A — no artigo: `artigos.embalagens` (jsonb, chave "loja|texto normalizado"). Vantagem: definir é uma só escrita pela fila, e os registos novos herdam o tamanho sem fazer nada. Desvantagem: a coluna fica fora do `toMap` (por causa da armadilha da secção 0) e na cópia JSON as chaves vão com o slug da loja.
- Opção B — em cada registo (`embalagem_qtd`, `embalagem_medida`). Vantagem: o tamanho fica junto do preço. Desvantagem: definir escreve muitas linhas, e cada registo novo tem de copiar o tamanho na importação.
- Opção C — sem escolha manual, só a leitura. Vantagem: o mínimo. Desvantagem: o caso do pedido (o arroz "XXL") fica por resolver.
- Recomendação: A.

**Q8 · Gráfico com registos sem tamanho**
- Opção A — com 2 ou mais registos com tamanho, o gráfico é em €/kg (ou €/L) só com esses, e uma nota diz quantos ficaram de fora ("3 sem tamanho: definir em Embalagens"); com menos de 2, é o gráfico de hoje, por unidade. Vantagem: nunca mistura escalas. Desvantagem: há pontos que só aparecem depois de definidos.
- Opção B — comutador "por kg / por embalagem". Vantagem: nada fica escondido. Desvantagem: mais um controlo, e a vista por embalagem continua a misturar tamanhos.
- Recomendação: A.

## 3. Blocos

*Escritos com as opções escolhidas (A em todas).*

Comum a todos, no fim:
- `dart format --set-exit-if-changed lib test`, `flutter analyze` e `flutter test --reporter compact`, com a saída real;
- marcar o bloco; atualizar `ESTADO.md` e `mapa.md`;
- commit; `graphify update .`;
- APK release instalado com `adb install -r` (**nunca `flutter test` no telemóvel**);
- parar com o relatório do que ver no telemóvel.

Antes de editar um ficheiro partilhado, dizer o impacto segundo o grafo. Bug: primeiro o teste que falha.

### A · Título ao lado do ☰ e mais lista [x] (só Dart; 2026-11-29, visto no telemóvel pelo utilizador)
Ficheiros: `lib/features/shell/shell.dart`, `lib/features/lista/lista_page.dart`, `lib/features/painel/painel_page.dart`; testes `shell_test.dart`, `lista_test.dart`, `painel_page_test.dart`.

- T0. Antes de mudar, medir num teste a 360×760 com letra 1,3 (3 filtros, herói e orçamento) a altura visível da lista, e escrever o valor no plano.
  - **Medido: 14 px** (lista de y = 451 a y = 465, dentro da `AppShell`; a fonte de teste é mais larga do que a real). O mínimo de 1,5× fica fraco; o critério que conta é o dos 75 % depois de rolar.
- T1. `CabecalhoPagina`: uma só linha `Row(crossAxisAlignment: center)` com ☰, o botão do Painel (quando existe), o título (`Expanded`, `Semantics(header: true)`, sem `maxLines` nem reticências) e as ações. No ecrã largo, o título e as ações.
- T2. Título do Painel: "Painel". O rótulo do menu mantém-se.
- T3. `_HeroiLista`: um `Wrap(spaceBetween)` com "No carrinho **X de N** · valor" e "Estimado **valor**" (`tabularFigures`), por baixo a linha do orçamento (Q2) e depois a barra.
  - A linha do orçamento é branca: "Orçamento: faltam X · após a lista: Y" (ou "Orçamento: passou X · após a lista: −Y").
  - Quando Y < 0, a linha leva um ícone de aviso e a cor `anelPassou`: o vermelho não se lê sobre o azul (decisão 0016).
  - No Planear: só "Estimado" e o orçamento; sem orçamento e sem linhas, sem herói.
- T4. Lista com `encolheAoRolar: true`.
- T5. Rodapé no Supermercado: `IconButton.filledTonal` "+" de 48 px (dica "Adicionar artigo") e "Concluir compra" num `Expanded` (o texto parte se não couber); sai o `LayoutBuilder` que passava a coluna e sai a linha do orçamento. No Planear fica o botão "Adicionar" com rótulo.
- Testes:
  - ☰ e título com o mesmo centro vertical (400 px, letra 1,0 e 1,3), na Lista e no Histórico;
  - sem filtros nem herói, o cabeçalho tem < 72 px mais a margem;
  - letra ×2 a 360 px: título inteiro (sem reticências) e sem transbordos;
  - ecrã largo: sem ☰, título e ações na mesma linha;
  - ☰ ≥ 48 px;
  - Lista a 360×760 com letra 1,3: a altura visível da lista é ≥ 1,5× o valor do T0 e, depois de rolar, ≥ 75 % do ecrã; o cabeçalho volta ao rolar para cima;
  - deslizar uma linha continua a marcar; o "+" abre a folha de adicionar;
  - os dois textos do orçamento e o ícone quando passa;
  - Planear com herói só de estimado.
  Os testes que procuram os textos antigos atualizam-se, não se apagam.
- Telemóvel:
  - Painel, Lista, Histórico, Artigos, Importar e Definições com a letra do utilizador e a 200 %, deitado, claro e escuro;
  - na Lista: rolar, marcar, adicionar e abrir Concluir compra (sem gravar).

### B · Gráfico do preço sem cortes [x] (só Dart; 2026-11-29)
Ficheiros: `lib/features/estatisticas/grafico_preco.dart`, `test/ver_artigo_test.dart`.

- T1. Primeiro o teste que falha; depois `fitInsideHorizontally: true` e `fitInsideVertically: true` na dica.
- T2. Margem lateral de 8 % do intervalo (mínimo 1 dia), para o último ponto e a linha vertical não ficarem na borda.
- Testes: as duas opções ligadas; margem ≥ 8 % do intervalo; diálogo a 360 px com letra ×2 sem transbordos.
- Telemóvel: Ver artigo; tocar no primeiro e no último ponto: dica inteira dentro do diálogo e ponto afastado da borda.

### C · Compra concluída sem talão [x] (migração; 2026-11-29, aplicada e verificada no servidor)
Ficheiros:
- `supabase/migrations/<data>_fase18_espera_talao.sql`, `supabase/verificacao/fase18c.sql`, `supabase/verificacao/fase15.sql`;
- `lib/domain/{compra,estatisticas}.dart`;
- `lib/data/{repositorios.dart,providers.dart,supabase/supabase_repositorios.dart,local/repositorios_locais.dart}`;
- `lib/features/lista/concluir_compra_page.dart`;
- `lib/features/historico/{historico_page,detalhe_compra,eliminar_talao}.dart`;
- `lib/import/{previsualizacao,seed_modelo,importar_seed,exportar}.dart`, `lib/import/taloes/importar_taloes.dart`;
- `lib/features/importar_exportar/{importar_exportar_page,previsualizacao_taloes}.dart`;
- `lib/export/dados_export.dart`.

- T1. Migração (numa transação, com "como desfazer"):
  - `compras.espera_talao boolean not null default false`. Nenhuma linha muda (Q6).
  - `concluir_compra`: grava `coalesce((c->>'espera_talao')::boolean, false)`, e os preços passam a `origem = 'lista'` (Q5).
  - `painel`, `artigos_do_painel` e `resumo_por_loja`: só `espera_talao = false` (na vista, na junção, como o `apagado_em`).
  - `historico_compras`: devolve também `espera_talao`. O tipo de retorno muda, por isso é `drop function` e `create`, com o mesmo `revoke`/`grant`.
  - `importar_seed`: grava `espera_talao` (por omissão `false`).
  - `importar_lote`: aceita `substitui` (ids, por omissão vazio). Marca `apagado_em` nas compras do utilizador com `origem = 'lista'` e esses ids, e nos `registos_preco` `origem = 'lista'` com a mesma loja e data e os artigos das linhas dessas compras. Devolve `substituidas`.
- T2. `fase18c.sql` (só leitura): `painel`, `historico_compras` e `resumo_por_loja` contra a contagem direta sem as eliminadas e sem as à espera. `fase15.sql` passa a ter o mesmo filtro. **Parar**: o utilizador aplica a migração; depois verificar no servidor (SQL, logs) e correr `get_advisors`.
- T3. Domínio e dados:
  - `CompraNova.esperaTalao` no payload; os `efeitos` gravam os preços com `origem: 'lista'`;
  - `CompraResumo.esperaTalao`: um mapa sem o campo (cache antiga) conta como `false`;
  - `porMes` não soma nem conta as à espera, mas mantém-nas nas compras do mês;
  - `comprasExistentes` devolve também `id`, `origem` e `esperaTalao` (`CompraExistente` também);
  - `DadosRepository.definirEsperaTalao(id, valor)`: direto no servidor e só com rede, como `eliminarCompra`; depois invalida o Histórico e o Painel.
- T4. Concluir compra: `SwitchListTile` "Contar já, sem esperar pelo talão" (desligado). Desligado, a mensagem diz "Compra guardada; conta quando importares o talão.".
- T5. Histórico e detalhe:
  - "falta talão" (ícone e texto) na linha e no detalhe;
  - no "⋮", "Contar sem talão" (à espera) ou "Esperar pelo talão" (`lista` a contar), só nas compras `lista`;
  - sem rede, a mensagem de sempre.
- T6. Importação de talões (`analisarLidos`, `loteDosTaloes`, cartão):
  - as compras `lista` deixam de marcar um talão como "Já importado";
  - cada talão que entra procura uma compra `lista` candidata: mesma loja, data a ± 1 dia; desempata a data mais próxima e depois o total mais próximo; cada compra serve um só talão do lote;
  - o cartão mostra a caixa "Substitui a compra da Lista de <data> (<valor>)", marcada; marcada, o id vai em `substitui`;
  - a mensagem final diz quantas compras foram substituídas.
  A importação CSV/XLSX não muda (fica em `notas.md`).
- T7. Cópia JSON: `espera_talao` na exportação e opcional ao ler (`seed_modelo`, `importar_seed`). `tabelasCompras` deixa de fora as à espera.
- Testes:
  - payload com e sem o campo; preços com `origem 'lista'`;
  - `porMes`;
  - candidata: mesmo dia; ± 1; 2 dias não; outra loja não; duas candidatas; dois talões para uma compra; total igual já não dá "Já importado";
  - caixa desmarcada não substitui;
  - interruptor; marca e menu no Histórico; falha sem rede;
  - ida e volta da cópia JSON com e sem o campo; exportação sem as à espera.
- Telemóvel (dados reais, com o utilizador):
  - concluir uma compra: aparece "falta talão" no Histórico, e o Painel e o orçamento não mudam;
  - "Contar sem talão" e voltar atrás;
  - importar o talão: fica uma só compra, e o gráfico do artigo fica só com o preço do talão nesse dia;
  - concluir sem rede e depois ligar.

### D · Preço por kg ou litro [x] (migração; depois de C; 2026-11-29, aplicada e verificada no servidor)
Ficheiros:
- `supabase/migrations/<data>_fase18_embalagem.sql`, `supabase/verificacao/fase18d.sql`;
- `lib/domain/{medida.dart,modelos.dart}`;
- `lib/data/{repositorios.dart,local/repositorios_locais.dart}`;
- `lib/import/{analisar_compras,seed_modelo,importar_seed,exportar}.dart`, `lib/import/taloes/importar_taloes.dart`;
- `lib/features/artigos/ver_artigo.dart`, `lib/features/estatisticas/grafico_preco.dart`.

- T1. `medida.dart` (puro, testes primeiro):
  - `Medida(quantidade, g|ml)`;
  - `medidaDeTexto`:
    - exige a unidade (kg, g, gr, l, lt, ml, cl; vírgula ou ponto);
    - multiplica "6X1,5L" e "4X50G";
    - aceita a unidade colada a um número ("250 G1,59");
    - ignora litros > 10, quilos > 25, "2X250", "12 UN", doses e zero;
  - `precoPorMilCent(precoCent, medida)`, em cêntimos inteiros;
  - `chaveEmbalagem(lojaId, texto)`, com a regra de `chaveEscolha` (`texto` null → "loja|");
  - `medidaDoRegisto(registo, embalagens, nomeDoArtigo)`, pela ordem da Q7; nos artigos `kg` o preço já é por kg.
- T2. Migração:
  - `registos_preco.texto text`;
  - `artigos.embalagens jsonb not null default '{}'`, com `check (jsonb_typeof(embalagens) = 'object')`;
  - preencher `texto` nos registos `talao` a partir das linhas (artigo, loja, data e preço unitário; com dois textos, o primeiro por ordem alfabética);
  - `importar_lote` grava `texto` nos preços e **não mexe** em `embalagens` no upsert de artigos;
  - `importar_seed` grava `texto` e `embalagens`;
  - partir das versões da migração do bloco C.
  `fase18d.sql`: registos `talao` ainda sem texto. **Parar**: o utilizador aplica; verificar e correr `get_advisors`.
- T3. Modelos e importações:
  - `RegistoPreco.texto` e `Artigo.embalagens` são lidos no `fromMap`, mas **`Artigo.toMap` não inclui `embalagens`** (senão editar o artigo apagava-as); teste que o prova;
  - as importações de talões, CSV/XLSX e cópia JSON enviam o `texto`;
  - a cópia JSON leva `embalagens` com o slug da loja na chave, e a importação troca o slug pelo id novo.
- T4. `ArtigosRepository.definirEmbalagem(artigoId, chave, medida?)`: `_escrita.atualizar('artigos', id, {'embalagens': …})` pela fila; `null` limpa a chave.
- T5. Ver artigo (só artigos à unidade):
  - gráfico segundo a Q8: a medida (g ou ml) com mais registos; título "Preço por kg", "por litro" ou "por unidade"; a dica com o preço pago, o tamanho e o preço por kg;
  - o preço de cada loja com "≈ X/kg" quando o tamanho é conhecido;
  - secção "Embalagens": uma linha por loja e texto, com o tamanho, "sem tamanho" ou "(do texto)", e "Definir" (número e g, kg, ml ou L; "Limpar").
- Testes:
  - `medida` com as armadilhas da secção 0;
  - ordem de origem;
  - gráfico com todos, alguns e nenhum com tamanho, e misto g/ml;
  - definir e limpar (fila e cache); editar o artigo mantém as embalagens;
  - registo e artigo antigos sem os campos;
  - ida e volta da cópia JSON; lote com `texto`.
- Telemóvel:
  - "Arroz basmati": definir os dois tamanhos e ver o gráfico em €/kg;
  - um artigo com a medida no texto, sem definir nada;
  - importar um talão e ver o registo novo herdar o tamanho;
  - definir sem rede e depois ligar.

## Portão
- Verificação do `AGENTS.md` verde. Migrações de C e D aplicadas; `fase15.sql`, `fase18c.sql` e `fase18d.sql` sem diferenças inesperadas; advisors sem avisos novos.
- Web abaixo e acima de 800 px, claro e escuro. Telemóvel com os critérios de cada bloco.
- Documentação atualizada:
  - `ESTADO.md`, este plano e `mapa.md`;
  - `sincronizacao.md`: compras à espera, `embalagens` pela fila, preços `lista` eliminados ao substituir;
  - duas decisões novas: compras sem talão; tamanho da embalagem.
- Push só depois de o utilizador confirmar.

## Fora do âmbito
- Ligar o preço online ao artigo (P2); doses e unidades como medida.
- Substituir compras da Lista na importação CSV/XLSX.
- Apagar os preços de uma compra eliminada à mão.
- Aviso no Painel das compras à espera de talão.
