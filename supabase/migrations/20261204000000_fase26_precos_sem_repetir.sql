-- Cabaz Mensal · Fase 26, bloco A · reimportar um talão não repete os preços
-- docs/planning/fase-26.md (Q1: A, Q2: A). Numa só transação: ou fica tudo, ou
-- nada.
--
-- importar_lote: um preço igual a um preço ativo que já existe (mesmo
-- utilizador, artigo, loja, data, valor e origem) não entra outra vez, nem
-- entra duas vezes no mesmo lote. O resto da função não muda.
-- Limpeza: os preços ativos repetidos que já existem ficam eliminados
-- (apagado_em), menos o mais antigo de cada grupo. O trigger atualiza
-- atualizado_em, por isso as apps recebem a alteração pela sincronização.
--
-- Como desfazer: voltar a correr importar_lote de
-- 20261130000000_fase18_embalagem.sql. A limpeza desfaz-se com
-- apagado_em = null nas linhas eliminadas por esta migração.

begin;

-- ---------------------------------------------------------------------------
-- RPC importar_lote (fase26): sem preços repetidos.
-- ---------------------------------------------------------------------------
create or replace function public.importar_lote(payload jsonb)
returns jsonb
language plpgsql
security invoker
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
  n_categorias integer;
  n_artigos integer;
  n_precos integer;
  n_compras integer;
  n_linhas integer;
  n_itens integer;
  n_substituidas integer;
begin
  if uid is null then
    raise exception 'SEM_SESSAO';
  end if;

  insert into public.categorias (id, nome, ordem)
  select id, nome, ordem
  from jsonb_to_recordset(coalesce(payload -> 'categorias', '[]'))
    as x(id uuid, nome text, ordem integer)
  on conflict (id) do update
    set nome = excluded.nome, ordem = excluded.ordem, apagado_em = null;
  get diagnostics n_categorias = row_count;

  insert into public.artigos (id, nome, categoria_id, unidade, ativo, ean)
  select id, nome, categoria_id, unidade, coalesce(ativo, true), ean
  from jsonb_to_recordset(coalesce(payload -> 'artigos', '[]'))
    as x(id uuid, nome text, categoria_id uuid, unidade text, ativo boolean, ean text)
  on conflict (id) do update
    set nome = excluded.nome,
        categoria_id = excluded.categoria_id,
        unidade = excluded.unidade,
        ativo = excluded.ativo,
        ean = coalesce(excluded.ean, public.artigos.ean),
        apagado_em = null;
  get diagnostics n_artigos = row_count;

  insert into public.compras (id, loja_id, local, data, total_cent, poupanca_cent, origem, ficheiro, rever)
  select id, loja_id, local, data, total_cent, coalesce(poupanca_cent, 0), 'importacao', ficheiro,
         coalesce(rever, false)
  from jsonb_to_recordset(coalesce(payload -> 'compras', '[]'))
    as x(id uuid, loja_id uuid, local text, data date, total_cent integer,
         poupanca_cent integer, ficheiro text, rever boolean)
  on conflict (id) do nothing;
  get diagnostics n_compras = row_count;

  insert into public.linhas_compra (id, compra_id, artigo_id, texto_original, quantidade, peso_g,
                                    preco_unit_cent, bruto_cent, desconto_cent, pago_cent)
  select id, compra_id, artigo_id, texto_original, quantidade, peso_g,
         preco_unit_cent, bruto_cent, coalesce(desconto_cent, 0), pago_cent
  from jsonb_to_recordset(coalesce(payload -> 'linhas', '[]'))
    as x(id uuid, compra_id uuid, artigo_id uuid, texto_original text, quantidade integer,
         peso_g integer, preco_unit_cent integer, bruto_cent integer, desconto_cent integer,
         pago_cent integer)
  on conflict (id) do nothing;
  get diagnostics n_linhas = row_count;

  -- Um preço igual a um que já existe (mesmo artigo, loja, data, valor e
  -- origem) não entra outra vez: reimportar um talão eliminado não o repete (Fase 26).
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
  get diagnostics n_precos = row_count;

  insert into public.itens_lista (loja_id, artigo_id, qtd_padrao, qtd, incluido, comprado)
  select loja_id, artigo_id, qtd_padrao, coalesce(qtd, qtd_padrao), coalesce(incluido, true),
         coalesce(comprado, false)
  from jsonb_to_recordset(coalesce(payload -> 'itens', '[]'))
    as x(loja_id uuid, artigo_id uuid, qtd_padrao numeric, qtd numeric, incluido boolean,
         comprado boolean)
  on conflict (user_id, loja_id, artigo_id) do update
    set qtd_padrao = excluded.qtd_padrao,
        qtd = excluded.qtd,
        incluido = excluded.incluido,
        comprado = excluded.comprado,
        apagado_em = null;
  get diagnostics n_itens = row_count;

  -- Compras da Lista que os talões deste lote substituem: ficam eliminadas,
  -- e com elas os preços 'lista' da mesma loja e data dos seus artigos.
  with substituidas as (
    update public.compras c
    set apagado_em = now()
    where c.user_id = uid
      and c.origem = 'lista'
      and c.apagado_em is null
      and c.id in (
        select v::uuid
        from jsonb_array_elements_text(coalesce(payload -> 'substitui', '[]')) as s(v))
    returning c.id, c.loja_id, c.data
  ),
  precos_lista as (
    update public.registos_preco r
    set apagado_em = now()
    where r.user_id = uid
      and r.origem = 'lista'
      and r.apagado_em is null
      and exists (
        select 1
        from substituidas s
        join public.linhas_compra lc on lc.compra_id = s.id
        where s.loja_id = r.loja_id
          and s.data = r.data
          and lc.artigo_id = r.artigo_id)
  )
  select count(*) into n_substituidas from substituidas;

  return jsonb_build_object(
    'categorias', n_categorias,
    'artigos', n_artigos,
    'precos', n_precos,
    'compras', n_compras,
    'linhas', n_linhas,
    'itens', n_itens,
    'substituidas', n_substituidas
  );
end;
$$;

-- Limpeza: elimina os preços ativos repetidos e fica com o mais antigo de cada grupo.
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

commit;
