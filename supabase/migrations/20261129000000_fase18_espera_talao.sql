-- Cabaz Mensal · Fase 18, bloco C · compra concluída sem talão
-- docs/planning/fase-18.md (F3, F4, Q3 a Q6). Numa só transação: ou fica
-- tudo, ou nada. Nenhuma linha existente muda (a coluna nasce a false).
--
-- compras.espera_talao: compra da Lista à espera do talão. Não entra no painel,
-- no detalhe do painel nem no resumo por loja; aparece no histórico.
-- As apps antigas continuam a funcionar: sem o campo no payload, conta como
-- hoje.
--
-- Como desfazer: voltar a correr concluir_compra (20261015120000_fase1a.sql,
-- só a função), painel, historico_compras (antes: drop function
-- public.historico_compras(date, date, uuid, uuid[], text); depois repetir o
-- revoke e o grant de 20261026000000_fase2.sql), artigos_do_painel e a vista
-- resumo_por_loja (20261126000000_fase15_eliminar_compra.sql, sem o
-- "alter table") e importar_seed e importar_lote (20261025000000_p0_ean.sql,
-- só as funções). A coluna pode ficar; as compras à espera voltam a contar.

begin;

alter table public.compras add column espera_talao boolean not null default false;

-- ---------------------------------------------------------------------------
-- RPC concluir_compra (fase1a): grava espera_talao (por omissão false) e os
-- preços com origem 'lista' (antes 'manual').
-- ---------------------------------------------------------------------------
create or replace function public.concluir_compra(payload jsonb)
returns jsonb
language plpgsql
security invoker
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
  c jsonb := payload -> 'compra';
  nova uuid;
begin
  if uid is null then
    raise exception 'SEM_SESSAO';
  end if;

  insert into public.compras (id, loja_id, local, data, total_cent, poupanca_cent, origem, rever,
                              espera_talao)
  values (
    (c ->> 'id')::uuid,
    (c ->> 'loja_id')::uuid,
    c ->> 'local',
    (c ->> 'data')::date,
    (c ->> 'total_cent')::integer,
    coalesce((c ->> 'poupanca_cent')::integer, 0),
    'lista',
    coalesce((c ->> 'rever')::boolean, false),
    coalesce((c ->> 'espera_talao')::boolean, false)
  )
  on conflict (id) do nothing
  returning id into nova;

  -- Pedido repetido (ex.: a resposta perdeu-se sem rede): nada a fazer.
  if nova is null then
    return jsonb_build_object('compra_id', c ->> 'id', 'repetida', true);
  end if;

  insert into public.linhas_compra (id, compra_id, artigo_id, texto_original, quantidade, peso_g,
                                    preco_unit_cent, bruto_cent, desconto_cent, pago_cent)
  select id, nova, artigo_id, texto_original, quantidade, peso_g,
         preco_unit_cent, bruto_cent, coalesce(desconto_cent, 0), pago_cent
  from jsonb_to_recordset(payload -> 'linhas')
    as x(id uuid, artigo_id uuid, texto_original text, quantidade integer, peso_g integer,
         preco_unit_cent integer, bruto_cent integer, desconto_cent integer, pago_cent integer)
  on conflict (id) do nothing;

  insert into public.registos_preco (id, artigo_id, loja_id, data, preco_cent, origem)
  select id, artigo_id, loja_id, data, preco_cent, 'lista'
  from jsonb_to_recordset(payload -> 'precos')
    as x(id uuid, artigo_id uuid, loja_id uuid, data date, preco_cent integer)
  on conflict (id) do nothing;

  update public.itens_lista i
  set comprado = false, qtd = i.qtd_padrao
  from jsonb_to_recordset(payload -> 'itens') as x(loja_id uuid, artigo_id uuid)
  where i.user_id = uid and i.loja_id = x.loja_id and i.artigo_id = x.artigo_id;

  return jsonb_build_object('compra_id', nova, 'repetida', false);
end;
$$;

-- ---------------------------------------------------------------------------
-- RPC painel (fase15) sem as compras à espera de talão.
-- ---------------------------------------------------------------------------
create or replace function public.painel(p_de date, p_ate date, p_loja uuid default null)
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  with c as (
    select id, loja_id, data, total_cent, poupanca_cent
    from public.compras
    where user_id = auth.uid()
      and data between p_de and p_ate
      and (p_loja is null or loja_id = p_loja)
      and apagado_em is null
      and not espera_talao
  ),
  l as (
    select lc.artigo_id, lc.pago_cent, a.categoria_id
    from public.linhas_compra lc
    join c on c.id = lc.compra_id
    left join public.artigos a on a.id = lc.artigo_id
  )
  select jsonb_build_object(
    'total_cent', (select coalesce(sum(total_cent), 0) from c),
    'n_compras', (select count(*) from c),
    'poupanca_cent', (select coalesce(sum(poupanca_cent), 0) from c),
    'por_mes', coalesce((
      select jsonb_agg(jsonb_build_object('mes', to_char(m, 'YYYY-MM'), 'total_cent', t, 'n_compras', n) order by m)
      from (select date_trunc('month', data)::date as m, sum(total_cent) as t, count(*) as n
            from c group by 1) x), '[]'::jsonb),
    'por_loja', coalesce((
      select jsonb_agg(jsonb_build_object('loja_id', loja_id, 'total_cent', t, 'n_compras', n) order by t desc)
      from (select loja_id, sum(total_cent) as t, count(*) as n from c group by 1) x), '[]'::jsonb),
    'por_categoria', coalesce((
      select jsonb_agg(jsonb_build_object('categoria_id', categoria_id, 'total_cent', t) order by t desc)
      from (select categoria_id, sum(pago_cent) as t from l group by 1) x), '[]'::jsonb),
    'artigos', coalesce((
      select jsonb_agg(jsonb_build_object('artigo_id', artigo_id, 'total_cent', t, 'n_linhas', n) order by t desc)
      from (select artigo_id, sum(pago_cent) as t, count(*) as n
            from l where artigo_id is not null
            group by 1 order by 2 desc limit 10) x), '[]'::jsonb)
  );
$$;

-- ---------------------------------------------------------------------------
-- RPC historico_compras (fase15): devolve também espera_talao. O tipo de
-- retorno muda, por isso é drop e create.
-- ---------------------------------------------------------------------------
drop function public.historico_compras(date, date, uuid, uuid[], text);

create function public.historico_compras(
  p_de date,
  p_ate date,
  p_loja uuid default null,
  p_artigos uuid[] default null,
  p_texto text default null
)
returns table (
  id uuid, loja_id uuid, data date, local text, total_cent integer,
  poupanca_cent integer, origem text, rever boolean, n_linhas integer, espera_talao boolean
)
language sql
stable
security invoker
set search_path = ''
as $$
  select c.id, c.loja_id, c.data, c.local, c.total_cent, c.poupanca_cent, c.origem, c.rever,
         (select count(*)::integer from public.linhas_compra lc where lc.compra_id = c.id),
         c.espera_talao
  from public.compras c
  where c.user_id = auth.uid()
    and c.data between p_de and p_ate
    and (p_loja is null or c.loja_id = p_loja)
    and c.apagado_em is null
    and (
      (p_artigos is null and p_texto is null)
      or exists (
        select 1 from public.linhas_compra lc
        where lc.compra_id = c.id
          and (lc.artigo_id = any (coalesce(p_artigos, '{}'))
               or (p_texto is not null and strpos(lower(coalesce(lc.texto_original, '')), lower(p_texto)) > 0))
      )
    )
  order by c.data desc, c.criado_em desc;
$$;

revoke execute on function public.historico_compras(date, date, uuid, uuid[], text) from public, anon;
grant execute on function public.historico_compras(date, date, uuid, uuid[], text) to authenticated;

-- ---------------------------------------------------------------------------
-- RPC artigos_do_painel (fase15) sem as compras à espera de talão.
-- ---------------------------------------------------------------------------
create or replace function public.artigos_do_painel(
  p_de date,
  p_ate date,
  p_loja uuid default null,
  p_categorias uuid[] default null,
  p_sem_categoria boolean default false
)
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  with c as (
    select id, total_cent
    from public.compras
    where user_id = auth.uid()
      and data between p_de and p_ate
      and (p_loja is null or loja_id = p_loja)
      and apagado_em is null
      and not espera_talao
  ),
  l as (
    select lc.compra_id, lc.artigo_id, lc.pago_cent, lc.quantidade, lc.peso_g,
           a.categoria_id
    from public.linhas_compra lc
    join c on c.id = lc.compra_id
    left join public.artigos a on a.id = lc.artigo_id
  ),
  todas as (
    select p_categorias is null and not p_sem_categoria as sim
  ),
  f as (
    select l.*
    from l, todas
    where todas.sim
       or l.categoria_id = any(p_categorias)
       or (p_sem_categoria and l.categoria_id is null)
  )
  select jsonb_build_object(
    'artigos', coalesce((
      select jsonb_agg(jsonb_build_object(
               'artigo_id', artigo_id,
               'total_cent', t,
               'quantidade', q,
               'peso_g', g,
               'n_compras', n)
             order by t desc, artigo_id)
      from (select artigo_id,
                   sum(pago_cent) as t,
                   coalesce(sum(quantidade), 0) as q,
                   coalesce(sum(peso_g), 0) as g,
                   count(distinct compra_id) as n
            from f
            where artigo_id is not null
            group by artigo_id) x), '[]'::jsonb),
    'sem_artigo_cent',
      (select coalesce(sum(pago_cent), 0) from f where artigo_id is null),
    -- Só na vista por loja: compras sem linhas ou cujas linhas não somam o total.
    'diferenca_cent', case when (select sim from todas) then
        (select coalesce(sum(total_cent), 0) from c)
        - (select coalesce(sum(pago_cent), 0) from l)
      else 0 end
  );
$$;

-- ---------------------------------------------------------------------------
-- Vista resumo_por_loja (fase15) sem as compras à espera de talão (na junção,
-- para as lojas sem compras continuarem a aparecer).
-- ---------------------------------------------------------------------------
create or replace view public.resumo_por_loja
with (security_invoker = true)
as
select
  l.id as loja_id,
  l.slug,
  l.nome,
  count(c.id)::integer as n_compras,
  coalesce(sum(c.total_cent), 0)::bigint as total_cent
from public.lojas l
left join public.compras c on c.loja_id = l.id and c.apagado_em is null
  and not c.espera_talao
where l.apagado_em is null
group by l.id, l.slug, l.nome;

-- ---------------------------------------------------------------------------
-- RPC importar_seed (p0_ean): grava espera_talao (por omissão false).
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

  insert into public.artigos (id, nome, categoria_id, unidade, ativo, ean)
  select id, nome, categoria_id, unidade, coalesce(ativo, true), ean
  from jsonb_to_recordset(payload -> 'artigos')
    as x(id uuid, nome text, categoria_id uuid, unidade text, ativo boolean, ean text);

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

  insert into public.registos_preco (id, artigo_id, loja_id, data, preco_cent, origem)
  select id, artigo_id, loja_id, data, preco_cent, origem
  from jsonb_to_recordset(payload -> 'registos_preco')
    as x(id uuid, artigo_id uuid, loja_id uuid, data date, preco_cent integer, origem text);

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
-- RPC importar_lote (p0_ean): aceita "substitui" (ids de compras 'lista', por
-- omissão vazio) e devolve "substituidas".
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

  insert into public.registos_preco (id, artigo_id, loja_id, data, preco_cent, origem)
  select id, artigo_id, loja_id, data, preco_cent, origem
  from jsonb_to_recordset(coalesce(payload -> 'precos', '[]'))
    as x(id uuid, artigo_id uuid, loja_id uuid, data date, preco_cent integer, origem text)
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
