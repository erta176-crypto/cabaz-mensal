# Mapa do código

*Atualizar quando mudarem pastas, ficheiros, tabelas ou funções. Para relações entre peças, usar o graphify.*

## `lib/core/`
- `tema.dart`: paleta azul (decisão 0011): `ColorScheme` claro e escuro e o `ThemeExtension` `CoresCabaz` (gradiente do cabeçalho, verde de "dentro do limite", parte vazia das barras, fundo e texto dos filtros do cabeçalho; e, desde a decisão 0016, fundo dos ecrãs, sombra dos cartões, divisor suave, verde do anel, brancos sobre o azul e os raios; `CoresCabaz.of(context)`); `Cores` tem também as cores das cadeias e das categorias; `estiloBotaoSobreGradiente` (☰ e sol/lua, 36 px à vista e 48 de toque).
- `desbloqueio.dart`: `Desbloqueio` (`disponivel`, `pedir`) com o `local_auth` (biometria ou PIN do telemóvel, só Android; Fase 8); `semDesbloqueio` traduz os códigos de erro; `desbloqueioProvider` substitui-se nos testes.

## `lib/domain/`: modelos e regras puras
- `dinheiro.dart`: dinheiro sempre em cêntimos inteiros e pesos em gramas.
- `texto.dart`: pesquisa sem acentos.
- `ean.dart`: `normalizarEan` (EAN-8/13, GTIN-14; UPC-A e GTIN-14 com 0 à frente → EAN-13; dígito de controlo GS1).
- `compra.dart`: cálculos de Concluir compra.
- `medida.dart`: `Medida` (g ou ml), `medidaDeTexto`, `precoPorMilCent`, `chaveEmbalagem`, `medidaDoRegisto` (definida → texto → nome) e o JSON de `artigos.embalagens` (decisão 0018).
- `preferencias.dart`: preferências e gestos; `ModoTema` (Sistema/Claro/Escuro).
- `orcamento.dart`: `Orcamento`, `idOrcamento` (uuid v5 determinístico), `nivel` (ok/quase/passou a 80 % e 100 %), `percentagemGasta`, `compararOrcamento`.
- `estatisticas.dart`: períodos e filtros do Painel, `DadosPainel` (resultado da RPC `painel`), `BarraPainel`, `DetalhePainel` e `ArtigoDetalhe` (RPC `artigos_do_painel`), `CompraResumo` (RPC `historico_compras`; `esperaTalao`), `MediaCompra` (média por artigo da RPC `sugestao_lista`; Fase 19), `mesesCompletos`, `categoriasTopo`, `porMes`, `localSemLoja` e `mesesDoGrafico` (Histórico).
- `produto_online.dart`: `ProdutoOnline` (uma linha da RPC `produtos_online_atuais`; P2, decisão 0020).

## `lib/data/`: a única pasta que fala com o Supabase e com o drift
- `repositorios.dart`: as interfaces e os erros `ErroDados` e `ErroSemResposta` (escrita que passou do tempo; a operação pode ter ficado gravada) (inclui `OrcamentosRepository`, implementado em `local/repositorios_locais.dart` sobre a tabela sincronizada `orcamentos`).
- `providers.dart`: os providers Riverpod; `temaProvider` (tema deste aparelho, chave `tema` na tabela `estado`); `bloqueioProvider` (bloqueio com biometria ligado neste aparelho, chave `bloqueio`; ligar pede um desbloqueio; sair da conta apaga-o). `refazerQuandoVoltarARede`: o Painel, o Histórico, as linhas da compra e a sugestão da lista (`sugestaoListaProvider`; Fase 19), com erro ou dados da cache, voltam a pedir quando `online` passa de false a true. Desde o P2, também os preços online (`produtosOnlineProvider`; decisão 0020) e `ultimosRegistosProvider` (o último registo de cada artigo e loja, para o Comparar).
- `local/`: base drift genérica (tabela `registos` com JSON por linha, fila `pendentes`, `estado`) e os repositórios locais.
- `sync/`: a sincronização ([`sincronizacao.md`](sincronizacao.md)).
  - `escrita.dart`: grava na cache e põe na fila.
  - `sincronizador.dart`: envio e receção.
  - `servidor_supabase.dart`: a ligação ao Supabase.
- `supabase/`: autenticação, consultas de compras e dados (importar, exportar, apagar, resumo; eliminar e repor talões, e `semComprasEliminadas`/`comprasExistentesDe`, que deixam as compras eliminadas fora da cópia JSON, das exportações e da deteção de repetidos). `base.dart`: tradução de erros e os auxiliares de tempo `lerComRede`, `escreverComLimite` e `buscarPaginas` (leitura por páginas, com limite por página).
  - `supabase_estatisticas.dart`: RPC `painel` (com cache do último resultado na tabela `estado`, chave `painel:<período>:<loja|todas>`) e `historico_compras`, `artigos_do_painel` (artigos de uma barra) e linhas de uma compra (só com rede). Cada pedido tem um limite de 10 s; esgotado, conta como sem rede (decidido no portão da Fase 2: no Android, sem ligação, o pedido podia ficar preso). Desde a Fase 19, também `sugestao_lista` (média por artigo para sugerir a lista, só com rede). Desde o P2, também `produtos_online_atuais` (preços online para o Comparar, só com rede; decisão 0020).

## `lib/import/`: importação sem interface, testável
- `taloes/`: `texto_pdf.dart` (`textoDoPdf`, com o `pdfrx`), `talao.dart` (`TalaoLido`, `LinhaTalao`), `pingo_doce.dart`, `lidl.dart`, `leclerc.dart`, `mercadona.dart`, `intermarche.dart` (leitores; o do Intermarché lê o papel por fotografia; o do Mercadona lê o texto do OCR e a fatura simplificada em PDF, e escolhe o total que bate com a soma), `ler_talao.dart` (`lerTalao`: reconhece a loja) e `importar_taloes.dart` (`analisarTaloes` = `lerTaloes` + `analisarLidos`: estado de cada talão e artigo de cada linha; `analisarLidos` volta a analisar o lote depois das correções da pré-visualização; `loteDosTaloes`: lote para a `importar_lote` e aliases a gravar; `repartirDesconto`), `seccoes.dart` (secção do talão → categoria sugerida). Fotografias (Fase 7): `linhas_ocr.dart` (`CaixaOcr`, `linhasDasCaixas`: caixas do OCR → uma linha por artigo; `normalizarOcr`; `Faixa`, `faixasDa`, `caixasDaFaixa`), `ler_fotos.dart` (`lerFotos`: imagem inteira e, se não bater, em faixas; OCR injetável) e `texto_foto.dart` (ML Kit no aparelho; `ocrDoAparelho`). Testes com talões fictícios em `test/fixtures/taloes/`; `test/taloes/taloes_reais_test.dart` verifica os reais de `dados-privados/` (saltado sem a pasta).
- Cópia completa JSON (formato v2 do `cabaz-seed.json`): `seed_modelo.dart`, `importar_seed.dart`, `exportar.dart`. Com os orçamentos (lista opcional `orcamentos`; o id é recalculado na importação).
- Ficheiros CSV e XLSX:
  - `tabela_lida.dart`: leitura;
  - `valores.dart`: datas e quantidades;
  - `campos.dart`: campos e palpite pelo cabeçalho; CSV da app antiga;
  - `analisar_artigos.dart`, `analisar_compras.dart`, `analisar_lista.dart`: estado por linha;
  - `previsualizacao.dart`: `Catalogo`, `LoteImportacao` → RPC `importar_lote`.

## `lib/export/`
- `dados_export.dart`: tabelas com as colunas da ida e volta.
- `tabela_export.dart`: CSV `;` + BOM, XLSX.
- `escrever_pdf.dart`: letra em `assets/fonts/`.
- `texto_lista.dart`: TXT com emojis, também usado na partilha da Lista.

## `lib/features/`: um diretório por ecrã
- `shell`: navegação com corte a 800 px e faixa de sincronização; "Importar talão" no menu lateral e `botaoImportarTalao` (botão flutuante do Painel e do Histórico, só no ecrã estreito) abrem os atalhos de importação (Fase 12; decisão 0016); `Pagina` com `CabecalhoPagina` (gradiente com uma linha ☰, título e ações, em que o título parte por palavras, e por baixo filtros, pesquisa e `heroi`; com `cartoesSobreCabecalho` o corpo sobe 56 px por cima do azul; fixo, a rolar com a lista abaixo de 500 px de altura, ou com `encolheAoRolar` a sair ao rolar para baixo e a voltar ao rolar para cima; quando rola, uma faixa fixa cobre a barra de estado) e botão flutuante que se esconde ao rolar para baixo; `filtro_pilula.dart` (`FiltroPilula`, `CampoPesquisa`); `tema_controlos.dart` (botão sol/lua no menu lateral e menu Tema das Definições; menu Espaço do texto e `EspacoDoTexto`, decisão 0022).
- `entrada`: email e palavra-passe (com botão para a mostrar).
- `bloqueio`: `CamadaBloqueio`, no `builder` do `MaterialApp.router`, por cima de todas as rotas (Fase 8): com sessão e bloqueio ligado, bloqueia ao abrir e ao voltar depois de 5 min (`AppLifecycleListener`, `agoraProvider`); ecrã com "Desbloquear" (pede logo) e "Sair".
- `lista`: Lista do mês (cabeçalho que sai ao rolar, com o carrinho, o estimado, a linha do orçamento e o progresso; no Planear só o estimado e o orçamento; um cartão por grupo com a faixa da categoria, `GrupoLista.previsao` com o grupo fechado; rodapé numa linha com "+" e "Concluir compra"; decisão 0016 e Fase 18) e Concluir compra. `sugestao_logica.dart` (Fase 19, sem UI): `SugestaoLinha`, `arredondarSugestao` e `montarSugestoes` cruzam as médias da RPC `sugestao_lista` com artigos, lojas, itens e preços. `folha_sugestao.dart` (Fase 19, bloco C): ícone "Sugerir lista do mês" no cabeçalho da Lista, folha inferior sempre (Q3 A) com os grupos por loja, `Checkbox`, alteração de quantidade e rodapé com o estimado e "Juntar à lista"; o "Anular" usa `repor` ou `definirIncluido(false)`. `texto_lista_logica.dart` (Fase 30, bloco A; sem UI): `PedidoTexto`, `lerTextoLista` (parte o texto, tira as marcas e lê a quantidade), `candidatosPara` (só artigos ativos, plural e palavras com dígitos, ordem da D5) e `qtdParaArtigo` (peso ou quantidade lida, ou a habitual da linha). `folha_texto_lista.dart` (Fase 30, bloco B): ícone `edit_note` "Lista a partir de texto" no cabeçalho da Lista, folha com a loja, campo de várias linhas e "Procurar artigos"; depois uma linha por pedido com o que se escreveu, `Checkbox`, escolha do artigo, quantidade e "Alterar"; "Juntar N à lista" soma as linhas do mesmo artigo e o "Anular" usa `repor`/`definirIncluido(false)`.
- `artigos`: Artigos, categorias e lojas (tocar numa categoria mostra os seus artigos; renomear para um nome existente abre `DialogoJuntarCategoria`); `ver_artigo.dart` (Ver artigo com preços por loja e evolução do preço, aberto a partir de Artigos, Lista, Painel e detalhe da compra; nos artigos à unidade, gráfico por kg, litro ou unidade e "≈ X/kg" em cada loja); `dialogo_embalagem.dart` (secção "Embalagens" e diálogo do tamanho).
- `importar_exportar`: `/importar?tipo=taloes|camera|galeria` (`AtalhoImportar`) escolhe o tipo e, no Android, abre o seletor; pré-visualização e arrastar e largar na web; "Talões (fotografia)" só no Android (câmara e galeria com o `image_picker`, OCR com `ocrFotosProvider`, fotografia recuperada com `retrieveLostData`, cópias temporárias apagadas ao importar ou cancelar); "Talões (PDF)" com `previsualizacao_taloes.dart` (um cartão por talão, estado e linhas; corrigir, apagar e acrescentar linhas, linhas por reconhecer, total e data, ver a fotografia).
- `definicoes`: conta, sincronização, `sairDaConta` (também usado pelo ecrã de bloqueio), interruptor do bloqueio (só onde o aparelho o permite), tema, gestos.
- `historico/grafico_historico.dart`: `MiniGraficoMeses` (barras dos meses no cabeçalho do Histórico; tocar rola até ao mês) e `LogoLoja` (iniciais na cor da loja). Decisão 0016.
- `painel`: Painel e estatísticas (filtros de período e loja; total no herói do cabeçalho e cartões por cima do azul; Compras, Média e Poupança; gráficos; aviso quando os dados vêm da cache; tocar numa loja ou categoria abre `folha_detalhe.dart` com os artigos); `graficos_painel.dart` (`HeroiPainel` e `AnelOrcamento`, `DonutLojas` e `PintorDonut`, `LinhasCategoria`; decisão 0016); `orcamento_cartao.dart` (cartão do orçamento do mês e diálogo "Editar orçamento").
- `historico`: Histórico (filtros, pesquisa por artigo, alias, EAN ou texto do talão, lista por mês) e detalhe da compra (ao lado a partir de 800 px); `eliminar_talao.dart` ("⋮ → Eliminar talão", confirmação; "Anular" repõe; nas compras da Lista, "Contar sem talão" / "Esperar pelo talão"). Compras à espera do talão: marca "falta talão" (`MarcaFaltaTalao`) na linha e no detalhe, fora do total e do número do mês. `analise_talao.dart` (Fase 27, bloco A; sem UI): `analisarCompra`, `AnaliseCompra`, `AnaliseLinha`, `Referencia` e `EstadoPreco` comparam cada linha com o preço mais baixo do mesmo artigo nos 183 dias anteriores, na mesma escala (decisão 0023).
- `estatisticas`: componentes de gráficos partilhados pelo Painel e pelo Ver artigo (`corDeHex` e `corDaLoja`, regra única da cor da loja: a guardada `#rrggbb`, senão a da cadeia pelo nome, senão `primary`; usada também na Lista, Histórico e Artigos; `coresCategoria`, fundo, realce e emoji de uma categoria pelo nome; `textoSobre` e `iniciaisLoja` para o logótipo da loja; `GraficoMeses` (lista dos meses com barras horizontais, decisão 0021) e `GraficoPreco` com `fl_chart`).
- `comparar`: ecrã "Comparar preços" (P2, bloco C; decisão 0020) em `/comparar`, destino do menu lateral entre Artigos e Importar e exportar, fora da barra inferior. `comparar_logica.dart` (bloco B2; sem UI): `Escala`, `Oferta`, `SecaoComparacao` e `compararOfertas` (pesquisa por nome, escala de cada oferta e ordem; os dias de "antigo" contam-se com `DateTime.utc`, por causa da hora de verão). `comparar_page.dart`: pesquisa por nome, secções "Por kg", "Por litro" e "Por unidade", a linha de cada oferta com o preço da escala e o pago por baixo, "Mais barata" (ícone + texto) e "+N %", antigas e desatualizadas sem destaque, "A procurar preços online…" ou a mensagem de erro por cima (os meus preços aparecem sempre), tocar numa oferta minha abre o Ver artigo.

## `supabase/migrations/`
- `fase0`: tabelas, RLS, `importar_seed`.
- `fase1a`: `apagado_em`, lista do mês, `preferencias`, `concluir_compra`.
- `fase1b`: índices únicos completos em lojas e categorias, `agora()`, `importar_lote`.
- `p0_ean`: `artigos.ean` (opcional, `check` de formato, índice não único), `precos_atuais.fonte`, `importar_seed` e `importar_lote` com `ean` (o lote não apaga um `ean` existente).
- `fase2`: RPC `painel` e `historico_compras` (só leitura, `security invoker`).
- `fase4_orcamentos`: tabela `orcamentos` (mês, categoria ou total, valor; único por utilizador/mês/categoria) e `apagar_todos_dados` com orçamentos; `fase4_orcamentos_tempo_real`: tabela na publicação de tempo real.
- `fase14_artigos_do_painel`: RPC `artigos_do_painel` (só leitura, `security invoker`; artigos de uma barra do Painel, com a soma igual à barra).
- `fase15_eliminar_compra`: `compras.apagado_em`; `painel`, `historico_compras`, `artigos_do_painel` e `resumo_por_loja` ignoram as compras eliminadas.
- `p1_produtos_online`: tabelas globais `produtos_online` (preço atual por `(cadeia, codigo)`, `obtido_em`, `valido_ate`, `erro`) e `produtos_online_seguidos` (URLs a ler), só leitura para `authenticated`; `pg_cron` e `pg_net`; agendamento diário da função `precos-pingo-doce` às 04:30 UTC, com o URL e a chave lidos do Vault (decisão 0015).
- `fase18_espera_talao`: `compras.espera_talao`; `painel`, `artigos_do_painel` e `resumo_por_loja` não contam as compras à espera; `historico_compras` devolve o campo; `concluir_compra` grava-o e os preços ficam `lista`; `importar_seed` grava-o; `importar_lote` aceita `substitui`.
- `fase18_embalagem`: `registos_preco.texto` (preenchido nos antigos a partir das linhas) e `artigos.embalagens`; `importar_seed` grava os dois e `importar_lote` grava o `texto` sem tocar em `embalagens`.
- `fase19_sugestao_lista`: RPC `sugestao_lista` (só leitura, `security invoker`; média por artigo na janela dos dias 20 a 27 dos últimos 4 meses e loja sugerida; decisão 0019).
- `p2_produtos_online_atuais`: RPC `produtos_online_atuais` (só leitura, `security invoker`; os preços online com `desatualizado` calculado no servidor; decisão 0020).
- `fase24_orcamentos_copia`: `importar_seed` grava e conta os orçamentos (`payload -> 'orcamentos'`, opcional).

## `supabase/functions/`
- `precos-pingo-doce/`: Edge Function (Deno, sem pacotes) que lê as páginas de produto dos seguidos e grava em `produtos_online`, com os limites da decisão 0015. `ler.ts` (funções puras: ler a página, URL permitido, escolher os mais antigos, recusar antes de 12 h), `index.ts` (pedidos e `upsert` pelo REST com a chave secreta) e `ler_test.ts` (`deno test`).

## `supabase/verificacao/`
- SQL para correr no servidor: `fase14.sql` compara cada barra do `painel` com a soma de `artigos_do_painel` (tem de dar 0 diferentes); `fase15.sql` compara o `painel`, o `historico_compras` e o `resumo_por_loja` com uma contagem direta sem as compras eliminadas nem as à espera do talão, e conta as eliminadas; `fase18c.sql` faz o mesmo, confirma que o `historico_compras` devolve as à espera e conta essas compras e os preços `lista`. Correr os três depois de mexer em compras ou nas RPCs. `fase18d.sql` confirma o `texto` dos registos de talão. `fase19.sql` repete a consulta da `sugestao_lista` por artigo (com o `user_id` a substituir), mostra os limites da janela para três datas e conta os artigos sugeridos (41 a 2026-11-29). `p2_bechamel.sql` (P2, bloco 0) corrige a linha e os registos de preço do "BECHAMEL PD 200ML 3 X 0,89" de 22/11/2026 (quantidade 3, 0,89 €), com `select` antes e depois; é o único que escreve.

## `test/`
- Servidor falso em memória e drift em memória (`test/sync/`). Nenhum teste usa o Supabase real.
