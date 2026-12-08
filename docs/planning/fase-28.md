# Fase 28 · Preço visto na loja

**Estado:** APROVADA a 2026-12-08 (main `7e8e5e7`). Respostas do utilizador: **A em Q1, Q3, Q4 e Q5; B na Q2** (secção 2; ver a nota da Q2). Ideia 7 do [`roteiro-ideias-supersave.md`](roteiro-ideias-supersave.md). Blocos A → B → C → D → E, um por conversa. **Sem migração e sem RPC.** Entra **um pacote** (`google_mlkit_barcode_scanning` 0.16.1) e **nenhuma permissão nova**.

**Executor:** GLM 5.3 (A, B e D), DeepSeek V4.1 Flash (C). Se um bloco do DeepSeek falhar a revisão, repete-se com GLM 5.3; se falhar com GLM 5.3, divide-se. **Revisor:** Claude Opus.

**Commit base:** preenchido pelo executor. Antes de alterar qualquer ficheiro, correr `git rev-parse HEAD` e `git status --porcelain`; se o working tree não estiver limpo, PARAR e registar no relatório.

**Objetivo:** na loja, registar depressa o preço que se vê na prateleira: escolher a loja, achar o artigo (pelo código de barras da embalagem ou pelo nome), escrever o preço e guardar. O preço conta para o preço atual, o Comparar e o "Bom preço" da Fase 27; nunca conta para os gastos.

## Pré-requisito 0
Nenhum.

## 0. O que existe (confirmado a 2026-12-08, main `7e8e5e7`)
- **Preço à mão hoje:** editar um artigo grava "Preço no <loja>" pelo `ArtigosRepository.guardar(artigo, precosCent: …)` (`lib/data/repositorios.dart:91-97`; implementação em `lib/data/local/repositorios_locais.dart:271-304`): origem `'manual'`, data de hoje, **sem `texto`**, e **não grava se o preço for igual ao preço atual dessa loja**, seja de que dia for (`:293`).
- `OrigemPreco { talao, manual, lista }` (`lib/domain/modelos.dart:164`); `RegistoPreco.fromMap` usa `OrigemPreco.values.byName` (`:193`): uma origem nova rebentava nas apps antigas.
- **Preço atual:** o último registo de cada (artigo, loja), por data e depois `criado_em` (`precosAtuaisDe`, `repositorios_locais.dart:335`; `_porDataECriadoEm`).
- **Comparar:** um registo com mais de 183 dias fica "antigo" e não conta (`lib/features/comparar/comparar_logica.dart:146`). Por isso voltar a ver o mesmo preço tem valor: renova a data.
- **Escala de um registo** (Fase 18, decisão 0018): `medidaDoRegisto` (`lib/domain/medida.dart:95-110`) usa a embalagem definida para `(loja, texto)`, depois o tamanho escrito no `texto`, depois o do nome do artigo. Um registo **sem `texto`** de um artigo "Leite meio-gordo" fica na escala "unidade", enquanto os registos do talão ("LEITE UHT 1L") ficam em €/L: a análise da Fase 27 e o Comparar não os comparam.
- `registos_preco.texto` existe no servidor (`supabase/migrations/20261130000000_fase18_embalagem.sql:21`) e na cache; a escrita pela fila (`_escrita.inserir`) envia o mapa inteiro.
- **EAN:** `Artigo.ean` (`modelos.dart:116-117`), `normalizarEan` (`lib/domain/ean.dart`, aceita EAN-8, UPC-A, EAN-13 e GTIN-14). No servidor só há um `check` de formato e um índice **não único** (`20261025000000_p0_ean.sql:5-12`); a app recusa um EAN repetido no diálogo do artigo (`lib/features/artigos/dialogos.dart:99-106`). Hoje só 1 artigo tem EAN (roteiro, 2026-12-06).
- **Fotos das etiquetas (roteiro):** o código de barras **da embalagem** é um EAN normal nas 5 lojas; o da etiqueta só no E.Leclerc, Pingo Doce e Intermarché. Ler o preço da etiqueta por OCR fica fora.
- **Escolher um artigo pelo nome:** `DialogoLigar` (`lib/features/importar_exportar/previsualizacao_taloes.dart:414`), público, recebe `artigos`, pesquisa pelo nome ou EAN (`artigoCorresponde`) só nos ativos e devolve o `Artigo` escolhido.
- **Câmara:** `image_picker` (já no `pubspec.yaml`) abre a câmara do sistema **sem permissão nova**; o `seletorFotosProvider` dos talões está em `importar_exportar_page.dart:102-119`. `fotosNoAparelho` (`:82-83`) = só Android.
- **ML Kit:** `google_mlkit_text_recognition` 0.17.1 com `google_mlkit_commons` 0.13.0 (`pubspec.lock:536-550`). As regras do R8 em `android/app/proguard-rules.pro` já guardam `com.google.mlkit.**`.
- **Compatibilidade (pub.dev, 2026-12-08):** `google_mlkit_barcode_scanning` 1.0.x pede `google_mlkit_commons ^1.0.x` (**incompatível** sem subir também o OCR para 1.0.x); a **0.16.1** pede `google_mlkit_commons ^0.13.0` (**compatível**), `sdk ^3.12.0`, `flutter >=3.44.0`, licença MIT, sem web. A dependência nativa Android (modelo incluído ou do Google Play) **não confirmei**.
- **Atalhos do "+":** `_abrirAtalhos` (`lib/features/shell/shell.dart:181-218`) mostra uma folha com `ListTile`s ("Talão em PDF", "Fotografar talão", "Talão da galeria", "Outro ficheiro") e navega para o caminho escolhido. O mesmo `_abrirAtalhos` serve o "Importar talão" do menu lateral.
- **Guardar só no aparelho:** tabela `estado` com `lerEstado`/`gravarEstado` (`lib/data/local/base_local.dart:213-217`); a Fase 31 acede-lhe por um provider próprio que os testes substituem (`dicasFotografiaProvider`, decisão 0026).
- **Providers que a folha usa (já existem):** `lojasProvider`, `artigosProvider`, `registosPrecoProvider(artigoId)` (`lib/data/providers.dart:268`), `artigosRepositoryProvider`, `baseLocalProvider`.
- Os falsos de `ArtigosRepository` nos testes (`test/ver_artigo_test.dart:41`, `test/importar_gravacao_test.dart:64`, `test/importar_fotos_test.dart:46`) usam `noSuchMethod`: um método novo na interface não os parte.
- Dinheiro: `centDeTexto` (`lib/domain/dinheiro.dart:19`); formatos em `lib/core/formatos.dart`.

## 1. Decisões (seguem as respostas da secção 2; registar no bloco D numa decisão nova `0027-preco-visto-na-loja.md`)

- **D1 · Origem:** `manual` (Q1 A). Sem migração; o `OrigemPreco` não muda.
- **D2 · Gravar:** método novo `ArtigosRepository.registarPreco({artigoId, lojaId, precoCent, texto})`, com data de hoje e origem `manual`. **Não grava** só se já houver um registo ativo com o mesmo artigo, loja, **dia** e preço (Q3 A); devolve `true` se gravou. Funciona sem rede (cache e fila). O `guardar` do editar artigo **não muda**.
- **D3 · Embalagem:** o registo leva o `texto` do último registo desse artigo **nessa loja** que tenha `texto` (Q4 A). A folha mostra-o e deixa desligar ("Mesma embalagem do último talão: «LEITE UHT 1L»", marcada). Desligado ou sem nenhum → `texto` null.
- **D4 · Achar o artigo** (Q2 B):
  - "Procurar pelo nome" abre o `DialogoLigar` com os artigos;
  - "Ler código de barras" (só Android: `fotosNoAparelho`) abre a câmara do sistema pelo `image_picker`, lê os códigos EAN-13, EAN-8 e UPC-A da fotografia com o ML Kit e usa o **primeiro código válido** por `normalizarEan`;
  - código de um artigo **ativo** → esse artigo fica escolhido;
  - código só de um artigo **desativado** → "O código está no artigo «X», que está desativado." e nada fica escolhido;
  - código de nenhum artigo → "O código <ean> ainda não está em nenhum artigo. Escolhe o artigo pelo nome; o código fica guardado nele." e abre o `DialogoLigar`. Ao guardar o preço, o EAN grava-se no artigo escolhido **só se ele ainda não tiver EAN** (pelo `guardar` que já existe, sem `precosCent`); se já tiver outro, a folha diz "O artigo já tem o código <ean>; este não fica guardado." e grava só o preço;
  - nenhum código válido → "Não consegui ler o código de barras. Põe o código direito e perto da câmara, com luz, e tenta outra vez. Ou procura pelo nome.";
  - câmara fechada sem fotografia → nada muda.
- **D5 · Loja:** começa na última loja escolhida nesta folha **nas últimas 2 horas**, se ainda estiver ativa (Q5 A); senão, nenhuma ("Escolhe a loja"). Guarda-se ao gravar um preço, só no aparelho: tabela `estado`, chave `preco_visto_loja`, valor `<lojaId>|<data e hora ISO-8601 UTC>`. Só lojas não arquivadas.
- **D6 · Preço:** um campo; aceita vírgula ou ponto (`centDeTexto`); tem de ser maior que 0. Artigo ao peso (`Unidade.kg`): o preço é por kg, sufixo "€/kg" e ajuda "Preço por kg da etiqueta"; senão sufixo "€". Mostra também "Último preço nesta loja: 1,29 € a 03/11/2026" ou "Ainda sem preço nesta loja.".
- **D7 · Depois de guardar:** a folha fica aberta e diz "Guardado: <artigo>, <preço> no <loja>." (ou "Esse preço já estava guardado hoje." se o `registarPreco` devolver `false`); o artigo e o preço limpam-se, a loja fica. Botão "Fechar".
- **D8 · Entrada:** um `ListTile` novo "Preço visto na loja" (ícone `Icons.sell_outlined`) no fim de `_abrirAtalhos`, em todas as plataformas (na web sem o botão do código de barras). Abre a folha `abrirFolhaPrecoVisto(context)`, não uma rota.
- **D9 · Textos e acessibilidade:** pt-PT, por extenso, alinhados à esquerda, frases curtas; botões "Ler código de barras", "Procurar pelo nome", "Trocar", "Guardar preço", "Fechar"; o texto nunca encolhe (decisão 0016); áreas de toque ≥ 48 px; cada mensagem com ícone **e** texto, nunca só cor.
- **D10 · Conta para:** preço atual, Ver artigo, Comparar e "Bom preço" da Fase 27 (já aceitam qualquer origem). Não conta para gastos, Painel nem Histórico (não é compra).

## 2. Perguntas respondidas (2026-12-08)
As decisões D1 a D10 seguem estas respostas. O executor não as muda.

**Nota da Q2:** o utilizador respondeu "A em todas"; o revisor registou por engano as decisões com a B na Q2 (a recomendação) e os blocos B e D foram feitos assim. Na revisão do bloco D (2026-12-08) o utilizador escolheu manter a B.

**Q1 · Origem do registo**
- Opção A — Reutilizar `manual`. Vantagem: sem migração e sem risco nas apps antigas (`byName`). Desvantagem: não distingue "editei o artigo" de "vi na loja".
- Opção B — Origem nova `prateleira`. Vantagem: distingue. Desvantagem: migração do `check`, `OrigemPreco` atualizado e instalado **antes** do primeiro registo, cópia JSON (`seed_modelo.dart:323`) e mais um bloco.
- **Recomendação: A.** Nada na app precisa hoje de os distinguir.

**Q2 · Como achar o artigo**
- Opção A — Só pelo nome (`DialogoLigar`). Vantagem: sem pacote, igual na web. Desvantagem: mais lento na loja; os EAN continuam vazios.
- Opção B — Nome **e** "Ler código de barras" por fotografia (câmara do sistema pelo `image_picker` + `google_mlkit_barcode_scanning` 0.16.1, só Android). Vantagem: rápido; o EAN fica no artigo e da vez seguinte o artigo aparece logo; sem permissão nova; versão compatível confirmada. Desvantagem: um pacote nativo novo (APK maior; quanto, não confirmei) e fica preso à linha 0.x do ML Kit até se subirem os dois juntos.
- Opção C — Leitor em direto (pacote de câmara e permissão `CAMERA`). Vantagem: sem tirar fotografia. Desvantagem: permissão nova, mais código nativo e mais risco.
- **Recomendação: B.** As fotos mostram EAN na embalagem nas 5 lojas. **Escolhida: B** (ver a nota acima).

**Q3 · Mesmo preço que o atual**
- Opção A — Grava, salvo se já houver o mesmo preço nessa loja **no mesmo dia**. Vantagem: renova a data, e o preço deixa de ficar "antigo" no Comparar. Desvantagem: mais registos iguais em dias diferentes (o gráfico do Ver artigo mostra mais pontos).
- Opção B — A regra do editar artigo: não grava se for igual ao preço atual. Vantagem: menos registos. Desvantagem: confirmar o preço na loja não fica registado; depois de 183 dias o preço sai do Comparar.
- **Recomendação: A.**

**Q4 · Tamanho da embalagem**
- Opção A — Copiar o `texto` do último registo desse artigo nessa loja, à vista e com opção de desligar. Vantagem: fica na mesma escala dos talões (€/L, €/kg) e conta no "Bom preço" e no Comparar. Desvantagem: se a embalagem da prateleira for outra, é preciso desligar.
- Opção B — Sem `texto`. Vantagem: nunca assume nada. Desvantagem: muitos preços ficam na escala "unidade" e não se comparam com os talões.
- **Recomendação: A.**

**Q5 · Loja quando a folha abre**
- Opção A — A última escolhida nesta folha nas últimas 2 horas; senão, nenhuma (tem de se escolher). Vantagem: na loja, escolhe-se uma vez; nunca grava na loja errada por omissão. Desvantagem: um toque a mais na primeira vez.
- Opção B — A loja escolhida na Lista. Vantagem: às vezes já é a certa. Desvantagem: a Lista pode estar noutra loja e o preço ia para a loja errada sem se notar.
- **Recomendação: A.**

## 3. Blocos

### A · `registarPreco` no repositório [x]
**Modelo:** GLM 5.3 — persistência e interface partilhada do repositório.

**Impacto:** `ArtigosRepository` é implementado só por `LocalArtigosRepository` em `lib/`; os 3 falsos dos testes usam `noSuchMethod` (não partem). O `guardar` não muda.

**Ficheiros:**
- `lib/data/repositorios.dart` (`ArtigosRepository`: método novo);
- `lib/data/local/repositorios_locais.dart` (`LocalArtigosRepository.registarPreco`);
- `test/sync/sincronizacao_test.dart` (grupo novo "preço visto na loja");
- `docs/planning/fase-28.md` (marcar o bloco).

**Tarefas:**
1. Em `ArtigosRepository`, depois de `guardar`:
   ```dart
   /// Regista um preço visto na loja, com a data de hoje e origem 'manual'
   /// (Fase 28). Não grava se já houver um registo ativo igual (artigo, loja,
   /// dia e preço). Devolve se gravou.
   Future<bool> registarPreco({
     required String artigoId,
     required String lojaId,
     required int precoCent,
     String? texto,
   });
   ```
2. Em `LocalArtigosRepository`: ler `_base.lerTabela('registos_preco')` (já sem os apagados); se houver um com o mesmo `artigo_id`, `loja_id`, `data == dataIso(DateTime.now())` e `preco_cent`, devolver `false`; senão `_escrita.inserir('registos_preco', {...})` com as mesmas chaves do `guardar` (`id`, `artigo_id`, `loja_id`, `data`, `preco_cent`, `origem: 'manual'`, `criado_em`) mais `'texto': texto`, e devolver `true`. Reutilizar `_novoId`, `_agora` e `dataIso` como o `guardar`.
3. Testes (com o `Dispositivo` e o servidor falso de `test/sync/`):
   - grava origem `manual`, data de hoje e o `texto`, e chega ao servidor depois de `sincronizar()`;
   - o mesmo preço num registo de **outro dia** → grava;
   - mesmo artigo, loja, dia e preço → não grava e devolve `false` (só 1 registo);
   - um registo igual mas **apagado** não conta → grava;
   - preço diferente no mesmo dia → grava, e o preço atual (`observarPrecosAtuais` ou `precosAtuaisDe`) passa a ser o novo.

**Critérios de aceitação:** os 5 testes passam; os testes que já existem passam sem mudanças; só os ficheiros da lista mudaram; os três comandos passam sem avisos.

### B · Pacote e leitor do código de barras [x]
**Modelo:** GLM 5.3 — pacote nativo novo e `pubspec.yaml`.

**Ficheiros:**
- `pubspec.yaml` (só a linha nova, ao pé do `google_mlkit_text_recognition`: `google_mlkit_barcode_scanning: 0.16.1`, versão fixa como o OCR) e `pubspec.lock` (pelo `flutter pub get`);
- novo `lib/features/artigos/ler_codigo.dart`;
- `android/app/proguard-rules.pro` **só** se o build de release falhar por causa do pacote (justificar no relatório);
- `docs/planning/fase-28.md` (marcar o bloco).

**Tarefas:**
1. Antes de mudar o `pubspec.yaml`: `flutter build apk --release --dart-define-from-file=env/local.json` e anotar o tamanho de `build/app/outputs/flutter-apk/app-release.apk` (base).
2. Juntar a linha ao `pubspec.yaml` e correr `flutter pub get`. Confirmar no `pubspec.lock` que `google_mlkit_commons` **continua em 0.13.0** e que `google_mlkit_text_recognition` continua em 0.17.1; se não, PARAR.
3. Abrir a API real do pacote na cache do pub (`read_package_uris` ou `%LOCALAPPDATA%\Pub\Cache\hosted\pub.dev\google_mlkit_barcode_scanning-0.16.1\lib\`) e confirmar `BarcodeScanner({List<BarcodeFormat> formats})`, `processImage(InputImage)`, `Barcode.rawValue`, `BarcodeFormat.ean13/ean8/upca` e `close()`. Anotar no relatório a dependência nativa Android do `android/build.gradle` do pacote. Se a API for outra, PARAR.
4. `ler_codigo.dart` (nada mais o importa neste bloco):
   ```dart
   /// Códigos lidos de uma fotografia, ou null se a câmara fechou sem
   /// fotografia. Só Android (fotosNoAparelho). Substituído nos testes.
   typedef LeitorCodigo = Future<List<String>?> Function();

   final leitorCodigoProvider = Provider<LeitorCodigo>((_) => () async { ... });
   ```
   Por omissão: `ImagePicker().pickImage(source: ImageSource.camera)`; null → null; senão `BarcodeScanner(formats: [ean13, ean8, upca])`, `processImage(InputImage.fromFilePath(foto.path))`, devolver os `rawValue` não nulos, e `close()` num `finally`. Sem `normalizarEan` aqui (isso é do bloco C).
5. Depois: o mesmo build de release; anotar o tamanho e a diferença. Correr também `MSYS_NO_PATHCONV=1 flutter build web --release --base-href /cabaz-mensal/ --dart-define-from-file=env/local.json` (o pacote não tem web: a web tem de continuar a compilar).

**Critérios de aceitação:** `google_mlkit_commons` 0.13.0 e o OCR inalterados no lock; API confirmada com o caminho do ficheiro no relatório; os builds APK e web passam; tamanhos antes e depois no relatório; os três comandos passam sem avisos.

### C · Lógica pura [x]
**Modelo:** DeepSeek V4.1 Flash — 1 ficheiro de lógica pura e o seu teste; sem peças partilhadas.

**Ficheiros:**
- novo `lib/features/artigos/preco_visto_logica.dart` (sem Flutter);
- novo `test/preco_visto_logica_test.dart`;
- `docs/planning/fase-28.md` (marcar o bloco).

**Tarefas:**
1. Em `preco_visto_logica.dart`:
   - resultado do código (D4):
     ```dart
     sealed class ResultadoCodigo {}
     final class SemCodigo extends ResultadoCodigo {}
     final class ArtigoAchado extends ResultadoCodigo { ArtigoAchado(this.artigo); final Artigo artigo; }
     final class ArtigoDesativado extends ResultadoCodigo { ArtigoDesativado(this.artigo); final Artigo artigo; }
     final class CodigoNovo extends ResultadoCodigo { CodigoNovo(this.ean); final String ean; }
     ResultadoCodigo artigoPeloCodigo(List<String> lidos, List<Artigo> artigos);
     ```
     O primeiro `lido` com `normalizarEan` não nulo; nenhum → `SemCodigo`. Com esse EAN: um artigo ativo com `ean` igual → `ArtigoAchado`; senão um desativado → `ArtigoDesativado`; senão `CodigoNovo`.
   - `RegistoPreco? ultimoNaLoja(List<RegistoPreco> registos, String lojaId)`: o último da lista dessa loja (a lista já vem por data e `criado_em`, do `observarRegistos`).
   - `String? textoDaEmbalagem(List<RegistoPreco> registos, String lojaId)`: o `texto` do último registo dessa loja com `texto` não vazio (D3).
   - `String valorLojaGuardada(String lojaId, DateTime agora)` e `String? lojaGuardada(String? valor, DateTime agora)`: D5 (formato `<lojaId>|<ISO UTC>`; devolve o id só se tiver passado menos de 2 h; valor estragado → null).
   - `int? precoDoCampo(String texto)`: `centDeTexto` e maior que 0, senão null (D6).
2. Testes (dados fictícios), pelo menos:
   - código: lista vazia → `SemCodigo`; "123" → `SemCodigo`; UPC-A de 12 dígitos acha o artigo com o EAN-13 com 0 à frente; o primeiro válido ganha; ativo ganha ao desativado com o mesmo EAN; só desativado → `ArtigoDesativado`; nenhum → `CodigoNovo` com o EAN normalizado;
   - `ultimoNaLoja` e `textoDaEmbalagem`: ignoram outras lojas; o último ganha; um registo mais recente sem `texto` não apaga o `texto` do anterior; sem registos → null;
   - loja guardada: 1 h 59 min → id; 2 h → null; valor sem `|` ou com data inválida → null; ida e volta com `valorLojaGuardada`;
   - preço: "1,29" → 129; "1.29" → 129; "0" → null; "" → null; "abc" → null.

**Critérios de aceitação:** todos os casos com teste; nenhum ficheiro fora da lista; os três comandos passam sem avisos.

### D · Folha "Preço visto na loja" e atalho [x] (2026-12-08)
**Revisão (2026-12-08):** aprovada com ressalvas. A pedido do utilizador, o revisor corrigiu a folha tapada pelo teclado (espaço `viewInsets`, como a folha da Fase 30, com um teste que falhava antes) e o texto da decisão 0027 (licença MIT, Q2 B, Q3 e Q5).

**Modelo:** GLM 5.3 — UI, estado só do aparelho, repositório e leitor nativo na mesma fase; toca no shell.

**Impacto:** `shell.dart` (`_abrirAtalhos`) serve o "+" da barra e o "Importar talão" do menu lateral; os testes do shell que contam os atalhos podem precisar do item novo (justificar). Não mexe em repositórios, providers, base local nem router.

**Ficheiros:**
- novo `lib/features/artigos/folha_preco_visto.dart`;
- `lib/features/shell/shell.dart` (`_abrirAtalhos`: item novo, D8);
- novo `test/folha_preco_visto_test.dart`;
- novo `docs/decisions/0027-preco-visto-na-loja.md` (D1 a D10 e as respostas Q1 a Q5);
- `docs/architecture/mapa.md` (os ficheiros novos de B, C e D);
- `docs/planning/fase-28.md` (marcar o bloco).

**Tarefas:**
1. No ficheiro da folha, um provider para a loja guardada, como o `dicasFotografiaProvider` da Fase 31:
   `final lojaPrecoVistoProvider = Provider<({Future<String?> Function() ler, Future<void> Function(String valor) gravar})>(...)`, que por omissão usa `ref.read(baseLocalProvider).lerEstado/gravarEstado('preco_visto_loja', …)`. Os testes substituem-no.
2. `Future<void> abrirFolhaPrecoVisto(BuildContext context)` com `showModalBottomSheet` como `abrirFolhaSugestao` (`isScrollControlled`, `showDragHandle`, `useSafeArea`, até 85 % da altura, conteúdo que rola), com:
   - título "Preço visto na loja";
   - `DropdownMenu` "Loja" (lojas não arquivadas; começa como na D5);
   - artigo: sem artigo, os botões "Ler código de barras" (só com `fotosNoAparelho`) e "Procurar pelo nome"; com artigo, "Artigo: <nome>" e "Trocar". As mensagens da D4 por baixo, com ícone e texto;
   - com loja e artigo: "Último preço nesta loja: …" ou "Ainda sem preço nesta loja." (D6, por `registosPrecoProvider(artigoId)` e `ultimoNaLoja`) e, se houver `textoDaEmbalagem`, a `CheckboxListTile` da D3;
   - campo "Preço" (D6), com `TextInputType.numberWithOptions(decimal: true)` e o erro "Valor inválido (ex.: 1,29)." só depois de escrever;
   - "Guardar preço" (`FilledButton`, desligado sem loja, artigo e preço válido) e "Fechar".
3. Guardar (D2, D4, D5, D7): se houver um EAN pendente e o artigo não tiver EAN, `guardar(Artigo(...mesmos campos..., ean: ean))` sem `precosCent`; depois `registarPreco(...)`; depois gravar a loja (`valorLojaGuardada`); mostrar a mensagem da D7 e limpar artigo, preço, EAN pendente e mensagem do código. Cada `await` seguido de `if (!context.mounted) return;` (ou `mounted`) antes de mexer no estado.
4. `shell.dart`: em `_abrirAtalhos`, o item da D8 no fim da lista. A folha dos atalhos devolve hoje um caminho (`String`); usar um valor próprio (por exemplo a constante `'preco-visto'`) e, se for esse, chamar `abrirFolhaPrecoVisto(context)` em vez de `context.go`.
5. Testes de widget (sem rede; substituir `lojasProvider`, `artigosProvider`, `registosPrecoProvider`, `artigosRepositoryProvider` com um falso que regista as chamadas, `leitorCodigoProvider` e `lojaPrecoVistoProvider`):
   - abrir pelo atalho "Preço visto na loja" do "+" mostra a folha;
   - "Guardar preço" desligado sem loja, sem artigo ou com preço "0";
   - loja guardada há 1 h começa escolhida; há 3 h começa vazia;
   - "Procurar pelo nome" → escolher → "1,29" → "Guardar preço" chama `registarPreco` com a loja, o artigo, 129 e o `texto` do último talão dessa loja; mostra "Guardado: …"; o artigo e o preço limpam-se e a loja fica;
   - desligar a caixa da embalagem → `texto` null;
   - `registarPreco` a devolver `false` → "Esse preço já estava guardado hoje.";
   - código de um artigo ativo → fica escolhido sem abrir o `DialogoLigar`;
   - código novo → mensagem, `DialogoLigar`, e ao guardar chama `guardar` com o EAN (artigo sem EAN); artigo que já tem outro EAN → não chama `guardar` e mostra a mensagem da D4;
   - nenhum código válido → a mensagem da D4; câmara fechada (`null`) → nada muda;
   - artigo `kg` mostra "€/kg";
   - com texto ×2 (`TextScaler.linear(2)`) e 360 × 640, sem overflow.
   Os testes correm na máquina, onde `fotosNoAparelho` é falso: para os casos do código de barras, a folha aceita um parâmetro só de teste (por exemplo `{bool? comCodigo}`) ou o revisor aceita outra forma equivalente, justificada no relatório. Não usar `debugDefaultTargetPlatformOverride` sem o repor.
6. Decisão 0027 e `mapa.md`.

**Critérios de aceitação:** os testes acima passam; os testes que já existem passam (os do shell só com o item novo, justificado); só os ficheiros da lista mudaram; os três comandos passam sem avisos.

### E · Revisão e portão [ ]
**Revisor e utilizador.**
1. Revisor: diff, os três comandos, builds da web e do APK release, `adb install -r` por cima (confirmar antes e depois que `pt.cabazmensal.app` está instalado).
2. Utilizador, no telemóvel e **numa loja** (ou com embalagens em casa): ler o código de 3 embalagens (uma de marca própria do Lidl, uma EAN-8 e uma de marca de fora), confirmar que o artigo aparece (da 2.ª vez, pelo EAN guardado), guardar o preço, ver o preço no Ver artigo e no Comparar; repetir o mesmo preço no mesmo dia ("já estava guardado"); fechar e abrir a folha e ver a loja escolhida. No Chrome: a folha sem o botão do código, só pelo nome. Confirmar o portão.
3. Revisor, depois do portão: SQL só de leitura com o número de registos `manual` de hoje e de artigos com EAN.

## 4. Restrições (para o executor)
- Ler `AGENTS.md`, este ficheiro (secções 0, 1 e o bloco atual) e `docs/ESTADO.md`; depois só os ficheiros e as linhas indicados. `graphify explain`/`query` antes de pesquisar.
- Fazer só o bloco atual e só nos ficheiros listados. Proibido alterar ficheiros fora da lista, salvo se for indispensável para os critérios de aceitação (justificar no relatório).
- Não mudar D1 a D10 nem as respostas Q1 a Q5.
- Proibido: pacotes além do `google_mlkit_barcode_scanning` 0.16.1 no bloco B; mudar outras linhas do `pubspec.yaml`; subir outros pacotes; migrações; `git commit`/`push`/`reset`; mudar de branch; qualquer comando com `-d <telemóvel>`, `flutter run`, `flutter install` ou `adb`; ids ou valores reais do utilizador no repositório.
- Não inventar APIs. Se um símbolo, campo ou linha não estiver como este plano diz, PARAR e registar.

## 5. Verificação (em cada bloco)
```
dart format --set-exit-if-changed lib test
flutter analyze
flutter test --reporter compact
graphify update .
```
No bloco B, também os dois builds da tarefa 5 (e o da tarefa 1).

## 6. Relatório obrigatório
Escrever `docs/planning/fase-28-<bloco>-report.md` com:
0. commit base (`git rev-parse HEAD` e `git status --porcelain` antes de começar);
1. ficheiros alterados (e porquê, se fora da lista);
2. comandos executados com a saída real colada (não resumir "passou");
3. critérios de aceitação: cumprido / não cumprido, um a um;
4. limitações, dúvidas e desvios ao plano;
5. bugs encontrados fora do âmbito (não corrigir, só registar).
