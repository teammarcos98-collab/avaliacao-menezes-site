-- App MM Team — Loja + GLP-1 + Postural por foto (19/12/2026)
-- Executar no SQL Editor do Supabase, projeto app-mm-team. Idempotente.
-- Pré-requisito: rls-avaliacao.sql já executado (is_trainer/current_profile_id).
--
-- O app já funciona ANTES deste SQL:
--  - GLP-1 declarado fica codificado em anamnesis.notes (marcador MM-GLP1);
--  - fotos posturais usam progress_photos (kind posture_*) + bucket
--    privado evolucao-fotos, checklist em posture_records.notes.
-- Este SQL libera a LOJA (tabela + bucket) e prepara colunas próprias
-- para migração futura, sem apagar nada.

-- ---------------------------------------------------------------------------
-- Loja: produtos do treinador. Aluno logado lê os disponíveis;
-- treinador cadastra/edita/oculta tudo.
-- ---------------------------------------------------------------------------
create table if not exists public.shop_products (
  id bigint generated always as identity primary key,
  name text not null,
  description text,
  category text,
  price_cents int not null check (price_cents > 0),
  stock int check (stock is null or stock >= 0),
  available boolean not null default true,
  photo_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists shop_products_available_idx
  on public.shop_products (available, created_at desc);

alter table public.shop_products enable row level security;

drop policy if exists "trainer tudo shop_products" on public.shop_products;
create policy "trainer tudo shop_products" on public.shop_products
  for all to authenticated
  using (public.is_trainer()) with check (public.is_trainer());

drop policy if exists "aluno le produtos disponiveis" on public.shop_products;
create policy "aluno le produtos disponiveis" on public.shop_products
  for select to authenticated
  using (available = true);

grant select, insert, update, delete on public.shop_products to authenticated;
grant usage, select on all sequences in schema public to authenticated;

-- Bucket PRIVADO das fotos dos produtos (URL assinada no app).
-- Aluno logado lê; só o treinador envia/apaga.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'loja-produtos', 'loja-produtos', false, 10485760,
  array['image/jpeg','image/png','image/webp']
)
on conflict (id) do update
  set public = false,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "loja-produtos logado le" on storage.objects;
create policy "loja-produtos logado le" on storage.objects
  for select to authenticated
  using (bucket_id = 'loja-produtos');

drop policy if exists "loja-produtos treinador envia" on storage.objects;
create policy "loja-produtos treinador envia" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'loja-produtos' and public.is_trainer());

drop policy if exists "loja-produtos treinador apaga" on storage.objects;
create policy "loja-produtos treinador apaga" on storage.objects
  for delete to authenticated
  using (bucket_id = 'loja-produtos' and public.is_trainer());

-- ---------------------------------------------------------------------------
-- Colunas próprias para migração futura (o app ainda lê/escreve o
-- marcador em anamnesis.notes e o checklist em posture_records.notes;
-- nada é apagado nem convertido aqui).
-- ---------------------------------------------------------------------------
alter table public.anamnesis add column if not exists glp1 jsonb;
alter table public.posture_records add column if not exists checklist jsonb;
alter table public.posture_records add column if not exists photo_paths jsonb;

-- Conferência rápida após executar:
-- select count(*) from public.shop_products;
-- select id, public from storage.buckets where id = 'loja-produtos';
-- select column_name from information_schema.columns
--  where table_schema = 'public' and table_name = 'anamnesis' and column_name = 'glp1';
