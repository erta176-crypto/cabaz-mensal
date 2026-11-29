-- Cabaz Mensal · Fase 18, bloco C · verificação (só leitura; não altera dados)
-- Compara o que a app lê com uma contagem direta nas tabelas, sem as compras
-- eliminadas (apagado_em) e sem as que esperam pelo talão (espera_talao):
--   - painel: total e n.º de compras ("este mês" e "tudo", sem e com loja);
--   - historico_compras: n.º e soma das que contam e, à parte, das que estão
--     à espera (aparecem no Histórico);
--   - resumo_por_loja: n.º e total por loja.
-- A coluna "diferentes" tem de ser 0. As últimas linhas só contam: compras à
-- espera (0 logo depois da migração), compras 'lista' eliminadas e preços
-- 'lista' (ativos e eliminados).
-- Correr também fase14.sql (artigos_do_painel bate com o painel).
-- Corre com a sessão do utilizador das compras (um só utilizador).
begin;

select set_config(
  'request.jwt.claims',
  json_build_object(
    'sub', (select user_id from public.compras limit 1),
    'role', 'authenticated'
  )::text,
  true
);

with periodos(periodo, de, ate) as (
  values
    ('este mês',
     date_trunc('month', current_date)::date,
     (date_trunc('month', current_date) + interval '1 month - 1 day')::date),
    ('tudo', date '2000-01-01', current_date + 1)
),
filtros as (
  select p.periodo, p.de, p.ate, null::uuid as loja from periodos p
  union all
  select p.periodo, p.de, p.ate, l.id
  from periodos p, public.lojas l
  where l.user_id = auth.uid()
),
direto as (
  select f.periodo, f.loja,
         count(c.id) filter (where not c.espera_talao) as n,
         coalesce(sum(c.total_cent) filter (where not c.espera_talao), 0) as t,
         count(c.id) filter (where c.espera_talao) as n_espera,
         coalesce(sum(c.total_cent) filter (where c.espera_talao), 0) as t_espera
  from filtros f
  left join public.compras c
    on c.user_id = auth.uid()
   and c.apagado_em is null
   and c.data between f.de and f.ate
   and (f.loja is null or c.loja_id = f.loja)
  group by f.periodo, f.loja
),
pn as (
  select f.periodo, f.loja, public.painel(f.de, f.ate, f.loja) as j
  from filtros f
),
hist as (
  select f.periodo, f.loja,
         count(h.id) filter (where not h.espera_talao) as n,
         coalesce(sum(h.total_cent) filter (where not h.espera_talao), 0) as t,
         count(h.id) filter (where h.espera_talao) as n_espera,
         coalesce(sum(h.total_cent) filter (where h.espera_talao), 0) as t_espera
  from filtros f
  left join lateral public.historico_compras(f.de, f.ate, f.loja) h on true
  group by f.periodo, f.loja
),
resumo_direto as (
  select l.id as loja_id,
         count(c.id) as n,
         coalesce(sum(c.total_cent), 0) as t
  from public.lojas l
  left join public.compras c on c.loja_id = l.id and c.apagado_em is null
   and not c.espera_talao
  where l.apagado_em is null and l.user_id = auth.uid()
  group by l.id
)
select 'painel' as leitura,
       count(*) as filtros,
       count(*) filter (
         where (pn.j->>'total_cent')::bigint <> d.t
            or (pn.j->>'n_compras')::bigint <> d.n
       ) as diferentes
from pn
join direto d on d.periodo = pn.periodo and d.loja is not distinct from pn.loja
union all
select 'historico_compras', count(*),
       count(*) filter (where h.t <> d.t or h.n <> d.n)
from hist h
join direto d on d.periodo = h.periodo and d.loja is not distinct from h.loja
union all
select 'historico_compras (à espera)', count(*),
       count(*) filter (where h.t_espera <> d.t_espera or h.n_espera <> d.n_espera)
from hist h
join direto d on d.periodo = h.periodo and d.loja is not distinct from h.loja
union all
select 'resumo_por_loja', count(*),
       count(*) filter (where r.total_cent <> rd.t or r.n_compras <> rd.n)
from public.resumo_por_loja r
join resumo_direto rd on rd.loja_id = r.loja_id
union all
select 'compras à espera do talão',
       (select count(*) from public.compras
        where user_id = auth.uid() and apagado_em is null and espera_talao),
       null
union all
select 'compras lista eliminadas',
       (select count(*) from public.compras
        where user_id = auth.uid() and origem = 'lista' and apagado_em is not null),
       null
union all
select 'preços lista ativos',
       (select count(*) from public.registos_preco
        where user_id = auth.uid() and origem = 'lista' and apagado_em is null),
       null
union all
select 'preços lista eliminados',
       (select count(*) from public.registos_preco
        where user_id = auth.uid() and origem = 'lista' and apagado_em is not null),
       null;

rollback;
