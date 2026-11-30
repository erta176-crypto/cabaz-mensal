-- P2 · Preços online para o ecrã Comparar (decisão 0020). Só leitura.
create or replace function public.produtos_online_atuais()
returns table (
  cadeia text, codigo text, nome text, marca text, preco_cent integer,
  por_kg boolean, preco_antes_cent integer, medida text, promocao text,
  obtido_em timestamptz, desatualizado boolean
)
language sql
stable
security invoker
set search_path = ''
as $$
  select p.cadeia, p.codigo, coalesce(p.nome, p.codigo), p.marca, p.preco_cent,
         coalesce(p.por_kg, false), p.preco_antes_cent, p.medida, p.promocao,
         p.obtido_em, coalesce(p.valido_ate < now(), true)
  from public.produtos_online p
  where p.preco_cent is not null and p.obtido_em is not null
  order by p.cadeia, p.nome;
$$;

revoke execute on function public.produtos_online_atuais() from public, anon;
grant execute on function public.produtos_online_atuais() to authenticated;
