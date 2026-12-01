-- Cabaz Mensal · Fase 24, bloco B · orçamentos na cópia JSON
-- importar_seed passa a gravar payload -> 'orcamentos' e a contá-los. Sem a
-- lista (apps antigas), não grava nenhum.
--
-- Como desfazer: voltar a correr importar_seed de
-- 20261130000000_fase18_embalagem.sql.

begin;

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

  insert into public.orcamentos (id, mes, categoria_id, valor_cent)
  select id, mes, categoria_id, valor_cent
  from jsonb_to_recordset(payload -> 'orcamentos')
    as x(id uuid, mes date, categoria_id uuid, valor_cent integer);

  return jsonb_build_object(
    'lojas', (select count(*) from public.lojas where user_id = uid),
    'categorias', (select count(*) from public.categorias where user_id = uid),
    'artigos', (select count(*) from public.artigos where user_id = uid),
    'aliases', (select count(*) from public.aliases where user_id = uid),
    'compras', (select count(*) from public.compras where user_id = uid),
    'linhas_compra', (select count(*) from public.linhas_compra where user_id = uid),
    'registos_preco', (select count(*) from public.registos_preco where user_id = uid),
    'itens_lista', (select count(*) from public.itens_lista where user_id = uid),
    'orcamentos', (select count(*) from public.orcamentos where user_id = uid),
    'compras_rever', (select count(*) from public.compras where user_id = uid and rever),
    'total_cent', (select coalesce(sum(total_cent), 0) from public.compras where user_id = uid)
  );
end;
$$;

commit;
