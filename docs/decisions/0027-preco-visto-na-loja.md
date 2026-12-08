# 0027 · Preço visto na loja

**Estado:** aprovada a 2026-12-08 (Fase 28; plano em `planning/fase-28.md`, com A em Q1, Q3, Q4 e Q5 e B na Q2). Ideia 7 do `planning/roteiro-ideias-supersave.md`. Sem migração e sem RPC. Um pacote novo no bloco B (`google_mlkit_barcode_scanning` 0.16.1) e nenhuma permissão nova.

## Contexto

Na loja, o preço que se vê na prateleira não tinha entrada rápida na app: só se editava o artigo (que grava um preço "manual") ou se importava um talão. Falta registar um preço avulso, à mão, à frente da prateleira — e que conte como os outros para o preço atual, o Comparar e o "Bom preço", sem contar para os gastos.

## Decisões

- **D1 · Origem:** `manual` (Q1 A). Sem migração; o `OrigemPreco` não muda.
- **D2 · Gravar:** método novo `ArtigosRepository.registarPreco({artigoId, lojaId, precoCent, texto})`, com a data de hoje e origem `manual`. Não grava se já houver um registo com o mesmo artigo, loja, dia e preço (Q3 A); devolve `true` se gravou. Funciona sem rede (cache e fila). O `guardar` do editar artigo não muda.
- **D3 · Embalagem:** o registo leva o `texto` do último registo desse artigo nessa loja que tenha `texto` (Q4 A). A folha mostra-o e deixa desligar ("Mesma embalagem do último talão: «LEITE UHT 1L»", marcada). Desligado ou sem nenhum → `texto` null.
- **D4 · Achar o artigo:** "Ler código de barras" (só Android) tira uma fotografia da embalagem (`image_picker`) e lê os códigos com o ML Kit (EAN-13/8 e UPC-A; Q2 B); vale o primeiro código com `normalizarEan` não nulo. Sem câmara → `null` e nada muda. O código de um artigo ativo escolhe-o; o de um desativado diz "O código está no artigo «X», que está desativado."; o de nenhum diz "O código <ean> ainda não está em nenhum artigo. Escolhe o artigo pelo nome; o código fica guardado nele." e abre o `DialogoLigar`. Ao guardar o preço, o EAN grava-se no artigo escolhido só se ele ainda não tiver EAN (pelo `guardar` que já existe, sem `precosCent`); se já tiver outro, a folha diz "O artigo já tem o código <ean>; este não fica guardado." e grava só o preço. Sem código válido: "Não consegui ler o código de barras. Põe o código direito e perto da câmara, com luz, e tenta outra vez. Ou procura pelo nome."
- **D5 · Loja:** começa na última loja escolhida nesta folha nas últimas 2 horas, se ainda estiver ativa (Q5 A); senão, nenhuma ("Escolhe a loja"). Guarda-se ao gravar um preço, só neste aparelho: tabela `estado`, chave `preco_visto_loja`, valor `<lojaId>|<data e hora ISO-8601 UTC>` (como o `dicasFotografiaProvider` da Fase 31). Só lojas não arquivadas.
- **D6 · Preço:** um campo, `centDeTexto`, maior que 0 ("0" é inválido), vírgula ou ponto. Artigo ao peso (`Unidade.kg`): preço por kg, sufixo "€/kg" e ajuda "Preço por kg da etiqueta"; senão sufixo "€". Mostra "Último preço nesta loja: 1,29 € a 03/11/2026" ou "Ainda sem preço nesta loja."
- **D7 · Depois de guardar:** a folha fica aberta e diz "Guardado: <artigo>, <preço> no <loja>." (ou "Esse preço já estava guardado hoje." se o `registarPreco` devolver `false`); o artigo e o preço limpam-se, a loja fica. Botão "Fechar".
- **D8 · Entrada:** um `ListTile` novo "Preço visto na loja" (ícone `Icons.sell_outlined`) no fim de `_abrirAtalhos`, em todas as plataformas (na web sem o botão do código de barras). Não é uma rota: abre `abrirFolhaPrecoVisto(context)`, uma folha inferior como a da sugestão da Lista.
- **D9 · Textos e acessibilidade:** pt-PT por extenso, frases curtas, sem ângulos; "Ler código de barras", "Procurar pelo nome", "Trocar", "Guardar preço", "Fechar". Cada mensagem com ícone e texto, nunca só cor; o texto nunca encolhe (decisão 0016); áreas de toque ≥ 48 px.
- **D10 · Conta para:** o preço atual (e daí o Comparar, P2 e "Bom preço"), o `UltimoPreco` e as estatísticas do artigo. Não conta para os gastos, o orçamento, o Painel ou o Histórico (nunca entra em `compras`).

## Respostas às perguntas (2026-12-08)

- **Q1 · Origem:** **A** — `manual`, sem migração.
- **Q2 · Achar o artigo:** **B** — pelo nome (`DialogoLigar`) ou pelo código de barras da embalagem, fotografado com o `image_picker` e lido com o ML Kit (só Android, sem permissão nova). O utilizador respondeu "A" a todas; o revisor registou A na Q2 por engano e já tinha feito os blocos B e D com a B. A 2026-12-08 o utilizador escolheu manter a B.
- **Q3 · Mesmo preço que o atual:** **A** — grava sempre, salvo se já houver o mesmo preço nessa loja no mesmo dia (renova a data do preço).
- **Q4 · Embalagem:** **A** — copiar o texto do último registo dessa loja, com a possibilidade de desligar.
- **Q5 · Loja ao abrir:** **A** — a última escolhida nesta folha nas últimas 2 horas, guardada só no aparelho; senão, nenhuma.

## Implementação

- **Bloco A:** `registarPreco` em `lib/data/repositorios.dart` (interface) e `lib/data/local/repositorios_locais.dart` (verdadeiro ou falso, sem gravar repetidos; bloqueio da cache e fila como as outras escritas).
- **Bloco B:** pacote `google_mlkit_barcode_scanning` 0.16.1 (`pubspec.yaml`, licença MIT e sem web; APK de release +15,2 MB pelo modelo embutido — como o OCR da Fase 7); `lib/features/artigos/ler_codigo.dart`: `LeitorCodigo` e `leitorCodigoProvider` (substituído nos testes), que fotografa com o `image_picker` e lê EAN-13/8 e UPC-A com o ML Kit.
- **Bloco C:** `lib/features/artigos/preco_visto_logica.dart` (sem UI): `artigoPeloCodigo` com `ResultadoCodigo` (`SemCodigo`, `ArtigoAchado`, `ArtigoDesativado`, `CodigoNovo`), `ultimoNaLoja`, `textoDaEmbalagem`, `valorLojaGuardada`/`lojaGuardada` (D5, validação do valor) e `precoDoCampo` (D6, validação do preço).
- **Bloco D:** `lib/features/artigos/folha_preco_visto.dart`: `lojaPrecoVistoProvider` (D5), `abrirFolhaPrecoVisto` (folha inferior, como `abrirFolhaSugestao`) e a folha com o menu `Loja`, os botões "Ler código de barras"/"Procurar pelo nome" (com `{bool? comCodigo}` só para os testes), o "Artigo"/"Trocar", as mensagens com ícone, "Último preço nesta loja", a caixa da embalagem (D3), o campo do preço (D6), "Guardar preço" (desligado sem loja, artigo ou preço válido) e "Fechar"; guarda com `guardar` (só o EAN pendente num artigo sem EAN), `registarPreco` e a loja, e mostra o resultado (D7). No `lib/features/shell/shell.dart`, `_abrirAtalhos` recebe o `ListTile` da D8 e o valor `atalhoPrecoVisto` (`'preco-visto'`) abre a folha em vez de `context.go`.

## Testes

`test/sync/sincronizacao_test.dart`, grupo "preço visto na loja" (bloco A: os 5 casos da gravação sem repetidos e sem rede); `test/preco_visto_logica_test.dart` (bloco C); `test/folha_preco_visto_test.dart` (bloco D, 17 testes): entrada pelo atalho e sem botão de código fora do Android; a loja guardada a 1 h, a 3 h e a arquivada; "Guardar preço" desligado sem loja, sem artigo e com o preço "0"; procurar pelo nome, guardar com o texto do último talão, limpar o artigo e manter a loja; caixa desligada → `texto` null; `registarPreco` a devolver `false`; código ativo escolhido sem `DialogoLigar`; código desativado; código novo com o `DialogoLigar` e gravação do EAN num artigo sem EAN; código novo num artigo que já tem outro EAN → sem `guardar` e com aviso; sem código válido; câmara fechada sem alterações; artigo ao peso com "€/kg"; ×2 a 360 × 640 sem transbordos. Substituem os `leitorCodigoProvider`, `lojaPrecoVistoProvider` e o repositório.