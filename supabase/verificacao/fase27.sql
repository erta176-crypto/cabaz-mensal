-- Fase 27 · verificação só de leitura (não altera nada).
-- Para a compra mais recente e para a mais recente com um artigo ao peso,
-- mostra, por linha, a base dos 6 meses anteriores (D1) e o estado (D3 a D5).
-- Nota: nos artigos à unidade com embalagens de tamanhos diferentes, a app
-- compara em €/kg ou €/L (D2) e este SQL compara por unidade; aí os dois podem
-- diferir.
with escolhidas as (
  (select c.id from public.compras c
    where c.apagado_em is null and not c.espera_talao
    order by c.data desc, c.criado_em desc limit 1)
  union
  (select c.id from public.compras c
    join public.linhas_compra l on l.compra_id = c.id
    join public.artigos a on a.id = l.artigo_id
    where c.apagado_em is null and not c.espera_talao and a.unidade = 'kg'
    order by c.data desc, c.criado_em desc limit 1)
),
base as (
  select c.data, lo.nome as loja, a.nome as artigo, a.unidade,
         l.preco_unit_cent as preco,
         (select count(*) from public.registos_preco r
           where r.apagado_em is null and r.artigo_id = l.artigo_id
             and r.data < c.data and r.data >= c.data - 183) as n,
         (select min(r.preco_cent) from public.registos_preco r
           where r.apagado_em is null and r.artigo_id = l.artigo_id
             and r.data < c.data and r.data >= c.data - 183) as minimo
  from escolhidas e
  join public.compras c on c.id = e.id
  join public.lojas lo on lo.id = c.loja_id
  join public.linhas_compra l on l.compra_id = c.id
  left join public.artigos a on a.id = l.artigo_id
)
select data, loja, artigo, unidade, preco, n, minimo,
  case
    when n < 2 or preco is null then 'sem base'
    when preco <= minimo then 'Bom preço'
    when preco * 100 <= minimo * 105 then 'Perto (+' || round((preco - minimo) * 100.0 / minimo) || ' %)'
    else 'Mais caro (+' || round((preco - minimo) * 100.0 / minimo) || ' %)'
  end as estado
from base
order by data desc, artigo;
