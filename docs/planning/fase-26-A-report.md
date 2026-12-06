# Fase 26 · bloco A · relatório

Feito pelo revisor (Claude Opus), a pedido do utilizador ("aplica desta vez tu"), em vez do Kilo Code. Plano aprovado a 2026-12-06 com A em Q1 e A em Q2.

## 0. Commit base
```
$ git rev-parse HEAD
c9e1dfb392c668f381cbc3f659442cc1eb1d1eb2
$ git status --porcelain
(vazio)
```

## 1. Ficheiros alterados
- `supabase/migrations/20261204000000_fase26_precos_sem_repetir.sql` (novo).
- `docs/planning/fase-26.md`, `docs/ESTADO.md`, `docs/planning/notas.md`, `docs/architecture/sincronizacao.md` (T4).
- Nenhum ficheiro `.dart`. Nenhum ficheiro fora da secção 2.

## 2. Comandos e saída real

### T1 · onde aparece a contagem `precos`
- `graphify explain "lib/data/supabase/supabase_repositorios.dart::importarLote"`: um só nó, definido em `supabase_repositorios.dart` L218.
- `importar_exportar_page.dart` L416–419 (talões) guarda o mapa em `contagens`, mas só lê `contagens['substituidas']`. L585–587 (CSV/XLSX) ignora o resultado e mostra `previa.aImportar`.
- **Conclusão:** a contagem `precos` não aparece na UI. A cache recebe os preços pelo `recarregarTudo` (não grava o payload localmente), por isso também não fica com repetidos.

### T3 · diff da função (antiga: fase18_embalagem L144–266; nova: migração da Fase 26)
```
61a62,63
>   -- Um preço igual a um que já existe (mesmo artigo, loja, data, valor e
>   -- origem) não entra outra vez: reimportar um talão eliminado não o repete (Fase 26).
63c65,66
<   select id, artigo_id, loja_id, data, preco_cent, origem, texto
---
>   select distinct on (x.artigo_id, x.loja_id, x.data, x.preco_cent, x.origem)
>          x.id, x.artigo_id, x.loja_id, x.data, x.preco_cent, x.origem, x.texto
66a70,80
>   where not exists (
>     select 1
>     from public.registos_preco r
>     where r.user_id = uid
>       and r.artigo_id = x.artigo_id
>       and r.loja_id = x.loja_id
>       and r.data = x.data
>       and r.preco_cent = x.preco_cent
>       and r.origem = x.origem
>       and r.apagado_em is null)
>   order by x.artigo_id, x.loja_id, x.data, x.preco_cent, x.origem, x.id
```
Só muda o `insert into public.registos_preco` e o seu comentário. A assinatura, o `security invoker` e o `set search_path = ''` ficam. Os `grant`/`revoke` estão na `20261018000000_fase1b.sql` (L126–127) e o `create or replace` mantém-nos, por isso não se repetem (nenhuma versão posterior os repete).

### Leitura no servidor antes da migração (só `select`)
```
grupos: 23 | a_mais: 23 | grupos_textos_diferentes: 0 | origens: talao | total: 2215 | ativos: 2213
```
Nenhum grupo repetido tem textos diferentes: a limpeza não perde o tamanho de nenhuma embalagem.

### Validação
```
$ dart format --set-exit-if-changed lib test
Formatted 174 files (0 changed) in 1.22 seconds.
format exit: 0

$ flutter analyze
No issues found! (ran in 161.1s)

$ flutter test --reporter compact
02:19 +807 ~1: 1 skipped test.
02:19 +807 ~1: All other tests passed!

$ graphify update .
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated.
```

## 3. Critérios de aceitação
1. Migração com `begin;`/`commit;`, função completa e `update` da limpeza: **cumprido**.
2. Diff só no `insert` dos preços e no comentário: **cumprido** (acima).
3. Nenhum `.dart` mudou: **cumprido**.
4. `dart format`, `flutter analyze` e `flutter test` passam: **cumprido**.
5. Plano, `ESTADO.md`, `notas.md` e `sincronizacao.md` atualizados: **cumprido**.
6. Onde aparece a contagem `precos`: **cumprido** (não aparece; T1).

## 4. Limitações, dúvidas e desvios
- Desvio de papel: o bloco foi feito pelo revisor, a pedido do utilizador. A migração **não** foi aplicada (Segurança; decisão 0002).
- O total no servidor passou de 2207 (leitura de 2026-12-01) para 2215; os 23 grupos repetidos são os mesmos números do plano.
- Limitação aceite no plano: dois preços do mesmo artigo, loja, data e valor, mas com textos (embalagens) diferentes, passam a contar como um só. Hoje não há nenhum caso destes.

## 5. Bugs fora do âmbito
Nenhum encontrado.
