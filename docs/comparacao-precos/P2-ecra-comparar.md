# Comparação de preços · P2 · Ecrã Comparar

**Estado:** plano aprovado a 2026-11-29 (respostas do utilizador: A em Q1 a Q5). Blocos pela ordem 0 → A → B → C → D, um por conversa. Só o A tem migração, que o utilizador aplica no SQL Editor (decisão 0002). Depois de aprovado, os blocos avançam sem pedir aprovação (decisão 0005), mas cada um só começa depois de o revisor aprovar o anterior.

**Executor:** DeepSeek no Kilo Code (não faz commit nem push). **Revisor:** Claude Code (Opus), que revê, faz o commit e trata do portão. Papéis e segurança em `AGENTS.md`.

**Objetivo:** um ecrã "Comparar preços" onde se escreve o nome de um produto (por exemplo "atum") e se vêem todos os preços que batem com a pesquisa, dos meus artigos em cada loja e dos produtos online do Pingo Doce, postos na mesma escala (€/kg, €/L ou por unidade) e ordenados do mais barato para o mais caro.

## 0. O que existe (confirmado a 2026-11-29, main `ac08135`, Supabase `sspirpebdphhungawdlt`)

### Roteiro e o que ficou para o P2
- `P0-modelo-dados.md`: P2 = "ecrã Comparar com pesquisa por nome"; P3 = scan do código de barras; P4 = descontos; P5 = ligação à lista de compras e alerta de 10 %.
- O P0 previa que `precos_atuais` juntasse os preços online, mas isso precisa de ligar cada produto online a um artigo, e o P1 adiou essa ligação para o P2 (decisão 0015). Ver Q1.
- `PrecoAtual` já tem `fonte` (`FontePreco.registado`/`online`) e `desatualizado`. Hoje são sempre `registado` e `false`, e nenhum ecrã os usa.

### Dados reais
- `produtos_online`: 12 produtos do Pingo Doce, todos com preço, atualizados todos os dias às 04:30 UTC (`cron` com `succeeded` a 27, 28 e 29/11). É uma tabela global, só de leitura para `authenticated`.
  - Colunas: `cadeia` (`'pingo-doce'`), `codigo`, `url`, `nome`, `marca`, `preco_cent`, `por_kg`, `preco_antes_cent`, `medida`, `promocao`, `obtido_em`, `valido_ate` e `erro`.
  - Exemplos de `medida`: "0.085 Kg | 11,65 €/Kg", "0.2 L | 4,45 €/L", "12 Un | 0,27 €/Un" e "0.2 Kg" (banana, `por_kg = true`, com o preço já por kg). Uma promoção: pão Bimbo a 1,99 €, antes 2,49 €, "Promoção até 30/11".
- `produtos_online_seguidos`: 12, preenchida à mão por SQL. O limite da função é de 20 páginas por execução (decisão 0015).
- `lojas.slug` = `pingo-doce`, igual a `produtos_online.cadeia`: a ligação loja ↔ cadeia faz-se pelo slug.
- **Os artigos são quase sempre de uma só loja:**

  | | N.º |
  |---|---|
  | Artigos ativos | 793 |
  | Artigos com preço atual | 791 |
  | Com preço em ≥ 2 lojas | 44 |
  | Com preço em ≥ 2 lojas nos últimos 6 meses | 15 |
  | Preços atuais com mais de 6 meses | 467 de 839 |

  Os nomes trazem a marca ou a loja ("Atum em óleo Pingo Doce 85 g"). Comparar "o mesmo artigo em várias lojas" daria muito pouco. Comparar tudo o que bate com uma pesquisa aproveita os dados todos (Q1).
- Exemplo "atum":

  | Oferta | Loja | Preço | Data | Medida |
  |---|---|---|---|---|
  | Atum em azeite (pack 4) | Lidl | 3,79 € | 22/09/2024 | sem tamanho |
  | Atum em óleo Pingo Doce 85 g | Pingo Doce | 0,93 € | 08/06/2025 | 85 g (do nome) |
  | Filetes de atum ao natural Pingo Doce 85 g | Pingo Doce | 1,79 € | 26/12/2025 | 85 g ("FIL ATUM NAT PD85G") |
  | Atum Posta em Óleo (online) | Pingo Doce | 0,99 € | hoje | 85 g ("0.085 Kg") |

- **Bug encontrado:** o talão do Pingo Doce de 22/11/2026 tem a linha "BECHAMEL PD 200ML 3 X 0,89", gravada como 1 unidade a 2,67 € em vez de 3 a 0,89 €. É a única linha assim em todas as compras, e o preço atual do "Molho bechamel" no Pingo Doce ficou 2,67 € (13,35 €/L, contra 4,45 €/L online). Ver Q5.

### Código
- **Medidas** (`lib/domain/medida.dart`, Fase 18):
  - `medidaDeTexto(texto)` lê "0.085 Kg" → 85 g e "0.2 L" → 200 ml; "12 Un" → null;
  - `medidaDoRegisto(registo, embalagens, nome)` tenta, por esta ordem: o tamanho definido à mão, o texto do talão e o nome do artigo;
  - `precoPorMilCent(precoCent, medida)` dá o preço por kg ou por litro em cêntimos;
  - `formatarPorMedida(cent, tipo)` está em `lib/core/formatos.dart:38`.
- **Ver artigo:** `DialogoVerArtigo(artigo:)` (`lib/features/artigos/ver_artigo.dart`) já mostra o preço atual em cada loja e o "≈ €/kg". A regra "nunca misturar escalas" (Fase 18, Q8) está lá: é a mesma que este plano segue.
- **Registos de preço** (`RegistoPreco`):
  - campos: `id`, `artigoId`, `lojaId`, `data`, `precoCent`, `origem` e `texto`;
  - nos artigos 'kg', o `precoCent` é por kg;
  - `ArtigosRepository.observarRegistos(artigoId)` (`lib/data/local/repositorios_locais.dart:244`) ordena por `data` e depois por `criado_em`, e o último de cada loja é o preço atual.
- **Repositórios:**
  - `ArtigosRepository` (`lib/data/repositorios.dart`, cerca da linha 73): as 3 implementações falsas nos testes usam `noSuchMethod`, por isso um método novo não obriga a mexer nelas.
  - `EstatisticasRepository`: chamadas ao servidor com `_rpc` e `_comRede`, com limite de 10 s e `ErroDados`. Tem 5 implementações falsas com `implements` que precisam do método novo: `detalhe_compra_test.dart`, `historico_page_test.dart`, `painel_orcamento_test.dart`, `painel_page_test.dart` e `rede_voltou_test.dart`.
- **UI:**
  - a `Pagina` aceita `pesquisa:`, e `CampoPesquisa(dica:, aoEscrever:)` (`lib/features/shell/filtro_pilula.dart:89`) é o que a página de Artigos usa;
  - `normalizar` (`lib/domain/texto.dart`) tira os acentos e põe em minúsculas;
  - os destinos estão em `destinos` (`lib/features/shell/shell.dart:31`, com `naBarraInferior`) e as rotas em `lib/core/router.dart` (`NoTransitionPage`).
- O `url_launcher` não está no projeto: não há forma de abrir a página do produto online (e um pacote novo não entra nesta fase).

## 1. Decisões (registar em `docs/decisions/0020-ecra-comparar.md` no bloco A)
| # | Decisão |
|---|---|
| D1 | Uma **oferta** é: o preço atual de um artigo numa loja (o último registo dessa loja), ou um produto online com preço. A pesquisa procura no nome do artigo e, nos produtos online, no nome e na marca. Bate quando todas as palavras da pesquisa (com `normalizar`) estão no nome. Começa a partir de 2 letras. |
| D2 | **Escala de cada oferta** (nunca se misturam escalas, como na Fase 18): <br>• artigo 'kg' → €/kg (o preço já é por kg); <br>• artigo 'un' com tamanho (`medidaDoRegisto`) → €/kg ou €/L; <br>• produto online com `por_kg` → €/kg; <br>• produto online com tamanho (`medidaDeTexto(medida)`) → €/kg ou €/L; <br>• o resto → "por unidade". <br>O resultado divide-se em secções "Por kg", "Por litro" e "Por unidade", por esta ordem, e só aparecem as que têm ofertas. |
| D3 | Em cada secção, a ordem é do mais barato para o mais caro, no preço da escala. A oferta "Mais barata" é a primeira que conta (Q3), e só se marca com ≥ 2 ofertas que contam na secção. As outras que contam mostram "+N %" em relação a ela (arredondado ao inteiro). Marcas sempre com texto ou ícone, nunca só com cor. |
| D4 | Preço online desatualizado (`valido_ate < now()`, calculado no servidor) mostra-se com "desatualizado" e não conta para a mais barata. Produtos com `erro` e sem preço não aparecem. |
| D5 | Os preços online leem-se por uma RPC só de leitura (`produtos_online_atuais`), só com rede e sem cache. Sem rede, o ecrã mostra só os meus preços (que estão na cache) e uma linha "Sem rede: sem os preços online.". |
| D6 | Os preços online **não** entram em `precos_atuais` nem na Lista nesta fase: isso precisa da ligação artigo ↔ produto online, que fica para o P5. Revê a nota do P0 (secção 3.2) que dizia que a vista juntaria as duas origens. |
| D7 | Tocar numa oferta minha abre o `DialogoVerArtigo` desse artigo, que já existe. Uma oferta online não abre nada (não há `url_launcher`). |
| D8 | Sem pacotes novos. Tabelas novas e alterações às existentes também não: só a RPC. |

## 2. Perguntas respondidas (2026-11-29)
**Escolhida a opção A em Q1 a Q5.** As opções ficam abaixo como registo; não se reabrem.

**Q1 · O que se compara**
- Opção A — **pesquisa por nome sobre todas as ofertas.** "atum" mostra todos os artigos com "atum" (cada um na sua loja) e os produtos online com "atum", na mesma escala e ordenados. Vantagem: usa os 791 artigos com preço, apesar de os nomes serem de uma loja; sem ligações para manter. Desvantagem: compara produtos parecidos, não exatamente o mesmo (marcas e qualidades diferentes ficam lado a lado).
- Opção B — **por artigo:** escolhe-se um artigo e vêem-se os preços dele em cada loja, com a ligação ao produto online guardada no artigo (`artigos.produtos_online`, como as `embalagens`). Vantagem: compara exatamente o mesmo artigo e prepara o P5. Desvantagem: só 44 artigos têm preço em 2 lojas (15 recentes), e o `DialogoVerArtigo` já mostra isto.
- Recomendação: **A**. A ligação ao artigo fica para o P5, onde a Lista precisa dela.

**Q2 · Seguir produtos online novos a partir da app**
- Opção A — **não nesta fase.** Ficam os 12 seguidos; para acrescentar (até 20), o revisor prepara o SQL e o utilizador corre-o no SQL Editor, como no P1. Vantagem: nada muda na Edge Function nem no risco aceite na decisão 0015. Desvantagem: a pesquisa online só cobre 12 produtos.
- Opção B — **catálogo do Pingo Doce lido do `sitemap`** (outra Edge Function, uma tabela com o código, o URL e o nome tirado do URL) e um botão "Seguir" no Comparar (uma RPC que acrescenta aos seguidos, com o limite de 20). Vantagem: pesquisar qualquer produto do Pingo Doce. Desvantagem: o `sitemap` tem ≈ 10 MB e arrisca os 2 s de CPU da função (não confirmei), e a decisão 0015 tem de ser revista. Melhor num P2b, depois de medir.
- Recomendação: **A**.

**Q3 · Preços antigos** (467 dos 839 preços atuais têm mais de 6 meses)
- Opção A — **aparecem, mas não contam.** Uma oferta com mais de 6 meses mostra a data e "antigo", com menos destaque. Fica depois das recentes e não conta para a mais barata nem para o "+N %". Vantagem: nada se esconde, e "mais barato" não se baseia num preço de 2024. Desvantagem: mais uma regra no ecrã.
- Opção B — escondidas, com um interruptor "Mostrar antigas". Vantagem: lista mais curta. Desvantagem: mais um controlo, e às vezes o único preço é antigo.
- Opção C — todas contam igual. Vantagem: o mais simples. Desvantagem: "mais barato" pode ser um preço de há 2 anos.
- Recomendação: **A**.

**Q4 · Onde fica o ecrã**
- Opção A — **destino novo "Comparar preços" no menu lateral (☰)**, entre "Artigos" e "Importar e exportar", fora da barra inferior. Vantagem: a barra inferior já tem 4 destinos e o "+" ao centro (Fase 12). Desvantagem: dois toques para lá chegar no telemóvel.
- Opção B — na barra inferior, no lugar de "Histórico". Vantagem: um toque. Desvantagem: o Histórico passa para o menu, e é mais usado.
- Recomendação: **A**.

**Q5 · O bug do talão "3 X 0,89"**
- Opção A — **bloco 0 deste plano:**
  1. descobrir que leitor leu a linha (PDF ou fotografia do Pingo Doce);
  2. escrever o teste que falha com essa linha;
  3. corrigir o leitor;
  4. dar um SQL ao utilizador para corrigir a linha de 22/11 e o registo de preço (quantidade 3, 0,89 €).

  Vantagem: o Comparar mostra o béchamel a 4,45 €/L, não a 13,35 €/L. Desvantagem: mais um bloco, num leitor que não é desta fase.
- Opção B — fica em `notas.md`, e o utilizador corrige só o registo por SQL. Vantagem: o P2 fica mais curto. Desvantagem: o próximo talão com "N X preço" na mesma linha volta a gravar o preço errado.
- Recomendação: **A**.

## 3. Blocos

*Escritos com as opções escolhidas (A em Q1 a Q5).*

**Comum a todos, no fim:**
- `dart format --set-exit-if-changed lib test`, `flutter analyze` e `flutter test --reporter compact`, com a saída real (as últimas linhas);
- marcar o bloco neste ficheiro e atualizar `docs/ESTADO.md` e `docs/architecture/mapa.md`;
- `graphify update .` (mostrar que correu);
- parar e entregar o relatório da secção 5.

O executor não faz commit nem push (o revisor faz o commit depois de aprovar). Nunca `flutter test` no telemóvel nem SQL no Supabase.

### 0 · Leitura de "N X preço" na mesma linha [x] (Q5 A)
**Ficheiros:**
- `lib/import/taloes/pingo_doce.dart` (o leitor);
- `test/taloes/pingo_doce_test.dart` (o teste);
- novo `supabase/verificacao/p2_bechamel.sql` (a correção dos dados, para o utilizador correr).

Passos:
- T1. **Causa (confirmada pelo revisor a 2026-11-29):**
  - `lib/import/taloes/pingo_doce.dart:10` (`_comX`) só aceita a quantidade com 3 casas decimais ("3,000 X 0,89 2,67");
  - com "3 X 0,89 2,67", a linha cai no `_simples` (1 unidade a 2,67 €);
  - o leitor é o mesmo para o PDF e para a fotografia;
  - o talão de 22/11 foi importado 2 vezes (uma das compras está eliminada), por isso há 2 linhas e 2 registos de preço com 2,67 €;
  - na correção, a regra do peso (`!q.endsWith(",000")`) tem de continuar a dar "unidades" a uma quantidade sem vírgula.
- T2. Primeiro o teste, com um talão fictício mínimo (como os outros testes do leitor), em que a linha "BECHAMEL PD 200ML 3 X 0,89" tem o total 2,67. Esperado: quantidade 3 e preço unitário 89. Tem de falhar antes da correção.
- T3. Corrigir o leitor. Os testes dos talões reais (`test/taloes/*reais*`, se houver `dados-privados/`) continuam a bater.
- T4. Escrever em `supabase/verificacao/p2_bechamel.sql` o SQL de correção, para o utilizador correr: um `select` antes, o `update` de `linhas_compra` (quantidade 3, `preco_unit_cent` 89) e de `registos_preco` (`preco_cent` 89) dessa compra e linha, e um `select` depois. Identificar pela data, pela loja e pelo `texto_original`; nunca por ids reais no ficheiro.

**Estado:** concluído a 2026-11-30. Código revisto (`_comX` aceita quantidade inteira; 5 testes novos). O utilizador correu `p2_bechamel.sql`, e o revisor confirmou no Supabase: as 2 linhas de 22/11/2026 (uma de compra eliminada) com quantidade 3, `preco_unit_cent` 89, `bruto_cent`/`pago_cent` 267 e `peso_g` null; os 2 registos de preço a 89 (o `atualizado_em` mudou pelo trigger, por isso a cache recebe-os na sincronização). Não há mais nenhuma linha nem registo com "N X preço" no texto.

### A · RPC `produtos_online_atuais` [x]
**Ficheiros:**
- novo `supabase/migrations/20261202000000_p2_produtos_online_atuais.sql`;
- novo `docs/decisions/0020-ecra-comparar.md` (D1 a D8 e as respostas às perguntas);
- `docs/architecture/sincronizacao.md` (uma linha: RPC só de leitura, só com rede, sem cache).

**Impacto:** função nova; não altera tabelas, políticas nem as outras funções.

- T1. A migração, com este SQL:
  ```sql
  -- P2 · Preços online para o ecrã Comparar (decisão 0020). Só leitura.
  create or replace function public.produtos_online_atuais()
  returns table (
    cadeia text, codigo text, nome text, marca text, preco_cent integer,
    por_kg boolean, preco_antes_cent integer, medida text, promocao text,
    obtido_em timestamptz, desatualizado boolean
  )
  language sql
  stable
  security invoker
  set search_path = ''
  as $$
    select p.cadeia, p.codigo, coalesce(p.nome, p.codigo), p.marca, p.preco_cent,
           coalesce(p.por_kg, false), p.preco_antes_cent, p.medida, p.promocao,
           p.obtido_em, coalesce(p.valido_ate < now(), true)
    from public.produtos_online p
    where p.preco_cent is not null and p.obtido_em is not null
    order by p.cadeia, p.nome;
  $$;

  revoke execute on function public.produtos_online_atuais() from public, anon;
  grant execute on function public.produtos_online_atuais() to authenticated;
  ```
  Antes de escrever, confirmar os tipos das colunas na migração `20261127000000_p1_produtos_online.sql`. Se um tipo for diferente (por exemplo `codigo` não ser `text`), ajustar o `returns table` e dizer no relatório.
- **Paragem do bloco A:** o utilizador aplica a migração no SQL Editor. O revisor confirma no Supabase:
  - `security invoker`, `search_path` vazio e os grants;
  - chamada como `authenticated`: 12 linhas, as mesmas de `produtos_online` com preço;
  - os advisors.

  Escreve os valores aqui.

**Estado:** concluído a 2026-11-30. Migração aplicada pelo utilizador e verificada pelo revisor no Supabase:
- `prosecdef = false` (`security invoker`), `stable`, `search_path=""`, `execute` só para `authenticated` (e `postgres`/`service_role`); `anon` sem acesso;
- como `authenticated`: 12 linhas, 0 desatualizadas, as mesmas 12 de `produtos_online` com preço (0 diferentes); o béchamel a 0,89 € ("0.2 L | 4,45 €/L") e o pão Bimbo a 1,99 € (antes 2,49 €, "Promoção até 30/11");
- advisors: nada desta função; só os avisos que já existiam (proteção de palavras-passe vazadas no Auth, índice `lojas_user_id_atualizado_em_idx` por usar).

### B · Dados e lógica (Dart, sem UI) [x]
*Dividido pelo revisor a 2026-11-30, sem mudar o conteúdo: **B1** = T1 a T4 e os testes do repositório (GLM 5.3; `P2-prompt-bloco-B1.md`); **B2** = T5 e `comparar_logica_test.dart` (prompt depois de aprovar o B1). Artigos inativos e lojas arquivadas ficam de fora das ofertas, como no `DialogoVerArtigo` (a 2026-11-30 não há nenhum com preço).*

**Ficheiros:**
- novo `lib/domain/produto_online.dart`;
- `lib/data/repositorios.dart`;
- `lib/data/local/repositorios_locais.dart`;
- `lib/data/supabase/supabase_estatisticas.dart`;
- `lib/data/providers.dart`;
- novo `lib/features/comparar/comparar_logica.dart`;
- testes: novo `test/comparar_logica_test.dart`, `test/estatisticas_repositorio_test.dart`, um teste do repositório local (ver onde estão os testes de `observarRegistos`) e as 5 implementações falsas da secção 0.

**Impacto (dizer antes de editar):** só acrescenta. `EstatisticasRepository` tem 1 implementação real e 5 falsas com `implements`; `ArtigosRepository` tem 1 real e 3 falsas com `noSuchMethod`.

**Estado:** B1 (T1 a T4) [x] e B2 (T5) [x] (2026-11-30); bloco B concluído.

- T1. `lib/domain/produto_online.dart`: a classe `ProdutoOnline` com `cadeia`, `codigo`, `nome`, `marca?`, `precoCent`, `porKg`, `precoAntesCent?`, `medida?` (o texto), `promocao?`, `obtidoEm` e `desatualizado`, mais um `fromMap` com os nomes da RPC.
- T2. `EstatisticasRepository.produtosOnline()`: devolve `Future<List<ProdutoOnline>>` e é só com rede. Usa `_comRede(() => _rpc('produtos_online_atuais', {}), semRede: 'Sem rede: sem os preços online.')`. Nas 5 implementações falsas: `=> throw UnimplementedError();`.
- T3. `ArtigosRepository.observarUltimosRegistos()`: devolve `Stream<List<RegistoPreco>>` com o último registo de cada (artigo, loja), pela mesma ordem do `observarRegistos` (data e depois `criado_em`). Na implementação local, a mesma leitura da tabela `registos_preco`, guardando o último por chave.
- T4. Em `providers.dart`:
  - `produtosOnlineProvider`: `FutureProvider.autoDispose<List<ProdutoOnline>>`, com `refazerQuandoVoltarARede`;
  - `ultimosRegistosProvider`: `StreamProvider<List<RegistoPreco>>`.
- T5. `lib/features/comparar/comparar_logica.dart` (puro, sem Flutter):
  ```dart
  enum Escala { kg, litro, unidade }
  class Oferta {
    final String nome;          // artigo, ou "nome · marca" do online
    final String lojaNome;      // loja do artigo, ou a loja com slug == cadeia (senão a cadeia)
    final Artigo? artigo;       // null nas online
    final int precoCent;        // como foi pago/anunciado (por kg nos artigos 'kg' e online por_kg)
    final Escala escala;
    final int precoEscalaCent;  // €/kg, €/L ou por unidade (D2)
    final DateTime data;        // data do registo, ou obtidoEm
    final bool online;
    final bool antigo;          // registo com mais de 183 dias (Q3 A)
    final bool desatualizado;   // online fora da validade (D4)
    final String? promocao;
    final int? precoAntesCent;
    bool get conta => !antigo && !desatualizado;
  }
  class SecaoComparacao {
    final Escala escala;
    final List<Oferta> ofertas;  // as que contam por preço, depois as outras por preço
    Oferta? get maisBarata;      // a primeira que conta, se houver ≥ 2 que contam
    int? percentagemAcima(Oferta o); // ((o − barata) / barata × 100).round(), só nas que contam
  }
  List<SecaoComparacao> compararOfertas({
    required String pesquisa,
    required List<Artigo> artigos,
    required List<Loja> lojas,
    required List<RegistoPreco> ultimos,
    required List<ProdutoOnline> online,
    required DateTime hoje,
  });
  ```
  - A pesquisa e a escala seguem D1 e D2. Usar `medidaDoRegisto`, `medidaDeTexto`, `precoPorMilCent` e `normalizar`; não escrever outro leitor.
  - Com menos de 2 letras devolve `[]`.
  - As secções vêm pela ordem kg, litro, unidade, e as vazias não aparecem.
  - Confirmar no código os nomes dos campos de `Artigo`, `Loja` e `RegistoPreco` antes de escrever.
- Testes:
  - `comparar_logica_test.dart`:
    - a pesquisa: todas as palavras, sem acentos, maiúsculas e minúsculas, menos de 2 letras → `[]`;
    - as escalas: artigo 'kg'; 'un' com tamanho no texto, no nome e definido à mão; online `por_kg`; online "0.2 L | …"; online "12 Un" → unidade;
    - nunca se misturam escalas;
    - a ordem; a mais barata só com ≥ 2 que contam; o "+N %";
    - antigo (183 e 184 dias) e desatualizado: no fim e não contam;
    - o online sem loja com aquele slug usa o nome da cadeia;
    - o exemplo "atum" da secção 0 (as 4 ofertas, com os valores por kg).
  - Repositório: `produtosOnline` chama `produtos_online_atuais` e lê as linhas; sem resposta → `ErroDados('Sem rede: sem os preços online.')`. `observarUltimosRegistos` com 2 registos da mesma loja (fica o mais recente; mesma data → fica o de `criado_em` maior) e 2 lojas.

### C · Ecrã Comparar [x] (2026-11-30)
**Ficheiros:**
- novo `lib/features/comparar/comparar_page.dart`;
- `lib/features/shell/shell.dart` (destino) e `lib/core/router.dart` (rota);
- teste novo `test/comparar_page_test.dart`, e os testes do menu e da shell, se contarem destinos (atualizar o número, nunca apagar).

**Impacto (dizer antes de editar):** o router e a shell são peças partilhadas. Só se acrescentam um destino e uma rota.

- T1. Destino `Destino(caminho: '/comparar', rotulo: 'Comparar preços', rotuloCurto: 'Comparar', icone: Icons.compare_arrows_outlined, iconeSelecionado: Icons.compare_arrows, naBarraInferior: false)`, entre `/artigos` e `/importar` (Q4 A). A rota fica no mesmo `ShellRoute`, com `NoTransitionPage(child: CompararPage())`.
- T2. `CompararPage`: `Pagina(titulo: 'Comparar preços', pesquisa: CampoPesquisa(dica: 'Pesquisar produto', aoEscrever: …), corpo: ConteudoCentrado(...))`. Lê `artigosProvider`, `lojasProvider`, `ultimosRegistosProvider` e `produtosOnlineProvider` e chama `compararOfertas`.
  - Estados:
    - sem pesquisa (ou menos de 2 letras): "Escreve o nome de um produto, por exemplo atum.";
    - sem resultados: "Nada encontrado para "<pesquisa>".";
    - online a carregar: os meus preços aparecem logo, e por cima uma linha "A procurar preços online…";
    - online com erro: os meus preços e a linha com a mensagem do `ErroDados` (D5).
  - Secções com o título "Por kg", "Por litro" ou "Por unidade" (`Semantics(header: true)`).
  - Cada oferta é uma linha:
    - título: o nome;
    - subtítulo: "Loja · em dd/mm/aaaa" (com `formatarData`), ou "Pingo Doce · online · hoje/em dd/mm", mais " · antigo", " · desatualizado" ou " · Promoção até 30/11" quando se aplica;
    - à direita: o preço da escala (`formatarPorMedida`, ou `formatarCent` + "/un") e, por baixo, o preço pago quando é diferente (por exemplo "0,99 € · 85 g");
    - a mais barata leva um ícone e o texto "Mais barata", e as outras que contam levam "+N %";
    - as antigas e as desatualizadas ficam com a cor `onSurfaceVariant`, com o texto a dizer porquê.
  - Tocar numa oferta minha → `showDialog(builder: (_) => DialogoVerArtigo(artigo: …))` (D7).
  - O texto nunca encolhe (decisão 0016) e as áreas de toque são ≥ 48 px.
- Testes de widget (com overrides como em `test/lista_test.dart:323-372`):
  - abrir pelo menu lateral;
  - sem pesquisa → a dica;
  - "atum" → as secções e a ordem, a "Mais barata" e o "+N %";
  - o antigo e o desatualizado com o texto certo;
  - erro online → os meus preços e a mensagem;
  - tocar numa oferta minha abre o Ver artigo;
  - 360×760 com letra ×2 sem transbordos;
  - tema escuro sem exceções.

**Estado:** concluído a 2026-11-30. O Pré-requisito 0 (bug do B2) corrigido: os dias de "antigo" contam-se com `DateTime.utc` de ambos os lados (o `inDays` perdia um dia na passagem para a hora de verão), com o teste a falhar antes e a passar depois. O destino, a rota, a página e os testes como no plano; as linhas das ofertas são um equivalente do `ListTile` (`InkWell` + `Row`) porque o trailing do `ListTile` está limitado a 56 px e transbordava com a letra a 200 %. Na revisão corrigiu-se o subtítulo, que mostrava " · null · +null %" em todas as linhas (`case final x` aceitava `null`; passou a `case final x?`), com o teste a falhar antes e a passar depois.

### D · Portão [x] (2026-12-01)
- Verificação completa, `flutter build web` e `flutter build apk --release` (comandos em `AGENTS.md`), e o APK instalado com `adb install -r` (pelo revisor).
- Visto pelo utilizador no telemóvel e na web, em claro e escuro, abaixo e acima de 800 px e com letra a 200 %:
  - "atum" (as 4 ofertas da secção 0, ordenadas por kg, com o online de hoje);
  - "béchamel" (depois do bloco 0, o Pingo Doce a 4,45 €/L, e o online também);
  - "pão de forma" (com a promoção);
  - uma pesquisa sem resultados;
  - sem rede (modo avião): os meus preços e a mensagem.
- `docs/` atualizado: `ESTADO.md`, este ficheiro, `P0-modelo-dados.md` (nota da D6), `mapa.md` e `sincronizacao.md`. Push só depois de o utilizador confirmar o portão.

**Estado:** portão confirmado pelo utilizador a 2026-12-01 (guião em [`P2-portao-D.md`](P2-portao-D.md)). Revisor: `dart format` sem alterações, `flutter analyze` sem problemas, 771 testes a passar (1 saltado); no Supabase, 12 produtos online com preço de hoje, 2 com promoção (pão de forma e brócolos, "Promoção até 07/12"), advisors só com a "Leaked Password Protection"; builds web e APK release feitos e APK instalado com `adb install -r` (`pt.cabazmensal.app` instalado antes e depois). P2 concluído.

## 4. Papéis
Regras completas em `AGENTS.md` (secções Papéis, Segurança e Regras do executor).
- **Executor:**
  - faz só o bloco do prompt;
  - se algo não estiver como a secção 0 diz, para e reporta;
  - não muda D1 a D8 nem as respostas às perguntas;
  - não faz commit, push, SQL no Supabase nem `flutter test` no telemóvel.
- **Revisor, depois de cada bloco:**
  - revê o `git diff` (só os ficheiros do bloco, sem código morto, estilo igual ao que existe);
  - volta a correr os três comandos;
  - no 0 e no A, faz as verificações no Supabase;
  - aprova e faz o commit, ou devolve uma lista de correções ao executor.

## 5. Relatório no fim de cada bloco
- Ficheiros alterados (caminhos).
- Migração ou SQL para o utilizador aplicar (se houver).
- Validações executadas, com o resultado real; validações não executadas e porquê.
- Desvios ao plano e porquê.
- Limitações e bugs encontrados. Os que bloqueiam o bloco seguinte entram nele como "Pré-requisito 0"; os outros ficam à parte, para decisão.
