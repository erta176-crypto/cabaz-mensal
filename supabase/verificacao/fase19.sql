-- Cabaz Mensal · Fase 19, bloco A · verificação (só leitura; não altera dados)
-- Correr no SQL Editor, depois de aplicar a migração
-- 20261201000000_fase19_sugestao_lista.sql.
--
-- Substituir '<USER_ID>' (na consulta a e na c) pelo id do utilizador na app
-- (o mesmo que auth.uid() devolve). Nunca guardar o id real no repositório.
--
-- A compra da Lista de 23/10/2026 (Lidl, 3,38 €) tem de estar eliminada no
-- Histórico antes de correr isto; senão a Banana dá 1,966 kg e a contagem dá 42.

-- ---------------------------------------------------------------------------
-- a) Consulta manual, sem chamar a função: mesmos filtros (dias 20 a 27,
--    últimos 4 meses completos, sem compras eliminadas nem à espera do talão,
--    artigos eliminados fora). p_hoje = 2026-11-29 dá a janela
--    2026-08-01..2026-11-30.
--    Esperado:
--      Leite meio-gordo 1 L        un  3 meses  4,5
--      Pão de forma 14 cereais     un  4 meses  2,25
--      Banana                      kg  3 meses  1,641
--      Ananás em pedaços em sumo   un  2 meses  0,5
--    A loja tem de ser a mesma que a função devolve; o plano não fixa o nome.
-- ---------------------------------------------------------------------------
with params as (
  select date '2026-11-29' as hoje, 20 as dia_ini, 27 as dia_fim, 4 as meses
),
limites as (
  select
    (date_trunc('month', (p.hoje - p.dia_fim)::timestamp)
      - make_interval(months => p.meses - 1))::date as de,
    (date_trunc('month', (p.hoje - p.dia_fim)::timestamp)
      + interval '1 month' - interval '1 day')::date as ate,
    p.dia_ini, p.dia_fim, p.meses
  from params p
),
janela as (
  select c.id, c.loja_id, c.data, date_trunc('month', c.data::timestamp)::date as mes
  from public.compras c, limites l
  where c.user_id = '<USER_ID>'
    and c.apagado_em is null
    and c.espera_talao = false
    and c.data between l.de and l.ate
    and extract(day from c.data) between l.dia_ini and l.dia_fim
),
qtds as (
  select lc.artigo_id, j.mes, j.loja_id, j.id as compra_id, j.data,
         case when a.unidade = 'kg' then coalesce(lc.peso_g, 0) / 1000.0
              else coalesce(lc.quantidade, 0)::numeric end as qtd
  from janela j
  join public.linhas_compra lc on lc.compra_id = j.id
  join public.artigos a on a.id = lc.artigo_id
  where a.apagado_em is null
    and a.nome in ('Leite meio-gordo 1 L', 'Pão de forma 14 cereais',
                   'Banana', 'Ananás em pedaços em sumo')
),
medias as (
  select q.artigo_id, count(distinct q.mes)::integer as meses,
         sum(q.qtd) / (select meses from limites) as media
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
select a.nome as artigo, a.unidade, m.meses, m.media, lo.nome as loja
from medias m
join lojas_por_artigo l on l.artigo_id = m.artigo_id and l.n = 1
join public.artigos a on a.id = m.artigo_id
join public.lojas lo on lo.id = l.loja_id
order by a.nome;

-- ---------------------------------------------------------------------------
-- b) Limites da janela, com a expressão da função (p_dia_fim = 27 e
--    p_meses = 4). Esperado:
--      2026-11-27 → de 2026-07-01 a 2026-10-31
--      2026-11-28 → de 2026-08-01 a 2026-11-30
--      2026-12-01 → de 2026-08-01 a 2026-11-30
-- ---------------------------------------------------------------------------
with hoje(p_hoje) as (
  values (date '2026-11-27'), (date '2026-11-28'), (date '2026-12-01')
)
select p_hoje,
       (date_trunc('month', (p_hoje - 27)::timestamp)
         - make_interval(months => 4 - 1))::date as de,
       (date_trunc('month', (p_hoje - 27)::timestamp)
         + interval '1 month' - interval '1 day')::date as ate
from hoje
order by p_hoje;

-- ---------------------------------------------------------------------------
-- c) Contagem total de artigos sugeridos com p_hoje = 2026-11-29.
--    Mesma lógica da função (artigos com 2 ou mais meses e uma loja ativa e
--    não eliminada). Esperado: 41.
-- ---------------------------------------------------------------------------
with params as (
  select date '2026-11-29' as hoje, 20 as dia_ini, 27 as dia_fim, 4 as meses
),
limites as (
  select
    (date_trunc('month', (p.hoje - p.dia_fim)::timestamp)
      - make_interval(months => p.meses - 1))::date as de,
    (date_trunc('month', (p.hoje - p.dia_fim)::timestamp)
      + interval '1 month' - interval '1 day')::date as ate,
    p.dia_ini, p.dia_fim, p.meses
  from params p
),
janela as (
  select c.id, c.loja_id, c.data, date_trunc('month', c.data::timestamp)::date as mes
  from public.compras c, limites l
  where c.user_id = '<USER_ID>'
    and c.apagado_em is null
    and c.espera_talao = false
    and c.data between l.de and l.ate
    and extract(day from c.data) between l.dia_ini and l.dia_fim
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
  select q.artigo_id, count(distinct q.mes)::integer as meses,
         sum(q.qtd) / (select meses from limites) as media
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
select count(*) as artigos_sugeridos
from medias m
join lojas_por_artigo l on l.artigo_id = m.artigo_id and l.n = 1;