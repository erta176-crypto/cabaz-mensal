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