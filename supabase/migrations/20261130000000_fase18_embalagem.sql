-- Cabaz Mensal · Fase 18, bloco D · preço por kg ou litro
-- docs/planning/fase-18.md (F4, F5, Q7). Numa só transação: ou fica tudo, ou
-- nada.
--
-- registos_preco.texto: o texto do talão, que distingue embalagens de tamanhos
-- diferentes. Os registos 'talao' que já existem recebem-no das linhas de
-- compra (mesmo artigo, loja, data e preço unitário; com dois textos, o
-- primeiro por ordem alfabética). O trigger atualiza atualizado_em, por isso as
-- apps voltam a receber esses registos.
-- artigos.embalagens: tamanhos definidos à mão,
-- {"<loja_id>|<texto normalizado>": {"qtd": 1000, "medida": "g" ou "ml"}}.
-- As apps antigas continuam a funcionar: sem os campos no payload, conta como
-- hoje, e o upsert de artigos não toca em embalagens.
--
-- Como desfazer: voltar a correr importar_seed e importar_lote
-- (20261129000000_fase18_espera_talao.sql, só as duas funções). As colunas
-- podem ficar.

begin;

alter table public.registos_preco add column texto text;

alter table public.artigos
  add column embalagens jsonb not null default '{}'
  constraint artigos_embalagens_objeto check (jsonb_typeof(embalagens) = 'object');

update public.registos_preco r
set texto = x.texto
from (
  select lc.user_id, lc.artigo_id, c.loja_id, c.data, lc.preco_unit_cent,
         min(lc.texto_original) as texto
  from public.linhas_compra lc
  join public.compras c on c.id = lc.compra_id
  where lc.texto_original is not null
  group by lc.user_id, lc.artigo_id, c.loja_id, c.data, lc.preco_unit_cent
) x
where r.origem = 'talao'
  and r.texto is null
  and r.user_id = x.user_id
  and r.artigo_id = x.artigo_id
  and r.loja_id = x.loja_id
  and r.data = x.data
  and r.preco_cent = x.preco_unit_cent;

-- ---------------------------------------------------------------------------
-- RPC importar_seed (fase18c): grava embalagens (por omissão {}) e o texto
-- dos preços.
-- ---------------------------------------------------------------------------
create or replace function public.importar_seed(payload jsonb, substituir boolean default false)
returns jsonb
language plpgsql
security invoker
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
  ja_tem boolean;
begin
  if uid is null then
    raise exception 'SEM_SESSAO';
  end if;

  select exists (select 1 from public.lojas where user_id = uid)
      or exists (select 1 from public.artigos where user_id = uid)
      or exists (select 1 from public.compras where user_id = uid)
    into ja_tem;

  if ja_tem then
    if not substituir then
      raise exception 'JA_EXISTEM_DADOS';
    end if;
    perform public.apagar_todos_dados();
  end if;

  insert into public.lojas (id, slug, nome, cadeia, local, cor)
  select id, slug, nome, cadeia, local, cor
  from jsonb_to_recordset(payload -> 'lojas')
    as x(id uuid, slug text, nome text, cadeia text, local text, cor text);

  insert into public.categorias (id, nome, ordem)
  select id, nome, ordem
  from jsonb_to_recordset(payload -> 'categorias')
    as x(id uuid, nome text, ordem integer);

  insert into public.artigos (id, nome, categoria_id, unidade, ativo, ean, embalagens)
  select id, nome, categoria_id, unidade, coalesce(ativo, true), ean,
         coalesce(embalagens, '{}')
  from jsonb_to_recordset(payload -> 'artigos')
    as x(id uuid, nome text, categoria_id uuid, unidade text, ativo boolean, ean text,
         embalagens jsonb);

  insert into public.aliases (id, artigo_id, loja_id, texto_talao)
  select id, artigo_id, loja_id, texto_talao
  from jsonb_to_recordset(payload -> 'aliases')
    as x(id uuid, artigo_id uuid, loja_id uuid, texto_talao text);

  insert into public.compras (id, loja_id, local, data, total_cent, poupanca_cent, origem, ficheiro, rever,
                              espera_talao)
  select id, loja_id, local, data, total_cent, poupanca_cent, origem, ficheiro, rever,
         coalesce(espera_talao, false)
  from jsonb_to_recordset(payload -> 'compras')
    as x(id uuid, loja_id uuid, local text, data date, total_cent integer,
         poupanca_cent integer, origem text, ficheiro text, rever boolean, espera_talao boolean);

  insert into public.linhas_compra (id, compra_id, artigo_id, texto_original, quantidade, peso_g,
                                    preco_unit_cent, bruto_cent, desconto_cent, pago_cent)
  select id, compra_id, artigo_id, texto_original, quantidade, peso_g,
         preco_unit_cent, bruto_cent, desconto_cent, pago_cent
  from jsonb_to_recordset(payload -> 'linhas_compra')
    as x(id uuid, compra_id uuid, artigo_id uuid, texto_original text, quantidade integer,
         peso_g integer, preco_unit_cent integer, bruto_cent integer, desconto_cent integer,
         pago_cent integer);

  insert into public.registos_preco (id, artigo_id, loja_id, data, preco_cent, origem, texto)
  select id, artigo_id, loja_id, data, preco_cent, origem, texto
  from jsonb_to_recordset(payload -> 'registos_preco')
    as x(id uuid, artigo_id uuid, loja_id uuid, data date, preco_cent integer, origem text,
         texto text);

  insert into public.itens_lista (id, loja_id, artigo_id, qtd_padrao, incluido)
  select id, loja_id, artigo_id, qtd_padrao, incluido
  from jsonb_to_recordset(payload -> 'itens_lista')
    as x(id uuid, loja_id uuid, artigo_id uuid, qtd_padrao numeric, incluido boolean);

  return jsonb_build_object(
    'lojas', (select count(*) from public.lojas where user_id = uid),
    'categorias', (select count(*) from public.categorias where user_id = uid),
    'artigos', (select count(*) from public.artigos where user_id = uid),
    'aliases', (select count(*) from public.aliases where user_id = uid),
    'compras', (select count(*) from public.compras where user_id = uid),
    'linhas_compra', (select count(*) from public.linhas_compra where user_id = uid),
    'registos_preco', (select count(*) from public.registos_preco where user_id = uid),
    'itens_lista', (select count(*) from public.itens_lista where user_id = uid),
    'compras_rever', (select count(*) from public.compras where user_id = uid and rever),
    'total_cent', (select coalesce(sum(total_cent), 0) from public.compras where user_id = uid)
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- RPC importar_lote (fase18c): grava o texto dos preços. O upsert de artigos
-- não mexe em embalagens.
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

  insert into public.registos_preco (id, artigo_id, loja_id, data, preco_cent, origem, texto)
  select id, artigo_id, loja_id, data, preco_cent, origem, texto
  from jsonb_to_recordset(coalesce(payload -> 'precos', '[]'))
    as x(id uuid, artigo_id uuid, loja_id uuid, data date, preco_cent integer, origem text,
         texto text)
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

commit;
