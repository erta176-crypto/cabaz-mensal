-- Cabaz Mensal · Fase 18, bloco D · verificação (só leitura; não altera dados)
-- Depois da migração:
--   - "talao sem texto, com linha": tem de ser 0 (o preenchimento apanhou todos
--     os registos que têm uma linha com o mesmo artigo, loja, data e preço);
--   - "talao com texto que não é o esperado": 0 (com dois textos, fica o
--     primeiro por ordem alfabética);
--   - "talao sem texto, sem linha": só conta (não há de onde o tirar);
--   - "talao com texto" e "talao com dois textos": só contam;
--   - "artigos com embalagens": 0 logo depois da migração.
-- Correr no SQL Editor (um só utilizador).
begin;

with linhas as (
  select lc.user_id, lc.artigo_id, c.loja_id, c.data, lc.preco_unit_cent,
         min(lc.texto_original) as texto,
         count(distinct lc.texto_original) as n
  from public.linhas_compra lc
  join public.compras c on c.id = lc.compra_id
  where lc.texto_original is not null
  group by lc.user_id, lc.artigo_id, c.loja_id, c.data, lc.preco_unit_cent
),
talao as (
  select r.texto, l.texto as esperado, l.n
  from public.registos_preco r
  left join linhas l
    on l.user_id = r.user_id
   and l.artigo_id = r.artigo_id
   and l.loja_id = r.loja_id
   and l.data = r.data
   and l.preco_unit_cent = r.preco_cent
  where r.origem = 'talao'
)
select 'talao sem texto, com linha' as leitura,
       count(*) filter (where texto is null and esperado is not null) as n
from talao
union all
select 'talao com texto que não é o esperado',
       count(*) filter (where texto <> esperado)
from talao
union all
select 'talao sem texto, sem linha',
       count(*) filter (where texto is null and esperado is null)
from talao
union all
select 'talao com texto', count(*) filter (where texto is not null)
from talao
union all
select 'talao com dois textos', count(*) filter (where n > 1)
from talao
union all
select 'artigos com embalagens', count(*)
from public.artigos
where embalagens <> '{}';

rollback;
