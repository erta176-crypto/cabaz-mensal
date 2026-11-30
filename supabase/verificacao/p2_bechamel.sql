-- Cabaz Mensal · P2, bloco 0 · corrigir a linha "3 X 0,89" do talão de
-- 22/11/2026 do Pingo Doce.
--
-- O leitor antigo só aceitava a quantidade com 3 casas decimais, por isso
-- gravou "BECHAMEL PD 200ML 3 X 0,89 2,67" como 1 unidade a 2,67 €. O valor
-- da linha não muda (2,67 €): passam a ser 3 unidades a 0,89 €, e os dois
-- registos de preço (o talão foi importado 2 vezes, uma das compras está
-- eliminada) passam a 0,89 €.
--
-- Correr no SQL Editor (um só utilizador). Identifica pela loja, pela data e
-- pelo texto; nunca por ids. Pode correr-se mais de uma vez: os updates só
-- tocam nas linhas que ainda têm quantidade 1 e preço unitário 2,67 €.

begin;

-- 1. Antes: linhas de compra.
select 'linhas_compra' as origem,
       c.data,
       l.slug,
       lc.texto_original,
       lc.quantidade,
       lc.peso_g,
       lc.preco_unit_cent,
       lc.bruto_cent,
       lc.pago_cent,
       c.apagado_em is not null as compra_eliminada
from public.linhas_compra lc
join public.compras c on c.id = lc.compra_id
join public.lojas l on l.id = c.loja_id
where l.slug = 'pingo-doce'
  and c.data = date '2026-11-22'
  and lc.texto_original = 'BECHAMEL PD 200ML 3 X 0,89'
order by c.apagado_em nulls first, lc.id;

-- 1. Antes: registos de preço.
select 'registos_preco' as origem,
       r.data,
       l.slug,
       r.texto,
       r.origem,
       r.preco_cent
from public.registos_preco r
join public.lojas l on l.id = r.loja_id
where l.slug = 'pingo-doce'
  and r.data = date '2026-11-22'
  and r.texto = 'BECHAMEL PD 200ML 3 X 0,89'
order by r.id;

-- 2. Linhas de compra: 1 unidade a 2,67 € → 3 unidades a 0,89 €.
--    bruto_cent e pago_cent mantêm-se (2,67 €); peso_g continua null.
update public.linhas_compra lc
set quantidade = 3,
    preco_unit_cent = 89
from public.compras c
join public.lojas l on l.id = c.loja_id
where lc.compra_id = c.id
  and l.slug = 'pingo-doce'
  and c.data = date '2026-11-22'
  and lc.texto_original = 'BECHAMEL PD 200ML 3 X 0,89'
  and lc.quantidade = 1
  and lc.preco_unit_cent = 267;

-- 3. Registos de preço: 2,67 € → 0,89 €.
update public.registos_preco r
set preco_cent = 89
from public.lojas l
where r.loja_id = l.id
  and l.slug = 'pingo-doce'
  and r.data = date '2026-11-22'
  and r.texto = 'BECHAMEL PD 200ML 3 X 0,89'
  and r.preco_cent = 267;

-- 4. Depois: as mesmas leituras do passo 1.
select 'linhas_compra' as origem,
       c.data,
       l.slug,
       lc.texto_original,
       lc.quantidade,
       lc.peso_g,
       lc.preco_unit_cent,
       lc.bruto_cent,
       lc.pago_cent,
       c.apagado_em is not null as compra_eliminada
from public.linhas_compra lc
join public.compras c on c.id = lc.compra_id
join public.lojas l on l.id = c.loja_id
where l.slug = 'pingo-doce'
  and c.data = date '2026-11-22'
  and lc.texto_original = 'BECHAMEL PD 200ML 3 X 0,89'
order by c.apagado_em nulls first, lc.id;

select 'registos_preco' as origem,
       r.data,
       l.slug,
       r.texto,
       r.origem,
       r.preco_cent
from public.registos_preco r
join public.lojas l on l.id = r.loja_id
where l.slug = 'pingo-doce'
  and r.data = date '2026-11-22'
  and r.texto = 'BECHAMEL PD 200ML 3 X 0,89'
order by r.id;

commit;
