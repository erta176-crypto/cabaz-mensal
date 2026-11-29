# Fase 19 · Sugerir a lista do mês pela média

**Estado:** concluída (portão confirmado pelo utilizador a 2026-11-29; publicada). Plano aprovado a 2026-11-29. Respostas do utilizador: Q1 A, Q2 A, Q3 A, **Q4 B** e Q5 A. A compra da Lista de 23/10 é repetida e o utilizador elimina-a no Histórico (pré-requisito do bloco A). Blocos pela ordem A → B → C → D, um por conversa. Só o A tem migração, que o utilizador aplica no SQL Editor (decisão 0002). Depois de aprovado, os blocos avançam sem pedir aprovação (decisão 0005), mas cada um só começa depois de o revisor aprovar o anterior.

**Executor:** DeepSeek V4.1 Flash. **Revisor:** Claude Opus. Os papéis estão na secção 4.

**Objetivo:** um botão na Lista do mês que calcula, para cada artigo, a quantidade média comprada entre os dias 20 e 27 dos últimos 4 meses, mostra a sugestão numa folha e, ao confirmar, junta os artigos escolhidos às listas das lojas com essa quantidade.

## 0. O que existe (confirmado a 2026-11-29, main `9ff1640`, Supabase `sspirpebdphhungawdlt`)

### Base de dados
- Não há tabela de listas. A lista é `public.itens_lista`, com uma linha por `(user_id, loja_id, artigo_id)` e as colunas `qtd` (numeric, deste mês), `qtd_padrao` (numeric, habitual), `incluido`, `comprado`, `ordem` e `apagado_em`.
- `compras`:
  - `data` é `date`; também tem `loja_id`, `origem` e `apagado_em`;
  - `espera_talao` é boolean, `false` por omissão. Veio da Fase 18 (decisão 0017): uma compra à espera não conta nos totais, e o talão importado substitui-a, marcando-lhe `apagado_em`.
- `linhas_compra`: `compra_id`, `artigo_id`, `quantidade` integer (nula nos artigos ao peso) e `peso_g` integer.
- `artigos`: `unidade` ('un' ou 'kg') e `apagado_em`. `lojas`: `arquivada` e `apagado_em`.
- Compras no servidor:

  | Origem | Estado | N.º |
  |---|---|---|
  | `importacao` | ativas | 162 |
  | `importacao` | eliminada | 1 |
  | `lista` | conta, de 23/10 (Lidl, 2 artigos, 3,38 €) | 1 |
  | `lista` | à espera do talão, já substituída (eliminada) | 1 |

  Nenhuma compra ativa está à espera do talão.
- As RPCs de leitura (`painel`, `historico_compras`, `artigos_do_painel`) seguem o mesmo padrão: `language sql`, `stable`, `security invoker`, `set search_path = ''`, `where c.user_id = auth.uid()`, `revoke … from public, anon` e `grant … to authenticated`. Exemplo com `returns table`: `historico_compras` em `supabase/migrations/20261129000000_fase18_espera_talao.sql` (linhas 140–176).
- A última migração é `20261130000000_fase18_embalagem.sql`. As verificações SQL de leitura estão em `supabase/verificacao/` (`fase18c.sql`, `fase18d.sql`).

### Dart
- `ListaRepository` (`lib/data/repositorios.dart:118`):
  - `incluir({lojaId, artigoId, qtd})` grava a linha completa: `qtd`, `incluido = true`, `comprado = false` e `apagado_em` limpo;
  - mantém `qtd_padrao` e `ordem` quando a linha já existe; numa linha nova, `qtd_padrao = qtd`;
  - `repor(anterior)` volta a pôr `incluido`, `comprado`, `qtd` e `qtd_padrao`;
  - `definirIncluido(item, incluido: false)` tira o artigo da lista, que fica como habitual da loja.
  - Tudo passa pela cache drift e pela fila, por isso funciona sem rede. Implementação: `LocalListaRepository` (`lib/data/local/repositorios_locais.dart:386`).
- `EstatisticasRepository` (`lib/data/repositorios.dart:307`) e `SupabaseEstatisticasRepository` (`lib/data/supabase/supabase_estatisticas.dart`):
  - `_comRede(f, semRede: …)` aplica o limite de 10 s e lança `ErroDados` com a mensagem;
  - testes em `test/estatisticas_repositorio_test.dart`, com o `_rpc` falso.
  - Implementações falsas da interface nos testes, todas com `implements`: `detalhe_compra_test.dart:69`, `painel_orcamento_test.dart:26`, `painel_page_test.dart:33` e `rede_voltou_test.dart:21`. A de `historico_page_test.dart:53` também precisa do método (o `noSuchMethod` desse ficheiro é de outra classe; corrigido no bloco B).
- Lista (`lib/features/lista/lista_page.dart`):
  - `Pagina(acoes: [...])` tem uma ação, o `PopupMenuButton` de partilhar (linha 206);
  - `_adicionar` abre uma `showModalBottomSheet` e mostra o resultado com `_mensagem`;
  - o "Anular" usa `SnackBarAction` com `repo.repor(anterior)` (linhas 55–66).
- Folha do detalhe do Painel (`lib/features/painel/folha_detalhe.dart`): `showModalBottomSheet` com `isScrollControlled`, `showDragHandle` e `FractionallySizedBox(heightFactor: 0.85)`. É o padrão a seguir.
- Reutilizar, sem duplicar:
  - `valorEstimadoCent(unidade, qtd, precoCent)` (`lib/domain/compra.dart:10`);
  - `kgParaG` (`lib/domain/dinheiro.dart:12`);
  - `formatarQtd` (`lib/features/lista/lista_logica.dart:168`);
  - `formatarCent` (`lib/core/formatos.dart:16`);
  - `DialogoQuantidade` e `lerQuantidade` (`lib/features/lista/dialogos_lista.dart`);
  - `dataIso` (já usado em `supabase_estatisticas.dart`);
  - `refazerQuandoVoltarARede` (`lib/data/providers.dart`, usado pelo `detalhePainelProvider`, linha 284).
- Providers: `lojasProvider`, `artigosProvider`, `itensListaProvider`, `precosAtuaisProvider` e `listaRepositoryProvider`.
- Corte telemóvel / ecrã largo: `larguraEcraLargo = 800` (`lib/features/shell/shell.dart:11`).

### Números reais calculados à mão (janela de 20 a 27, de agosto a novembro de 2026, sem compras eliminadas nem à espera)
- Com a compra de 23/10: 15 compras e 42 artigos sugeridos (≥ 2 meses), dos quais 15 com ≥ 3 meses e 4 com os 4 meses. Sem ela: 14 compras e 41 artigos (ver a nota abaixo da tabela). Não há lojas arquivadas nem eliminadas.

| Artigo | Unidade | Meses | Média | Sugestão (D5) |
|---|---|---|---|---|
| Leite meio-gordo 1 L | un | 3 | 4,5 | 5 |
| Pão de forma 14 cereais | un | 4 | 2,25 | 2 |
| Ananás em pedaços em sumo | un | 2 | 0,5 | 1 |
| Amendoins torrados sem sal | un | 2 | 0,75 | 1 |
| Banana | kg | 3 | 1,641 | 1,6 kg |

- **Diferença em relação ao pedido, já resolvida:** com a compra da Lista de 23/10 (Lidl, 1300 g de banana, 3,38 €), a Banana dava 1,966 kg e eram 42 artigos. O utilizador confirmou que essa compra repete o talão de 24/10 e elimina-a. **Sem ela: 41 artigos** (4 com os 4 meses) e Banana = 6564 g / 4 = 1,641 kg → 1,6 kg. Estes são os valores esperados.

## 1. Decisões (do pedido; registar em `docs/decisions/0019-sugestao-lista.md` no bloco A)
| # | Decisão |
|---|---|
| D1 | Janela: dias 20 a 27, inclusive. Parâmetros `p_dia_ini` e `p_dia_fim` (por omissão 20 e 27), para poder mudar sem migração. |
| D2 | Meses: os `p_meses` (4) mais recentes cuja janela já terminou. Se o dia de hoje for ≤ `p_dia_fim`, o mês atual não conta. Último mês = `date_trunc('month', (p_hoje - p_dia_fim)::timestamp)`. |
| D3 | Média = soma da quantidade do artigo na janela ÷ `p_meses` (um mês sem compra conta 0). 'un' → `quantidade`; 'kg' → `peso_g / 1000`. |
| D4 | Só são sugeridos os artigos comprados em pelo menos 2 dos 4 meses. |
| D5 | Arredondamento no Dart. 'un': ao inteiro mais próximo (0,5 sobe), mínimo 1. 'kg': em gramas inteiras, aos 100 g mais próximos (50 g sobe), mínimo 100 g. |
| D6 | Loja: a loja com mais compras distintas do artigo na janela; em caso de empate, a da compra mais recente. Lojas arquivadas ou eliminadas não entram nesta escolha (passa-se à seguinte). Sem nenhuma, o artigo não é sugerido. A média conta as compras de todas as lojas. |
| D7 | Artigos eliminados ficam de fora (`artigos.apagado_em`). |
| D8 | Aplicar mexe só nos artigos marcados: `ListaRepository.incluir(qtd: sugestão)`. Não há caminho de escrita novo nem tabela nova. Os artigos não sugeridos e o `qtd_padrao` dos artigos que já existiam ficam como estão. |
| D9 | Artigo já na lista da loja (`incluido`, ainda não comprado): a folha mostra a quantidade na lista. Se a sugestão for maior, a linha vem marcada com a sugestão. Se for igual ou menor, vem desmarcada com a quantidade atual (mantém-se a maior). Artigo já no carrinho (`incluido` e `comprado`): aparece **desmarcado**, com "no carrinho: Y" (Q4 B). Se o utilizador o marcar, o `incluir` põe `comprado = false` e o artigo sai do carrinho com a quantidade escolhida. |
| D10 | A RPC não devolve `ultima_compra`: o desempate (D6) faz-se no SQL e a data não aparece na folha. Fica fora por ser código sem uso. |
| D11 | O método fica em `EstatisticasRepository` (`sugestaoLista`), porque reutiliza `_rpc`, `_comRede` e o limite de tempo. Um repositório só para isto seria uma abstração de um só uso. Custo: um método a lançar `UnimplementedError` nas 4 implementações falsas com `implements`. |

## 2. Perguntas respondidas (2026-11-29)
**Respostas: Q1 A, Q2 A, Q3 A, Q4 B e Q5 A.** As opções ficam abaixo como registo; não se reabrem.

**Q1 · Que compras contam para a média**
- Opção A — as mesmas do Painel: sem as eliminadas e sem as que estão à espera do talão. A compra da Lista de 23/10 conta, e a Banana fica em 2,0 kg. Vantagem: uma regra só ("o que conta no total conta na sugestão"), coerente com a decisão 0017. Desvantagem: uma compra da Lista que repita um talão conta a dobrar. Nesse caso, elimina-se no Histórico.
- Opção B — só as compras importadas (`origem = 'importacao'`). Banana = 1,6 kg. Vantagem: só conta o que veio de talões. Desvantagem: as compras "Contar sem talão" (lojas sem talão) nunca contam.
- Recomendação: **A**. Se a compra de 23/10 repete o talão do Lidl de 24/10, elimina-a no Histórico. A Banana passa então a 1,6 kg, e o Painel de outubro também fica certo.

**Q2 · Onde fica o botão**
- Opção A — um ícone no cabeçalho da Lista, antes do de partilhar (`Icons.auto_awesome_outlined`, dica "Sugerir lista do mês"). Vantagem: um toque, à vista, e cabe a 360 px com letra a 200 %, porque os ícones não crescem e o título já parte por palavras (Fase 18, F2). Desvantagem: dois ícones no cabeçalho, e o significado do ícone só se vê pela dica.
- Opção B — o ícone de partilhar passa a "⋮", com "Partilhar texto", "Partilhar PDF" e "Sugerir lista do mês". Vantagem: um ícone só, com texto. Desvantagem: partilhar passa a precisar de um toque a mais e o menu muda de ícone.
- Recomendação: **A**.

**Q3 · Folha ou diálogo no ecrã largo**
- Opção A — sempre a folha inferior, como o detalhe do Painel (o Material 3 limita-lhe a largura a 640 px no ecrã largo). Vantagem: um só caminho de código, já usado na app. Desvantagem: no ecrã largo é uma folha, não um diálogo.
- Opção B — folha abaixo de 800 px e diálogo a partir de 800 px, como dizia o pedido. Vantagem: mais próprio do computador. Desvantagem: dois contentores e o dobro dos testes de disposição.
- Recomendação: **A** (é mais simples do que o pedido; por isso pergunto).

**Q4 · Artigo sugerido que já está no carrinho (`comprado = true`)**
- Opção A — fica fora da folha. Vantagem: o `incluir` põe `comprado = false`, e aplicar tiraria o artigo do carrinho. Desvantagem: não se vê que foi sugerido.
- Opção B — aparece desmarcado, com "no carrinho". Vantagem: tudo à vista. Desvantagem: uma linha que, marcada, faz uma coisa estranha.
- Recomendação: **A**.

**Q5 · "Anular" nos artigos que não estavam na lista dessa loja**
- Opção A — o `definirIncluido(incluido: false)` deixa-os como habituais da loja (aparecem desligados no Planear), como "Remover da lista". Vantagem: nenhuma mudança no `ListaRepository`. Desvantagem: depois de anular, ficam linhas novas no Planear.
- Opção B — um método novo `ListaRepository.apagar`, que marca `apagado_em`. Vantagem: anular deixa tudo como estava. Desvantagem: mexe na interface partilhada, na implementação, na sincronização e nas implementações falsas.
- Recomendação: **A**.

## 3. Blocos

*Escritos com as respostas da secção 2 (Q4 B já incluída nos blocos B e C).*

**Comum a todos, no fim:**
- `dart format --set-exit-if-changed lib test`, `flutter analyze` e `flutter test --reporter compact`, com a saída real (as últimas 40 linhas);
- marcar o bloco neste ficheiro e atualizar `docs/ESTADO.md` e `docs/architecture/mapa.md`;
- `graphify update .` (mostrar que correu);
- um commit em português, `Fase 19 bloco X: …`;
- parar e entregar o relatório da secção 5.

Nunca `flutter test` no telemóvel, nunca `apply_migration` e nunca `git push`.

### A · RPC `sugestao_lista` [x] (2026-11-29; migração aplicada pelo utilizador e verificada pelo revisor)
**Ficheiros:**
- novo `supabase/migrations/20261201000000_fase19_sugestao_lista.sql`;
- novo `supabase/verificacao/fase19.sql`;
- novo `docs/decisions/0019-sugestao-lista.md`;
- `docs/architecture/sincronizacao.md` (uma linha: a RPC é só de leitura e só com rede).

**Impacto (ficheiro partilhado `supabase/migrations/`):** função nova; não altera tabelas nem as RPCs existentes.

- **Pré-requisito 0 (o utilizador):** eliminar no Histórico a compra da Lista de 23/10/2026 (Lidl, 3,38 €), com "⋮ → Eliminar talão". O revisor confirma no servidor que tem `apagado_em` preenchido antes da paragem do bloco A.

- [x] T1. Migração com esta função. Usar este SQL como base; o executor só pode corrigir erros de sintaxe e tem de dizer porquê.
  ```sql
  -- Fase 19 · Sugestão da lista do mês pela média (decisão 0019).
  -- Só leitura; não altera tabelas nem outras funções.
  create or replace function public.sugestao_lista(
    p_hoje date,
    p_dia_ini integer default 20,
    p_dia_fim integer default 27,
    p_meses integer default 4
  )
  returns table (artigo_id uuid, loja_id uuid, meses_com_compra integer, media numeric)
  language sql
  stable
  security invoker
  set search_path = ''
  as $$
    with limites as (
      select
        (date_trunc('month', (p_hoje - p_dia_fim)::timestamp)
          - make_interval(months => p_meses - 1))::date as de,
        (date_trunc('month', (p_hoje - p_dia_fim)::timestamp)
          + interval '1 month' - interval '1 day')::date as ate
    ),
    janela as (
      select c.id, c.loja_id, c.data, date_trunc('month', c.data::timestamp)::date as mes
      from public.compras c, limites l
      where c.user_id = auth.uid()
        and c.apagado_em is null
        and c.espera_talao = false                 -- Q1 A
        and c.data between l.de and l.ate
        and extract(day from c.data) between p_dia_ini and p_dia_fim
    ),
    qtds as (
      select lc.artigo_id, j.mes, j.loja_id, j.id as compra_id, j.data,
             case when a.unidade = 'kg' then coalesce(lc.peso_g, 0) / 1000.0
                  else coalesce(lc.quantidade, 0)::numeric end as qtd
      from janela j
      join public.linhas_compra lc on lc.compra_id = j.id
      join public.artigos a on a.id = lc.artigo_id
      where a.apagado_em is null
    ),
    medias as (
      select q.artigo_id, count(distinct q.mes)::integer as meses, sum(q.qtd) / p_meses as media
      from qtds q
      group by q.artigo_id
      having count(distinct q.mes) >= 2
    ),
    lojas_por_artigo as (
      select q.artigo_id, q.loja_id,
             row_number() over (
               partition by q.artigo_id
               order by count(distinct q.compra_id) desc, max(q.data) desc
             ) as n
      from qtds q
      join public.lojas lo on lo.id = q.loja_id
      where lo.arquivada = false and lo.apagado_em is null
      group by q.artigo_id, q.loja_id
    )
    select m.artigo_id, l.loja_id, m.meses, m.media
    from medias m
    join lojas_por_artigo l on l.artigo_id = m.artigo_id and l.n = 1;
  $$;

  revoke execute on function public.sugestao_lista(date, integer, integer, integer) from public, anon;
  grant execute on function public.sugestao_lista(date, integer, integer, integer) to authenticated;
  ```
  Se Q1 = B: trocar a linha `espera_talao` por `and c.origem = 'importacao'`.
- [x] T2. `supabase/verificacao/fase19.sql`, só com leituras, que o utilizador corre no SQL Editor (lá não há `auth.uid()`, por isso a consulta repete a lógica com o `user_id` como literal a substituir, `'<USER_ID>'`; nunca o id real no repositório):
  1. a consulta manual, com os mesmos filtros e sem passar pela função, para Leite meio-gordo 1 L, Pão de forma 14 cereais, Banana e Ananás em pedaços em sumo;
  2. os limites da janela para `p_hoje` = 2026-11-27, 2026-11-28 e 2026-12-01. Esperado: de 2026-07-01 a 2026-10-31, de 2026-08-01 a 2026-11-30 e de 2026-08-01 a 2026-11-30.
- [x] T3. A decisão `0019-sugestao-lista.md`, com D1 a D11 e as respostas Q1 a Q5, no formato das outras decisões (Estado, Contexto, Decisão, Consequências).
- **Paragem do bloco A:** o executor entrega a migração. O utilizador aplica-a no SQL Editor. O revisor, com o MCP do Supabase:
  - confirma a função (`pg_proc`: `prosecdef = false` e `search_path=""`) e os grants;
  - compara o resultado da função, chamada como o utilizador (`set local role authenticated` e `request.jwt.claims` numa transação de leitura), com a consulta manual nos 4 artigos;
  - confirma os 41 artigos e a Banana em 1,641;
  - corre os advisors e escreve os valores aqui.
  - **Verificado (2026-11-29):**
    - função com `prosecdef = false`, `stable` e `search_path=""`; `authenticated` pode executar e `anon` não;
    - compra de 23/10 com `apagado_em`;
    - chamada como o utilizador, com `p_hoje` = 2026-11-29: 41 artigos, 4 com os 4 meses; Leite 4,5, Pão de forma 14 cereais 2,25, Banana 1,641 kg e Ananás 0,5 (3, 4, 3 e 2 meses; todos no Lidl), iguais à consulta manual;
    - com `p_hoje` = 2026-11-27 (janela de julho a outubro): 37 artigos;
    - outro utilizador: 0 linhas;
    - advisors: sem avisos novos (segurança: só a "Leaked Password Protection", que já existia; desempenho: só o índice `lojas_user_id_atualizado_em_idx` por usar, que é informativo e não vem desta migração).

### B · Lógica e repositório (Dart, sem UI) [x] (2026-11-29; revisto: format e analyze sem avisos, 723 testes verdes e 1 saltado, que já o estava)
**Ficheiros:**
- `lib/domain/estatisticas.dart` (classe nova);
- `lib/data/repositorios.dart` (método novo);
- `lib/data/supabase/supabase_estatisticas.dart`;
- `lib/data/providers.dart` (provider novo);
- novo `lib/features/lista/sugestao_logica.dart`;
- testes: novo `test/sugestao_logica_test.dart`, `test/estatisticas_repositorio_test.dart` e as 4 implementações falsas da secção 0.

**Impacto (dizer antes de editar, segundo o grafo):** `EstatisticasRepository` tem 1 implementação real e 5 falsas. `estatisticas.dart` e `providers.dart` são lidos pelo Painel, pelo Histórico e pela Lista. As mudanças só acrescentam; nada muda de assinatura.

- T1. `lib/domain/estatisticas.dart`:
  ```dart
  /// Média de compra de um artigo na janela da sugestão (RPC sugestao_lista).
  class MediaCompra {
    const MediaCompra({required this.artigoId, required this.lojaId,
      required this.meses, required this.media});
    final String artigoId;
    final String lojaId;
    /// Meses (de p_meses) em que o artigo foi comprado na janela.
    final int meses;
    /// Unidades ou quilos por mês, sem arredondar.
    final double media;
    factory MediaCompra.fromMap(Map<String, dynamic> m) => MediaCompra(
      artigoId: m['artigo_id'] as String,
      lojaId: m['loja_id'] as String,
      meses: (m['meses_com_compra'] as num).toInt(),
      media: (m['media'] as num).toDouble(),
    );
  }
  ```
  Se o PostgREST devolver `numeric` como texto, o teste do T2 apanha: aceitar `num` ou `String` (`double.parse`) e dizer qual veio.
- T2. `EstatisticasRepository.sugestaoLista({DateTime? hoje})` devolve `Future<List<MediaCompra>>` e é só com rede. No Supabase: `_comRede(() => _rpc('sugestao_lista', {'p_hoje': dataIso(hoje ?? DateTime.now())}), semRede: 'Sem rede: a sugestão precisa do servidor.')`, com a resposta mapeada por `MediaCompra.fromMap`. Os outros parâmetros ficam com os valores por omissão do servidor. Nas 4 implementações falsas com `implements`: `@override Future<List<MediaCompra>> sugestaoLista({DateTime? hoje}) => throw UnimplementedError();`.
- T3. `providers.dart`: `sugestaoListaProvider = FutureProvider.autoDispose<List<MediaCompra>>`, com `refazerQuandoVoltarARede`, como o `detalhePainelProvider`.
- T4. `lib/features/lista/sugestao_logica.dart` (funções puras, sem Flutter):
  ```dart
  class SugestaoLinha {
    final Artigo artigo;
    final Loja loja;
    final int meses;           // "comprado em X de N meses"
    final num sugerida;        // já arredondada (D5)
    final num? naLista;        // qtd atual se incluido (no carrinho ou não)
    final bool noCarrinho;     // incluido && comprado (Q4 B)
    final ItemLista? anterior; // linha que já existia (incluída ou não), para "Anular"
    final int? precoCent;      // último preço nesta loja (precosAtuais)
    // qtd inicial e marcada: D9
    num get qtdInicial => naLista != null && naLista! >= sugerida ? naLista! : sugerida;
    bool get marcadaInicial =>
        !noCarrinho && (naLista == null || naLista! < sugerida);
  }
  num arredondarSugestao(double media, Unidade unidade);
  List<SugestaoLinha> montarSugestoes({
    required List<MediaCompra> medias,
    required List<Artigo> artigos,
    required List<Loja> lojas,
    required List<ItemLista> itens,
    required List<PrecoAtual> precos,
  });
  ```
  - `arredondarSugestao`:
    - 'un': `max(1, media.round())`, porque o `round` do Dart arredonda 0,5 para cima;
    - 'kg': `g = kgParaG(media)`, depois `r = max(100, ((g + 50) ~/ 100) * 100)` e devolve `r / 1000`;
    - sem `double * 10` (erros de vírgula flutuante).
  - `montarSugestoes`:
    - tira os artigos que não estão em `artigos` e as lojas que não estão em `lojas` ou estão `arquivada`. Os artigos no carrinho ficam (Q4 B);
    - `naLista` = `item.qtd` se `item.incluido`, senão `null`; `noCarrinho` = `item.incluido && item.comprado`;
    - `anterior` = o item da mesma loja e artigo, se existir;
    - ordena pela ordem das lojas em `lojas` e depois por `artigo.nome.toLowerCase()`.
  - Confirmar no código os nomes dos campos de `Artigo`, `Loja` e `PrecoAtual` antes de escrever; não adivinhar.
- Testes, em `test/sugestao_logica_test.dart`:
  - 'un': 0,49 → 1; 0,5 → 1; 0,75 → 1; 1,5 → 2; 2,25 → 2; 4,5 → 5;
  - 'kg': 0,04 → 0,1; 0,049 → 0,1; 0,15 → 0,2; 1,641 → 1,6; 1,966 → 2,0;
  - artigo já na lista com qtd maior → desmarcado e `qtdInicial` = atual;
  - artigo já na lista com qtd menor → marcado e `qtdInicial` = sugestão, com `naLista` preenchido;
  - linha com `incluido = false` → tratada como fora da lista, marcada, com `anterior` preenchido;
  - artigo no carrinho → aparece, com `noCarrinho = true`, desmarcado (mesmo com a sugestão maior) e `naLista` = qtd do carrinho;
  - loja arquivada → fora;
  - artigo que já não está em `artigos` (eliminado) → fora;
  - ordem por loja e depois por nome;
  - `medias` vazia → lista vazia.

  Em `estatisticas_repositorio_test.dart`:
  - chama `sugestao_lista` com `p_hoje = '2026-11-29'` e lê duas linhas (uma `media` inteira e uma decimal);
  - um pedido que esgota o tempo → `ErroDados('Sem rede: a sugestão precisa do servidor.')`.

  A regra do mês antes e depois do dia 27 está no SQL e é verificada no bloco A (T2.2), não no Dart.

### C · Botão e folha na Lista [x] (2026-11-29; revisto: format e analyze sem avisos, 734 testes verdes e 1 saltado, que já o estava; o erro fica à vista durante as novas tentativas, como no detalhe do Painel)
**Ficheiros:**
- novo `lib/features/lista/folha_sugestao.dart`;
- `lib/features/lista/lista_page.dart` (ação e `_sugerir`);
- testes: novo `test/sugestao_lista_test.dart` (ver o `_ListaFalsa` de `test/lista_test.dart:705` e `test/fakes.dart` antes de criar implementações falsas novas).

**Impacto:** `lista_page.dart` só ganha uma ação e um método; o resto da Lista não muda.

- T1. Em `lista_page.dart`, um `IconButton` antes do `PopupMenuButton` de partilhar (Q2 A), com `Icons.auto_awesome_outlined`, `tooltip: 'Sugerir lista do mês'` e `onPressed: _sugerir`.
- T2. `_sugerir()`:
  - abre `abrirFolhaSugestao(context)`, que devolve `List<SugestaoLinha>` (só as marcadas, com a quantidade final) ou `null`;
  - se a lista não estiver vazia, guarda `repo = ref.read(listaRepositoryProvider)` antes de qualquer `await` e chama `repo.incluir(lojaId: …, artigoId: …, qtd: …)` para cada uma, em sequência;
  - depois, `if (!mounted) return;` e `_mensagem('N artigos juntos à lista.', acao: SnackBarAction(label: 'Anular', …))`;
  - o "Anular" faz, para cada linha: `anterior != null ? repo.repor(anterior) : repo.definirIncluido(ItemLista(id: null, lojaId:…, artigoId:…, qtdPadrao: qtd, incluido: true), incluido: false)` (Q5 A).
- T3. `folha_sugestao.dart`:
  - `showModalBottomSheet` como em `folha_detalhe.dart` (Q3 A), com `FractionallySizedBox(heightFactor: 0.85)`;
  - um `ConsumerStatefulWidget` que lê `sugestaoListaProvider`, `artigosProvider`, `lojasProvider`, `itensListaProvider` e `precosAtuaisProvider` e chama `montarSugestoes`;
  - o estado local guarda, por linha, se está marcada e a quantidade (iniciadas com `marcadaInicial` e `qtdInicial`).
  - Título "Sugerir lista do mês" (`Semantics(header: true)`) e, por baixo, "Média das compras de 20 a 27 dos últimos 4 meses".
  - Estados:
    - a carregar: `CircularProgressIndicator`;
    - erro: o texto do `ErroDados` (ex.: "Sem rede: a sugestão precisa do servidor.") e um botão "Tentar de novo" (`ref.invalidate`); sem rodapé, nada é escrito;
    - vazio: "Nada a sugerir: nenhum artigo foi comprado entre os dias 20 e 27 em pelo menos 2 dos últimos 4 meses.";
    - com linhas: os grupos e o rodapé.
  - Grupos por loja, com o nome da loja como cabeçalho (`Semantics(header: true)`). Cada linha tem:
    - a caixa (`Checkbox`, com rótulo semântico igual ao nome do artigo) e o nome;
    - por baixo, "Comprado em X de 4 meses", com " · no carrinho: Y" quando `noCarrinho`, ou " · na lista: Y" quando há `naLista` (`formatarQtd`);
    - à direita, um botão de texto com a quantidade (`formatarQtd`), dica "Alterar quantidade" e área de toque ≥ 48 px, que abre `DialogoQuantidade` (título "Quantidade", inicial = a quantidade atual da linha). Uma quantidade nova marca a linha.
    - O texto nunca encolhe (sem `FittedBox` nem reticências, decisão 0016); com letra grande, parte por palavras.
  - Rodapé fixo:
    - "N artigos · estimado X", com X = soma de `valorEstimadoCent(unidade, qtd, precoCent)` das marcadas, ignorando os nulos, e `formatarCent`;
    - `FilledButton` "Juntar à lista", desligado com 0 marcadas, que faz `Navigator.pop(context, marcadas)`.
  - Cores e tipos só do tema (`Theme.of(context)`, `CoresCabaz`); nada de cores fixas.
- Testes de widget (`test/sugestao_lista_test.dart`, com as implementações falsas de `EstatisticasRepository` e `ListaRepository`):
  - o botão abre a folha com 2 lojas e as linhas por grupo;
  - desmarcar um artigo e "Juntar à lista" → `incluir` só nos marcados, com a qtd e a loja certas;
  - alterar a quantidade no diálogo → `incluir` com a nova;
  - artigo já na lista com qtd maior → vem desmarcado e mostra "na lista";
  - artigo no carrinho → vem desmarcado e mostra "no carrinho"; marcá-lo e juntar → `incluir` com a qtd escolhida;
  - "Anular" → `repor` no que existia e `definirIncluido(false)` no que era novo;
  - erro sem rede → a mensagem aparece, não há "Juntar à lista" e `incluir` nunca é chamado;
  - vazio → a mensagem;
  - 360×760 com letra ×2 → sem transbordos (`tester.takeException()` nulo);
  - tema escuro → abre sem exceções e o texto do rodapé usa uma cor do tema.

  Os testes existentes da Lista continuam verdes sem mudanças (exceto se um contar ícones no cabeçalho; nesse caso atualiza-se o número, sem apagar o teste).

### D · Portão [x] (2026-11-29; build da web e APK release sem erros, APK instalado com `adb install -r`; o utilizador confirmou o portão no telemóvel e na web)
- Verificação completa (secção 3, "Comum") e `flutter build web` e `flutter build apk --release`, sem erros.
- APK instalado com `adb install -r` (o utilizador ou o revisor; nunca `flutter test` no telemóvel).
- Visto pelo utilizador, no telemóvel e na web (`flutter run -d chrome`), em claro e escuro, abaixo e acima de 800 px e com letra a 200 %:
  - abrir a sugestão;
  - os números da secção 0 (41 artigos, Leite 5, Pão de forma 14 cereais 2, Banana 1,6 kg);
  - desmarcar, alterar e juntar;
  - "Anular";
  - sem rede (modo avião): a mensagem, e nada escrito.
- `docs/` atualizado: `ESTADO.md` (Fase 19 concluída), este ficheiro, `mapa.md` (os 3 ficheiros novos de `lib/`, a migração e a verificação) e `sincronizacao.md`.
- Push só depois de o utilizador confirmar o portão.

## 4. Papéis: executor e revisor

**Executor (DeepSeek V4.1 Flash).** Regras, além de `AGENTS.md`:
1. Ler, por esta ordem: `AGENTS.md`, este ficheiro (sobretudo as secções 0, 1 e o bloco atual), `docs/ESTADO.md` e só os ficheiros e linhas que o bloco nomeia.
2. Antes de `grep` ou de ler ficheiros, `graphify explain "<símbolo>"` ou `graphify query "<pergunta>"`. Antes de editar um ficheiro partilhado, escrever o impacto numa linha.
3. Fazer só o bloco atual e só nos ficheiros listados. Se um ficheiro, campo, método ou coluna não existir como o plano diz, **parar e reportar**; não inventar nem contornar.
4. Não mudar as decisões D1 a D11 nem as respostas Q1 a Q5. Se uma parecer errada, dizer no relatório.
5. Um teste por cada regra do bloco. Nenhum teste existente é apagado, saltado ou enfraquecido.
6. Nunca: `apply_migration`, `git push`, `flutter test` no telemóvel, pacotes novos, mudanças em `pubspec.yaml`, ou ids, e-mails e valores reais do utilizador em ficheiros do repositório.
7. Mostrar a saída real dos três comandos. Um comando que falhe não se dá como passado.

**Revisor (Claude Opus), depois de cada bloco:**
- `git diff` do commit: só os ficheiros do bloco, sem código morto, sem abstrações a mais, estilo igual ao que existe;
- correr de novo os três comandos;
- no A: as verificações da paragem, no Supabase;
- no B: as regras de arredondamento, os filtros e o `_comRede`;
- no C: os estados, a semântica, as áreas de toque e os `mounted` depois dos `await`;
- aprovar ou devolver com a lista do que corrigir (o executor corrige na mesma conversa). Só depois de aprovado se passa ao bloco seguinte.

## 5. Relatório no fim de cada bloco
- Ficheiros alterados (caminhos).
- Migração (se houver) e o que o utilizador tem de aplicar.
- Validações executadas, com o resultado real; validações não executadas e porquê.
- Desvios ao plano e porquê.
- Limitações e bugs encontrados. Os que bloqueiam o bloco seguinte entram nele como "Pré-requisito 0"; os outros ficam à parte, para decisão.
