-- Cabaz Mensal · Comparação de preços · P1 · Conector do Pingo Doce
-- docs/comparacao-precos/P1-conector-pingo-doce.md (D2, D5).
--
-- Antes de aplicar (uma vez, no SQL Editor), guardar no Vault o URL do
-- projeto e a chave "anon" (Settings → API Keys → Legacy API keys), que o
-- agendamento usa para chamar a Edge Function:
--   select vault.create_secret('https://<ref>.supabase.co', 'project_url');
--   select vault.create_secret('<chave anon>', 'anon_key');
-- E publicar a Edge Function "precos-pingo-doce" (supabase/functions/).
--
-- Como desfazer:
--   select cron.unschedule('precos-pingo-doce');
--   drop table public.produtos_online_seguidos, public.produtos_online;
-- (as extensões pg_cron e pg_net podem ficar).

begin;

-- ---------------------------------------------------------------------------
-- Produtos e preços lidos do site (dados globais: o preço é igual para todos,
-- por isso não há user_id). Uma linha por produto; a função faz upsert.
-- Uma tentativa falhada grava só url, tentado_em e erro (o preço anterior
-- fica), por isso quase tudo é opcional.
-- ---------------------------------------------------------------------------
create table public.produtos_online (
  cadeia text not null,
  codigo text not null,
  url text not null,
  nome text,
  marca text,
  preco_cent integer check (preco_cent >= 0),
  por_kg boolean,
  preco_antes_cent integer check (preco_antes_cent >= 0),
  medida text,
  promocao text,
  obtido_em timestamptz,
  valido_ate timestamptz,
  tentado_em timestamptz,
  erro text,
  primary key (cadeia, codigo)
);

-- Produtos que a função lê (no P1, inseridos à mão).
create table public.produtos_online_seguidos (
  cadeia text not null,
  codigo text not null,
  url text not null,
  seguido_em timestamptz not null default now(),
  primary key (cadeia, codigo)
);

-- Leitura para quem tem sessão; sem políticas de escrita: só a Edge Function
-- escreve, com a chave secreta (que não passa pela RLS).
alter table public.produtos_online enable row level security;
alter table public.produtos_online_seguidos enable row level security;

create policy produtos_online_ler on public.produtos_online
  for select to authenticated using (true);
create policy produtos_online_seguidos_ler on public.produtos_online_seguidos
  for select to authenticated using (true);

-- ---------------------------------------------------------------------------
-- Agendamento: todos os dias às 04:30 (UTC) o pg_cron chama a função com o
-- pg_net. A função recusa correr se já correu há menos de 12 horas.
-- ---------------------------------------------------------------------------
create extension if not exists pg_cron;
create extension if not exists pg_net with schema extensions;

select cron.schedule(
  'precos-pingo-doce',
  '30 4 * * *',
  $$
  select net.http_post(
    url := (select decrypted_secret from vault.decrypted_secrets
            where name = 'project_url') || '/functions/v1/precos-pingo-doce',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || (select decrypted_secret
                                     from vault.decrypted_secrets
                                     where name = 'anon_key')
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 150000
  );
  $$
);

commit;
