# Fase 26 · Reimportar um talão não repete os preços

**Estado:** concluída a 2026-12-06 (portão confirmado pelo utilizador). Aprovada a 2026-12-06 (A em Q1 e A em Q2). Bloco A feito pelo revisor (Claude Opus), a pedido do utilizador, em vez do Kilo Code; a seguir o bloco B (migração no SQL Editor e portão). O utilizador escolheu este ponto do `notas.md`: "reimportar o mesmo talão cria registos repetidos para a mesma data".

Blocos A → B. O A é do executor. O B é do revisor e do utilizador.

**Modelo executor (bloco A):** GLM 5.3. A fase cria uma migração SQL (muda a RPC `importar_lote`).

**Commit base:** preenchido pelo executor. Antes de alterar qualquer ficheiro, correr `git rev-parse HEAD` e `git status --porcelain`. Se o working tree não estiver limpo, PARAR e registar no relatório.

## Pré-requisito 0
Nenhum. A Fase 25 ficou concluída a 2026-12-01 (`22e3a03`).

## 0. Contexto (confirmado a 2026-12-01, main `22e3a03`)

### O erro
- Eliminar um talão (Fase 15) marca `compras.apagado_em`, mas os `registos_preco` desse talão ficam. Isto foi uma decisão do utilizador (Fase 15, D6) e **não muda nesta fase**.
- Uma compra eliminada deixa de contar como "Já existe" (`comprasExistentesDe`, `lib/data/supabase/supabase_repositorios.dart`, linhas 67 a 81). Por isso, o mesmo talão pode ser importado outra vez.
- `loteDosTaloes` (`lib/import/taloes/importar_taloes.dart`, linhas 312 a 397) gera um id novo (`r.novoId()`) para cada preço, com `origem: 'talao'`.
- A RPC `importar_lote` (versão atual em `supabase/migrations/20261130000000_fase18_embalagem.sql`, linhas 144 a 266) grava os preços com `on conflict (id) do nothing` (linhas 205 a 211). Como o id é novo, o mesmo preço entra outra vez, com o mesmo artigo, loja, data e valor.
- `registos_preco` não tem `compra_id` (`20261015000000_fase0.sql`, linhas 69 a 79). Por isso, não dá para saber de que talão veio cada preço.

### Dados no servidor (leitura a 2026-12-01)
- 2207 `registos_preco`, 2205 ativos. Há 3 compras eliminadas.
- Há **23 grupos** de preços ativos repetidos, todos com origem `talao`: o mesmo utilizador, artigo, loja, data, valor e origem. São 23 registos a mais. Alguns podem vir de reimportações e outros do mesmo artigo repetido no mesmo talão. Para o preço atual e para a evolução do preço, os dois casos são iguais.

### Proposta
A RPC `importar_lote` deixa de gravar um preço quando já existe um preço ativo igual: mesmo `user_id`, `artigo_id`, `loja_id`, `data`, `preco_cent` e `origem`. Também não grava duas vezes o mesmo preço vindo no mesmo lote. A app não muda. O CSV/XLSX, que usa a mesma RPC, ganha a mesma regra.

### Perguntas para o utilizador (responder antes de aprovar)
- **Q1 · Onde evitar os repetidos?**
  - Opção A: no servidor, na RPC `importar_lote` (migração nova). Vantagem: uma só regra, atómica, que serve para os talões e para o CSV/XLSX, sem mexer no Dart. Desvantagem: precisa de migração, que tu aplicas no SQL Editor.
  - Opção B: na app, ao montar o lote, comparando com os preços da cache. Vantagem: sem migração. Desvantagem: depende de a cache estar completa (ver Fase 25) e fica uma regra por cada importação.
  - **Recomendação: A.**
- **Q2 · E os 23 repetidos que já existem?**
  - Opção A: a mesma migração marca os repetidos como eliminados (`apagado_em = now()`) e fica com o mais antigo de cada grupo. A cache recebe a alteração pela sincronização. Vantagem: os dados ficam limpos. Desvantagem: mexe em 23 linhas reais (mas não as apaga a sério).
  - Opção B: não mexer nos que já existem; a regra só vale daqui para a frente.
  - **Recomendação: A.**

O resto do plano assume **A em Q1 e A em Q2**. Se a resposta for outra, o revisor muda o plano antes de o passar ao executor.

## 1. Impacto
- `importar_lote` é chamado por `SupabaseDadosRepository.importarLote` (`supabase_repositorios.dart`). Este é usado em `importar_exportar_page.dart`, linhas 418 e 587: talões (PDF e fotografia) e CSV/XLSX. A cópia JSON usa `importar_seed`, que não muda.
- A contagem `precos` que a RPC devolve passa a contar só os preços gravados. Confirmar no bloco A se a UI mostra esse número e o que diz (pesquisar `'precos'` em `lib/`).
- `registos_preco` é lido pela evolução do preço, pelo preço atual, pelo Comparar e pela cópia JSON. Os preços repetidos não mudam nenhum valor (são iguais), por isso nada muda, exceto haver menos linhas.
- A remoção dos repetidos (Q2) passa para a cache pela sincronização normal (`apagado_em` com `atualizado_em` novo).

## 2. Ficheiros afetados
- `supabase/migrations/20261204000000_fase26_precos_sem_repetir.sql` (novo).
- Documentação (T4): este ficheiro, `docs/ESTADO.md`, `docs/planning/notas.md` e `docs/architecture/sincronizacao.md`.
- Não muda nenhum ficheiro `.dart`. Se o T1 mostrar que é preciso mudar, PARAR e registar.

## 3. Blocos

### A · Migração: preços sem repetir [x] (2026-12-06)
Feito: migração criada (não aplicada), diff da função só no `insert` dos preços, três comandos verdes. Relatório em `fase-26-A-report.md`.
**Tarefas**
1. **T1.** Ler o `AGENTS.md` (Segurança, Código e Comandos de validação), este plano por completo e a migração `20261130000000_fase18_embalagem.sql` (linhas 144 a 268). Antes de qualquer grep, usar o graphify (`graphify explain "importarLote"`). Pesquisar `'precos'` em `lib/` e registar no relatório onde a contagem aparece na UI.
2. **T2 · Migração nova.** Criar `supabase/migrations/20261204000000_fase26_precos_sem_repetir.sql`, no mesmo estilo das migrações anteriores (comentário no topo, `begin;` … `commit;`):
   - **a)** `create or replace function public.importar_lote(payload jsonb)`: copiar **inteira** a versão de `20261130000000_fase18_embalagem.sql` e mudar **só** o `insert into public.registos_preco` para:
     ```sql
     insert into public.registos_preco (id, artigo_id, loja_id, data, preco_cent, origem, texto)
     select distinct on (x.artigo_id, x.loja_id, x.data, x.preco_cent, x.origem)
            x.id, x.artigo_id, x.loja_id, x.data, x.preco_cent, x.origem, x.texto
     from jsonb_to_recordset(coalesce(payload -> 'precos', '[]'))
       as x(id uuid, artigo_id uuid, loja_id uuid, data date, preco_cent integer, origem text,
            texto text)
     where not exists (
       select 1
       from public.registos_preco r
       where r.user_id = uid
         and r.artigo_id = x.artigo_id
         and r.loja_id = x.loja_id
         and r.data = x.data
         and r.preco_cent = x.preco_cent
         and r.origem = x.origem
         and r.apagado_em is null)
     order by x.artigo_id, x.loja_id, x.data, x.preco_cent, x.origem, x.id
     on conflict (id) do nothing;
     ```
     Pôr por cima um comentário de 2 linhas: um preço igual a um que já existe (mesmo artigo, loja, data, valor e origem) não entra outra vez; assim, reimportar um talão eliminado não repete os preços (Fase 26).
     Manter a assinatura, o `security invoker`, o `set search_path = ''` e os `grant`/`revoke` que a versão anterior tiver (copiar o que lá estiver, sem inventar).
   - **b)** Limpar os repetidos que já existem (Q2). Fica com o mais antigo de cada grupo (`criado_em`, e `id` em caso de empate):
     ```sql
     update public.registos_preco r
     set apagado_em = now()
     from (
       select id,
              row_number() over (
                partition by user_id, artigo_id, loja_id, data, preco_cent, origem
                order by criado_em, id) as n
       from public.registos_preco
       where apagado_em is null
     ) d
     where d.id = r.id
       and d.n > 1;
     ```
     Pôr por cima um comentário de 1 linha a dizer o que faz.
   - Não correr a migração. O utilizador aplica-a no SQL Editor (Segurança).
3. **T3 · Verificação local.** Correr os comandos da secção 4 (devem continuar verdes, porque o Dart não muda). Colar no relatório o `diff` entre a função antiga e a nova: extrair as duas versões de `importar_lote` para ficheiros temporários no scratchpad e correr `diff`. A única diferença tem de ser o `insert into public.registos_preco` e o seu comentário.
4. **T4 · Documentação.**
   - Neste ficheiro: marcar "A · … [x] (data)" e escrever uma linha de estado.
   - Em `docs/ESTADO.md`, pôr na "Fase atual": "Fase 26 · bloco A feito; a seguir a revisão e a migração (bloco B)".
   - Em `docs/planning/notas.md`, no ponto "Talões eliminados (Fase 15)", apagar só a frase "reimportar o mesmo talão cria registos repetidos para a mesma data". O resto do ponto fica.
   - Em `docs/architecture/sincronizacao.md`, secção "Regras", juntar: "`importar_lote` não grava um preço igual a um preço ativo que já existe (mesmo artigo, loja, data, valor e origem), nem duas vezes o mesmo preço no mesmo lote (Fase 26)."

**Restrições**
- Inspecionar o código existente antes de alterar qualquer ficheiro.
- Proibido alterar ficheiros fora da secção 2, salvo se for indispensável para os critérios de aceitação. Se acontecer, justificar no relatório.
- Proibido mudar outras partes do `importar_lote` além do `insert into public.registos_preco` e do seu comentário.
- Proibido mudar migrações antigas.
- Proibido adicionar ou atualizar dependências e alterar a configuração de build.
- Proibido inventar APIs, colunas ou opções. Na dúvida, parar e registar.
- Cumprir a secção "Segurança" do `AGENTS.md`: nunca aplicar a migração nem correr SQL no projeto remoto; nada de `flutter run`, `flutter install` nem `flutter test` com `-d`; sem `git commit`, `push` nem `reset`.
- Se algo no código não bater certo com a secção 0, PARAR, não improvisar e registar no relatório.

**Critérios de aceitação**
1. A migração existe, com `begin;`/`commit;`, a função completa e o `update` da limpeza.
2. O `diff` entre a função antiga e a nova só mostra o `insert into public.registos_preco` e o seu comentário (colado no relatório).
3. Nenhum ficheiro `.dart` mudou.
4. `dart format`, `flutter analyze` (sem avisos) e `flutter test` passam (secção 4).
5. Este plano, o `ESTADO.md`, o `notas.md` e o `sincronizacao.md` estão atualizados (T4).
6. O relatório diz onde a contagem `precos` aparece na UI (T1).

### B · Revisão, migração e portão [x] (2026-12-06)
Portão confirmado pelo utilizador a 2026-12-06. Fase 26 concluída.
Em curso (2026-12-06): migração aplicada pelo utilizador e verificada (função nova, 0 grupos repetidos, 23 preços `talao` com `apagado_em` e `atualizado_em` novo, `grant` só a `authenticated` além dos papéis do sistema, advisors sem avisos novos); build web e APK release feitos. Falta a prova no telemóvel e a confirmação do portão.
Do revisor e do utilizador; o executor não entra aqui.
- O revisor revê o diff e volta a correr os três comandos da secção 4.
- O revisor conta os repetidos antes (esperado: 23 grupos, todos `talao`).
- O utilizador aplica a migração no SQL Editor. Colar como texto simples (`Set-Clipboard` + Ctrl+Shift+V).
- O revisor verifica, só com leituras:
  - `pg_get_functiondef` da `importar_lote` com o `not exists` novo;
  - 0 grupos repetidos ativos;
  - 23 registos a mais com `apagado_em` preenchido;
  - advisors sem avisos novos.
- O revisor faz o build web e o build do APK release.
- O utilizador instala o APK por cima, com `adb install -r` (nunca desinstalar primeiro), e confirma:
  1. elimina um talão, importa o mesmo PDF outra vez e vê na evolução do preço de um artigo desse talão um só ponto nessa data;
  2. uma importação normal de um talão novo continua a gravar os preços.
- O utilizador confirma o portão. Depois, o revisor:
  - atualiza o `ESTADO.md`;
  - faz o commit e o push.

## 4. Verificação (bloco A)
```
dart format --set-exit-if-changed lib test
flutter analyze
flutter test --reporter compact
```
Nunca comandos sobre o telemóvel nem SQL contra o projeto remoto. O `graphify update .` corre se `supabase/migrations/` mudou.

## 5. Relatório obrigatório
Escrever `docs/planning/fase-26-A-report.md` com:
0. o commit base (saída de `git rev-parse HEAD` e `git status --porcelain` antes de começar);
1. os ficheiros alterados e, se algum estiver fora da secção 2, porquê;
2. os comandos executados, com a **saída real** colada (as últimas linhas de cada um; não resumir com "passou"), incluindo o `diff` das duas versões da função;
3. os critérios de aceitação 1 a 6: cumprido ou não cumprido, um a um;
4. as limitações, dúvidas e desvios ao plano;
5. os bugs encontrados fora do âmbito (não corrigir, só registar).
