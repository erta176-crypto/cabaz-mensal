# Fase 24 · O orçamento entra na cópia JSON

**Estado:** concluída (portão confirmado pelo utilizador a 2026-12-01). Plano aprovado pelo utilizador a 2026-12-01. O utilizador escolheu este ponto do `notas.md`: "Orçamento (Fase 4) fora da cópia JSON e da importação".

Blocos A → B → C. O A e o B são do executor. O C é do revisor e do utilizador.

| Bloco | O quê | Modelo executor | Porquê |
|---|---|---|---|
| A | A cópia JSON passa a levar os orçamentos | DeepSeek V4.1 Flash 1017 | 3 ficheiros, só Dart, sem servidor nem esquema |
| B | Restaurar a cópia repõe os orçamentos | GLM 5.3 | tem uma migração (RPC `importar_seed`) |
| C | Revisão, migração aplicada e portão | — | revisor e utilizador |

**Commit base (cada bloco):** preenchido pelo executor. Antes de alterar qualquer ficheiro, correr `git rev-parse HEAD` e `git status --porcelain`. Se o working tree não estiver limpo, PARAR e registar no relatório.

## Pré-requisito 0
Nenhum. A Fase 23 ficou concluída a 2026-12-01 (`1f04a8f`).

## 0. Contexto (confirmado a 2026-12-01, main `1f04a8f`)

### Como funciona a cópia JSON hoje
- **Exportar** (`lib/features/importar_exportar/importar_exportar_page.dart`, linhas 803 a 805):
  1. `SupabaseDadosRepository.lerTudo()` lê do servidor cada tabela da lista `tabelas` (`lib/data/supabase/supabase_repositorios.dart`, linhas 149 a 158);
  2. `montarExportacao` (`lib/import/exportar.dart`) monta o JSON versão 2;
  3. o ficheiro é gravado.
- **Importar** (mesma página, linhas 686 a 703):
  1. `SeedFicheiro.lerTexto` (`lib/import/seed_modelo.dart`) lê e valida o ficheiro;
  2. `ImportadorSeed.importar` (`lib/import/importar_seed.dart`, linha 316) chama `montarPayload`, que gera **ids novos** para lojas, categorias, artigos e compras;
  3. a RPC `importar_seed` grava tudo numa só transação. Com `substituir`, apaga primeiro tudo com `apagar_todos_dados()`;
  4. a página chama `recarregarTudo()`, que volta a puxar para a cache as tabelas de `tabelasSync` (`lib/data/local/base_local.dart`, linha 51). `orcamentos` já está nessa lista.

### O problema
- `tabelas` não tem `'orcamentos'`. Por isso, `lerTudo()` não os lê e `montarExportacao` não os escreve.
- `SeedFicheiro` não tem orçamentos, `PayloadImportacao` também não, e a RPC `importar_seed` não os grava.
- `apagar_todos_dados()` **já apaga** os orçamentos (`supabase/migrations/20261027000000_fase4_orcamentos.sql`). Resultado: restaurar uma cópia com "substituir" **apaga os orçamentos e não os repõe**.
- Correção ao `notas.md`: a nota fala em `importar_lote`. Quem restaura a cópia é a `importar_seed`. A `importar_lote` (CSV/XLSX de compras) fica fora desta fase.

### A tabela `orcamentos` (migração `20261027000000_fase4_orcamentos.sql`)
- Colunas: `id uuid` (chave), `user_id` (por omissão `auth.uid()`), `mes date` (sempre dia 1), `categoria_id uuid` (null = total do mês), `valor_cent integer` (≥ 0), `criado_em`, `atualizado_em`, `apagado_em`.
- Restrição `orcamentos_unico`: um só orçamento por `(user_id, mes, categoria_id)`, com `null` a contar como igual.
- **O id não é aleatório.** É um uuid v5 de `utilizador|AAAA-MM|categoria` (`idOrcamento` em `lib/domain/orcamento.dart`, linha 49). A app calcula-o sempre que grava um orçamento (`lib/data/local/repositorios_locais.dart`, linha 370), e a sincronização faz upsert por `id`.
- Consequência: na importação, o id **tem de** ser `idOrcamento(utilizador, mes, novaCategoriaId)`. Com um id aleatório, a primeira alteração a esse orçamento na app criava outro id para o mesmo mês e categoria, e o servidor recusava-a (23505 em `orcamentos_unico`).
- `Orcamento.toMap()` já dá `{id, mes: 'AAAA-MM-DD', categoria_id, valor_cent}`.

### Dados reais (consulta só de leitura, 2026-12-01)
1 orçamento ativo: o total de novembro de 2026. Nenhum por categoria, nenhum apagado.

### Formato do ficheiro
- Continua a **versão 2**. A lista nova `orcamentos` é opcional:
  - as cópias antigas (sem a lista) continuam a importar;
  - uma app antiga que leia uma cópia nova ignora a lista (o leitor só lê as chaves que conhece).
- Cada entrada: `{"mes": "AAAA-MM-01", "categoria_id": <id da categoria no ficheiro> ou null, "valor_cent": <inteiro>}`. Sem `id`: o id é recalculado na importação.
- `controlo` ganha `"orcamentos": <número>`. `verificarControlo` só compara totais por loja, por isso nada mais muda.

## 1. Impacto
- `SupabaseDadosRepository.tabelas` (peça partilhada: repositórios). Só é usada em `lerTudo()`. `lerTudo()` é usado em 2 sítios da página Importar e exportar:
  - a cópia JSON (passa a levar os orçamentos, que é o objetivo);
  - a exportação de compras CSV/XLSX (`tabelasCompras`, `lib/export/dados_export.dart`), que só lê `compras` e `linhas_compra`. A chave nova é ignorada.
- `montarExportacao` é usado na página e em testes (`test/importar_seed_test.dart`, `test/embalagens_test.dart`, `test/exportar_loja_eliminada_test.dart`, `test/espera_talao_test.dart`, `test/compras_eliminadas_test.dart`). A chave nova não muda nenhuma das que existem.
- `montarPayload` e `ImportadorSeed` são usados na página (linha 702) e em testes (`test/importar_seed_test.dart`, `test/embalagens_test.dart`, `test/espera_talao_test.dart`, `test/integracao/seed_real_test.dart`). O parâmetro novo `utilizadorId` é **opcional**, por isso nenhuma destas chamadas muda.
- RPC `importar_seed`: só a chama `SupabaseDadosRepository.importar` (`supabase_repositorios.dart`, linha 174). A app instalada hoje não manda `orcamentos`; com a migração nova, `payload -> 'orcamentos'` dá null e o `insert` não grava nada (confirmado no servidor: `jsonb_to_recordset` de null dá 0 linhas). Por isso, a migração não estraga a app antiga.
- `test/fakes.dart` (`FakeDadosRepository.importar`) guarda cada chave do payload como tabela. A chave `orcamentos` passa a ser guardada sem mudar este ficheiro.

## 2. Ficheiros afetados
**Bloco A**
- `lib/data/supabase/supabase_repositorios.dart`: só a lista `tabelas`.
- `lib/import/exportar.dart`: só `montarExportacao`.
- `test/copia_orcamentos_test.dart`: ficheiro novo.
- Documentação: este ficheiro e `docs/ESTADO.md`.

**Bloco B**
- `supabase/migrations/20261203000000_fase24_orcamentos_copia.sql`: ficheiro novo.
- `lib/import/seed_modelo.dart`: classe nova `SeedOrcamento`, campo `SeedFicheiro.orcamentos`, leitura em `_Leitor.ler` e validação em `_validarReferencias`.
- `lib/import/importar_seed.dart`: `PayloadImportacao`, `montarPayload` e `ImportadorSeed`.
- `lib/features/importar_exportar/importar_exportar_page.dart`: só a linha que cria o `ImportadorSeed` (linha 702).
- `test/copia_orcamentos_test.dart`: testes novos.
- Documentação: este ficheiro, `docs/ESTADO.md`, `docs/planning/notas.md` e `docs/architecture/mapa.md`.

## 3. Blocos

### A · A cópia JSON passa a levar os orçamentos [x] (2026-12-01)
**Estado:** feito a 2026-12-01; ver `fase-24-A-report.md`. Falta o bloco B.
**Modelo executor:** DeepSeek V4.1 Flash 1017. São 3 ficheiros, só Dart, sem servidor nem esquema.

**Tarefas**
1. **T1.** Ler o `AGENTS.md` (Segurança, Código e Comandos de validação), este plano por completo e os ficheiros do bloco A (secção 2). Antes de qualquer grep, usar o graphify (`graphify explain "montarExportacao"` e `graphify explain "lib/data/supabase/supabase_repositorios.dart::tabelas"`).
2. **T2 · Primeiro os testes, a falhar.** Criar `test/copia_orcamentos_test.dart` com os testes do T3. Correr `flutter test test/copia_orcamentos_test.dart --reporter compact` e colar a falha no relatório. Os testes têm de falhar. Se algum passar já, PARAR e registar.
3. **T3 · Testes** (num `group('cópia JSON: exportar orçamentos', ...)`):
   - **a)** `'a lista de tabelas lidas do servidor inclui os orçamentos'`: `SupabaseDadosRepository.tabelas` contém `'orcamentos'`.
   - **b)** `'exporta os orçamentos ativos, sem id'`:
     - tabelas de entrada com 2 categorias ativas (`c1`, `c2`), 1 categoria apagada (`c3`, com `apagado_em`), e 4 orçamentos:
       1. total de novembro (`mes: '2026-11-01'`, `categoria_id: null`, `valor_cent: 40000`, `apagado_em: null`);
       2. novembro da `c1` (`valor_cent: 5000`);
       3. dezembro da `c2`, **apagado** (`apagado_em` preenchido);
       4. novembro da `c3` (categoria apagada);
     - esperar `json['orcamentos']` igual a exatamente:
       `[{'mes': '2026-11-01', 'categoria_id': null, 'valor_cent': 40000}, {'mes': '2026-11-01', 'categoria_id': 'c1', 'valor_cent': 5000}]` (pela ordem das tabelas de entrada);
     - esperar `json['controlo']['orcamentos']` igual a 2.
   - **c)** `'sem orçamentos, a lista vai vazia'`: tabelas sem a chave `orcamentos` → `json['orcamentos']` igual a `[]` e `json['controlo']['orcamentos']` igual a 0.
   - Montar as tabelas de entrada à mão, no próprio teste, com as colunas que `montarExportacao` lê (ver `test/exportar_loja_eliminada_test.dart` como exemplo). Usar `agora: DateTime(2026, 12, 1)`.
4. **T4 · `tabelas`.** Em `supabase_repositorios.dart`, juntar `'orcamentos'` à lista `tabelas`, a seguir a `'categorias'` (a ordem não importa para a leitura; fica junto da tabela de que depende).
5. **T5 · `montarExportacao`.**
   - Antes do `return`, a seguir a `itensLista`:
     ```dart
     // O id é recalculado na importação (idOrcamento), por isso não vai.
     final orcamentos = [
       for (final o in t('orcamentos'))
         if (o['categoria_id'] == null ||
             categoriasAtivas.contains(o['categoria_id']))
           o,
     ];
     ```
   - No mapa devolvido, entre `'precos'` e `'controlo'`:
     ```dart
     'orcamentos': [
       for (final o in orcamentos)
         {
           'mes': o['mes'],
           'categoria_id': o['categoria_id'],
           'valor_cent': o['valor_cent'],
         },
     ],
     ```
   - Em `'controlo'`, a seguir a `'precos'`: `'orcamentos': orcamentos.length,`.
   - Não mudar mais nada no ficheiro.
6. **T6 · Verificação e documentação.**
   - Correr a verificação (secção 4) e o `graphify update .`.
   - Neste ficheiro: marcar "A · … [x] (data)" e escrever uma linha de estado.
   - Em `docs/ESTADO.md`, pôr na "Fase atual": "Fase 24 · bloco A feito; a seguir o bloco B (restaurar os orçamentos)".

**Critérios de aceitação (A)**
1. Os testes do T3 falharam antes da mudança (saída colada) e passam depois.
2. A cópia exportada tem a lista `orcamentos` só com os orçamentos ativos de categorias ativas (ou do total), sem `id`, e `controlo.orcamentos` com o número certo.
3. Os testes que já existem passam sem mudanças.
4. `git diff --stat` só mostra os ficheiros do bloco A (secção 2).
5. `dart format`, `flutter analyze` (sem avisos) e `flutter test` passam (secção 4).

### B · Restaurar a cópia repõe os orçamentos [x] (2026-12-01)
**Estado:** feito a 2026-12-01; ver `fase-24-B-report.md`. Falta a revisão, a migração e o portão (bloco C).
**Modelo executor:** GLM 5.3. Tem uma migração (RPC `importar_seed`) e liga leitura, payload e página.

**Pré-requisito:** bloco A feito e no commit.

**Tarefas**
1. **T1.** Ler o `AGENTS.md`, este plano por completo e os ficheiros do bloco B (secção 2). Ler a versão atual da RPC em `supabase/migrations/20261130000000_fase18_embalagem.sql` (a função `public.importar_seed`, da linha 49 ao `$$;` que a fecha). Antes de qualquer grep, usar o graphify (`graphify explain "montarPayload"`, `graphify explain "ImportadorSeed"`, `graphify explain "SeedFicheiro"` e `graphify explain "idOrcamento"`).
2. **T2 · Primeiro os testes, a falhar.** Juntar a `test/copia_orcamentos_test.dart` os testes do T3, num `group('cópia JSON: restaurar orçamentos', ...)`. Correr `flutter test test/copia_orcamentos_test.dart --reporter compact` e colar a falha (de compilação ou de teste) no relatório.
3. **T3 · Testes.** Partir de `test/fixtures/seed_mini.json` (categorias com ids `1` e `2`), ler com `jsonDecode` e juntar a lista `orcamentos` ao mapa antes de chamar `SeedFicheiro.lerTexto(jsonEncode(j))`. Não alterar o ficheiro da fixture.
   - **a)** `'cópia sem orçamentos continua a ler'`: a fixture tal como está → `seed.orcamentos` vazio.
   - **b)** `'lê os orçamentos'`: `[{'mes': '2026-11-01', 'categoria_id': null, 'valor_cent': 40000}, {'mes': '2026-11-01', 'categoria_id': 2, 'valor_cent': 5000}]` → 2 orçamentos; o 2.º com `categoriaId` `'2'`, `mes` `DateTime(2026, 11, 1)` e `valorCent` 5000.
   - **c)** `'recusa orçamentos inválidos'`: cada caso, sozinho, lança `SeedInvalido`:
     1. `mes` `'2026-11-15'` (não é dia 1);
     2. `valor_cent` `-1`;
     3. `valor_cent` `12.5`;
     4. `categoria_id` `99` (não existe);
     5. dois orçamentos com o mesmo mês e a mesma categoria (dois totais de `'2026-11-01'`).
   - **d)** `'o id é o do utilizador que importa'`: `montarPayload(seed, novoId: <gerador id-1, id-2, …>, utilizadorId: 'u1')` com o caso b):
     - `p.orcamentos[1].categoriaId` é o id novo da categoria `2` (o mesmo que `p.categorias[1].id`);
     - `p.orcamentos[0].id == idOrcamento('u1', DateTime(2026, 11), null)`;
     - `p.orcamentos[1].id == idOrcamento('u1', DateTime(2026, 11), p.categorias[1].id)`;
     - `p.toJson()['orcamentos']` tem 2 mapas, com `mes` `'2026-11-01'`.
   - **e)** `'sem utilizador não monta orçamentos'`: `montarPayload(seed)` com o caso b) lança `StateError`. Com a fixture sem orçamentos, `montarPayload(seed)` continua a funcionar.
   - **f)** `'exportar e restaurar mantém os orçamentos'`, com `BaseEmMemoria` e `FakeDadosRepository` (`test/fakes.dart`):
     1. `ImportadorSeed(dados: dados, utilizadorId: 'u1').importar(<caso b>, substituir: false)`;
     2. `montarExportacao(await dados.lerTudo(), agora: DateTime(2026, 12, 1))`, `exportacaoParaTexto` e `SeedFicheiro.lerTexto`;
     3. voltar a importar o ficheiro relido com `substituir: true`;
     4. esperar em `base.t('orcamentos')` 2 linhas: o total de `'2026-11-01'` com 40000 e, para a categoria cujo nome é "Mercearia" (procurar o id em `base.t('categorias')`), 5000. Cada `id` igual a `idOrcamento('u1', DateTime(2026, 11), <categoria>)`.
4. **T4 · Migração** `supabase/migrations/20261203000000_fase24_orcamentos_copia.sql`:
   - Cabeçalho em comentário, como nas outras migrações:
     - "Cabaz Mensal · Fase 24, bloco B · orçamentos na cópia JSON";
     - "`importar_seed` passa a gravar `payload -> 'orcamentos'` e a contá-los. Sem a lista (apps antigas), não grava nenhum.";
     - "Como desfazer: voltar a correr `importar_seed` de `20261130000000_fase18_embalagem.sql`."
   - `begin;` … `commit;` à volta.
   - `create or replace function public.importar_seed(payload jsonb, substituir boolean default false)` com o corpo **igual** ao de `20261130000000_fase18_embalagem.sql`, e só 2 mudanças:
     1. depois do `insert into public.itens_lista …;`:
        ```sql
        insert into public.orcamentos (id, mes, categoria_id, valor_cent)
        select id, mes, categoria_id, valor_cent
        from jsonb_to_recordset(payload -> 'orcamentos')
          as x(id uuid, mes date, categoria_id uuid, valor_cent integer);
        ```
     2. no `jsonb_build_object` do `return`, a seguir a `'itens_lista'`:
        `'orcamentos', (select count(*) from public.orcamentos where user_id = uid),`
   - Manter `language plpgsql`, `security invoker` e `set search_path = ''`. Não mexer em `grant`/`revoke` (o `create or replace` mantém-nos).
   - **Não aplicar a migração.** Nada de `supabase db push` nem SQL contra o projeto remoto (Segurança).
5. **T5 · `seed_modelo.dart`.**
   - Classe nova, a seguir a `SeedPreco`:
     ```dart
     class SeedOrcamento {
       const SeedOrcamento({
         required this.mes,
         required this.categoriaId,
         required this.valorCent,
       });
       final DateTime mes; // dia 1 do mês
       final String? categoriaId; // null = total do mês
       final int valorCent;
     }
     ```
   - `SeedFicheiro`: campo `final List<SeedOrcamento> orcamentos;`, `required this.orcamentos` no construtor, a seguir a `precos`.
   - Em `_Leitor.ler`, a seguir a `precos`, ler com `_lista('orcamentos', ..., obrigatoria: false)`:
     - `mes` com `_data(m, 'mes', onde)`; se `mes.day != 1`, `_erro('$onde: "mes" tem de ser o dia 1 (AAAA-MM-01).')`;
     - `valor_cent` com `_inteiro(m, 'valor_cent', onde)`; se for negativo, `_erro('$onde: "valor_cent" não pode ser negativo.')`; se for null (erro já registado), usar 0;
     - `categoria_id` com `_id(m, 'categoria_id', onde, opcional: true)`.
   - Em `_validarReferencias`:
     - cada orçamento: `ref(categorias, o.categoriaId, 'Orçamento de <AAAA-MM>')`;
     - repetidos: chave `'<AAAA-MM-DD>|<categoria ou total>'`; a segunda ocorrência dá `_erro('Orçamento repetido: <AAAA-MM> (<categoria ou total>).')`.
   - Usar `dataIso` de `lib/domain/modelos.dart` para escrever a data, se o ficheiro já o importar ou se for preciso importá-lo.
6. **T6 · `importar_seed.dart`.**
   - `PayloadImportacao`: campo `final List<Orcamento> orcamentos;` (`required` no construtor; só `montarPayload` o constrói) e, em `toJson`, `'orcamentos': [for (final x in orcamentos) x.toMap()]`.
   - `montarPayload(SeedFicheiro f, {String Function()? novoId, String? utilizadorId})`:
     - se `f.orcamentos` não estiver vazio e `utilizadorId` for null, `throw StateError('Sem utilizador: não é possível importar os orçamentos.')`;
     - para cada orçamento: `categoriaId` novo = `o.categoriaId == null ? null : idCategoria[o.categoriaId]!`; `id` = `idOrcamento(utilizadorId, o.mes, categoriaIdNovo)`; `Orcamento(id: …, mes: DateTime(o.mes.year, o.mes.month), categoriaId: …, valorCent: o.valorCent)`.
     - Atualizar o comentário do topo do ficheiro: juntar ao ponto 2 "ids dos orçamentos recalculados para o utilizador (idOrcamento)".
   - `ImportadorSeed({required this.dados, this.utilizadorId, this.novoId})`, com `final String? utilizadorId;`, passado a `montarPayload`.
7. **T7 · Página.** Em `importar_exportar_page.dart`, linha 702: `ImportadorSeed(dados: dados, utilizadorId: ref.read(utilizadorIdProvider))`. Não mudar mais nada na página (o ecrã do resultado fica igual).
8. **T8 · Verificação e documentação.**
   - Correr a verificação (secção 4) e o `graphify update .`.
   - Neste ficheiro: marcar "B · … [x] (data)" e escrever uma linha de estado.
   - Em `docs/ESTADO.md`, pôr na "Fase atual": "Fase 24 · bloco B feito; a seguir a revisão, a migração e o portão (bloco C)".
   - Em `docs/planning/notas.md`, apagar o ponto "Orçamento (Fase 4) fora da cópia JSON e da importação …".
   - Em `docs/architecture/mapa.md`:
     - na linha "Cópia completa JSON …", acrescentar "com os orçamentos (lista opcional `orcamentos`; o id é recalculado na importação)";
     - na lista das migrações, a seguir à última, a linha: "`fase24_orcamentos_copia`: `importar_seed` grava e conta os orçamentos (`payload -> 'orcamentos'`, opcional)."

**Critérios de aceitação (B)**
1. Os testes do T3 falharam antes da mudança (saída colada) e passam depois.
2. Uma cópia sem a lista `orcamentos` continua a ler e a importar como antes.
3. Os orçamentos inválidos (dia ≠ 1, valor negativo ou não inteiro, categoria inexistente, repetidos) dão `SeedInvalido`, com uma mensagem por problema.
4. O id de cada orçamento importado é `idOrcamento(utilizador, mês, categoria nova)`.
5. Exportar e restaurar (com "substituir") mantém os orçamentos (teste f).
6. A migração existe, não foi aplicada, e o corpo de `importar_seed` só difere do de `20261130000000_fase18_embalagem.sql` nas 2 mudanças do T4 (colar no relatório o `diff` entre as duas funções).
7. Os testes que já existem passam sem mudanças. Nenhuma chamada existente a `montarPayload` ou `ImportadorSeed` em `test/` foi alterada.
8. `git diff --stat` só mostra os ficheiros do bloco B (secção 2).
9. `dart format`, `flutter analyze` (sem avisos) e `flutter test` passam (secção 4).
10. Este plano, o `ESTADO.md`, o `notas.md` e o `mapa.md` estão atualizados (T8).

### Restrições (A e B)
- Inspecionar o código existente antes de alterar qualquer ficheiro.
- Proibido alterar ficheiros fora da secção 2 do seu bloco, salvo se for indispensável para os critérios de aceitação. Se acontecer, justificar no relatório.
- Proibido adicionar ou atualizar dependências (`pubspec.yaml`) e alterar a configuração de build.
- Proibido inventar APIs, métodos ou opções. Na dúvida, parar e registar.
- Não mudar a versão do ficheiro (continua 2), `verificarControlo`, `test/fakes.dart`, `test/fixtures/seed_mini.json`, `apagar_todos_dados` nem `importar_lote`.
- Nenhum teste que já existe é apagado, saltado ou enfraquecido.
- Cumprir a secção "Segurança" do `AGENTS.md`: nada de `flutter run`, `flutter install` nem `flutter test` com `-d`; nenhuma migração aplicada nem SQL contra o servidor; sem `git commit`, `push` nem `reset`.
- Se algo no código não bater certo com a secção 0, PARAR, não improvisar e registar no relatório.

### C · Revisão, migração e portão [x] (2026-12-01; A e B revistos e no commit, format, analyze e 803 testes a passar e 1 saltado; migração aplicada pelo utilizador e verificada por SQL, advisors sem avisos novos; builds web e APK release feitos; APK instalado com `adb install -r`; a cópia exportada leva o orçamento de novembro; o utilizador confirmou o portão)
Do revisor e do utilizador; o executor não entra aqui.
1. O revisor revê o diff de cada bloco, volta a correr os comandos da secção 4 e faz o commit de cada bloco aprovado.
2. O utilizador aplica `20261203000000_fase24_orcamentos_copia.sql` no SQL Editor, **antes** de instalar o APK novo. Sem a migração, a app nova restaura uma cópia sem os orçamentos e sem dar erro.
3. O revisor verifica no servidor (só leitura):
   - `pg_get_functiondef('public.importar_seed(jsonb, boolean)'::regprocedure)` contém o `insert into public.orcamentos` e a contagem;
   - `security invoker` e `search_path` iguais aos de antes;
   - `get_advisors` (segurança e desempenho) sem avisos novos.
4. O revisor faz o build web e o build do APK release (comandos do portão no `AGENTS.md`).
5. O utilizador instala o APK por cima, com `adb install -r` (nunca desinstalar primeiro), e confirma:
   1. "Exportar → Cópia completa (JSON)" cria um ficheiro com `"orcamentos"`: hoje deve ter 1 entrada (total de novembro de 2026) e `"controlo"` com `"orcamentos": 1`;
   2. o Painel e a Lista continuam a mostrar o orçamento como antes.
   - Restaurar a cópia na conta real **não** faz parte do portão (substitui todos os dados). A ida e volta está coberta pelo teste f. Só se houver uma conta de teste, restaurar lá a cópia e ver o orçamento no Painel.
6. O utilizador confirma o portão. Depois, o revisor atualiza o `ESTADO.md`, faz o commit e o push.

## 4. Verificação (blocos A e B)
```
dart format --set-exit-if-changed lib test
flutter analyze
flutter test --reporter compact
graphify update .
```
Nunca comandos sobre o telemóvel nem contra o servidor.

## 5. Relatório obrigatório
Escrever `docs/planning/fase-24-A-report.md` (bloco A) ou `docs/planning/fase-24-B-report.md` (bloco B) com:
0. o commit base (saída de `git rev-parse HEAD` e `git status --porcelain` antes de começar);
1. os ficheiros alterados e, se algum estiver fora da secção 2, porquê;
2. os comandos executados, com a **saída real** colada (as últimas linhas de cada um; não resumir com "passou"), incluindo a falha dos testes do T2;
3. os critérios de aceitação do bloco: cumprido ou não cumprido, um a um;
4. as limitações, dúvidas e desvios ao plano;
5. os bugs encontrados fora do âmbito (não corrigir, só registar).
