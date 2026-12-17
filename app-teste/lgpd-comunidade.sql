-- App MM Team — LGPD + Comunidade (17/12/2026)
-- Executar no SQL Editor do Supabase, projeto app-mm-team. Idempotente:
-- pode rodar mais de uma vez sem duplicar nada.
-- Pré-requisitos: rls-avaliacao.sql (is_trainer/current_profile_id) e
-- feed-anamnese.sql (feed_posts/feed_comments) já executados.
--
-- O que cria:
--   1) consents         — aceite/revogação do consentimento de dados de
--                         saúde (histórico; vale o registro mais recente).
--   2) feed_reports     — denúncias de post/comentário da comunidade.
--   3) feed_blocks      — bloqueios de autor (além do bloqueio local no
--                         aparelho, que já funciona sem este SQL).
--   4) account_deletions— marca mínima de exclusão (sem dado pessoal).
--   5) delete_my_account() — RPC chamada pelo aluno em "Privacidade e
--                         meus dados": apaga os dados do próprio perfil,
--                         o perfil e o login (auth.users). Treinador não
--                         se exclui por esta função.
--
-- Observação: arquivos no Storage (fotos) não são apagados por SQL de
-- forma confiável; a RPC apaga os registros do banco. Limpeza de
-- arquivos órfãos nos buckets fica como rotina manual do treinador.

-- ---------------------------------------------------------------------------
-- 1) Consentimentos (LGPD)
-- ---------------------------------------------------------------------------
create table if not exists public.consents (
  id bigint generated always as identity primary key,
  profile_id uuid not null references public.profiles(id) on delete cascade,
  consent_type text not null default 'health_data',
  version text not null,
  accepted boolean not null,
  accepted_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create index if not exists consents_profile_idx
  on public.consents (profile_id, consent_type, accepted_at desc);

alter table public.consents enable row level security;

drop policy if exists "aluno le proprios consents" on public.consents;
create policy "aluno le proprios consents" on public.consents
  for select to authenticated
  using (profile_id = public.current_profile_id());

drop policy if exists "aluno registra proprio consent" on public.consents;
create policy "aluno registra proprio consent" on public.consents
  for insert to authenticated
  with check (profile_id = public.current_profile_id());

drop policy if exists "trainer le consents" on public.consents;
create policy "trainer le consents" on public.consents
  for select to authenticated
  using (public.is_trainer());

grant select, insert on public.consents to authenticated;
grant usage, select on all sequences in schema public to authenticated;

-- ---------------------------------------------------------------------------
-- 2) Denúncias da comunidade
-- ---------------------------------------------------------------------------
create table if not exists public.feed_reports (
  id bigint generated always as identity primary key,
  reporter_id uuid not null references public.profiles(id) on delete cascade,
  post_id bigint references public.feed_posts(id) on delete cascade,
  comment_id bigint references public.feed_comments(id) on delete cascade,
  reported_author_id uuid references public.profiles(id) on delete set null,
  reason text not null check (btrim(reason) <> ''),
  status text not null default 'open' check (status in ('open','reviewed','removed','dismissed')),
  created_at timestamptz not null default now(),
  check (post_id is not null or comment_id is not null)
);

create index if not exists feed_reports_status_idx
  on public.feed_reports (status, created_at desc);

alter table public.feed_reports enable row level security;

drop policy if exists "aluno denuncia feed_reports" on public.feed_reports;
create policy "aluno denuncia feed_reports" on public.feed_reports
  for insert to authenticated
  with check (reporter_id = public.current_profile_id());

drop policy if exists "aluno le proprias denuncias" on public.feed_reports;
create policy "aluno le proprias denuncias" on public.feed_reports
  for select to authenticated
  using (reporter_id = public.current_profile_id());

drop policy if exists "trainer tudo feed_reports" on public.feed_reports;
create policy "trainer tudo feed_reports" on public.feed_reports
  for all to authenticated
  using (public.is_trainer()) with check (public.is_trainer());

grant select, insert, update, delete on public.feed_reports to authenticated;

-- ---------------------------------------------------------------------------
-- 3) Bloqueios de autor na comunidade
-- ---------------------------------------------------------------------------
create table if not exists public.feed_blocks (
  blocker_id uuid not null references public.profiles(id) on delete cascade,
  blocked_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

alter table public.feed_blocks enable row level security;

drop policy if exists "aluno gerencia proprios bloqueios" on public.feed_blocks;
create policy "aluno gerencia proprios bloqueios" on public.feed_blocks
  for all to authenticated
  using (blocker_id = public.current_profile_id())
  with check (blocker_id = public.current_profile_id());

drop policy if exists "trainer le feed_blocks" on public.feed_blocks;
create policy "trainer le feed_blocks" on public.feed_blocks
  for select to authenticated
  using (public.is_trainer());

grant select, insert, update, delete on public.feed_blocks to authenticated;

-- ---------------------------------------------------------------------------
-- 4) Marca de exclusão de conta (sem dado pessoal: só o id e a data)
-- ---------------------------------------------------------------------------
create table if not exists public.account_deletions (
  id bigint generated always as identity primary key,
  profile_id uuid not null,
  deleted_at timestamptz not null default now()
);

alter table public.account_deletions enable row level security;

drop policy if exists "trainer le account_deletions" on public.account_deletions;
create policy "trainer le account_deletions" on public.account_deletions
  for select to authenticated
  using (public.is_trainer());

grant select on public.account_deletions to authenticated;

-- ---------------------------------------------------------------------------
-- 5) Excluir a própria conta (aluno)
-- Apaga, nesta ordem: registros ligados ao aluno nas tabelas que
-- existirem, o perfil e o login. Deixa a marca em account_deletions.
-- ---------------------------------------------------------------------------
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile_id uuid := public.current_profile_id();
  v_auth_id uuid := auth.uid();
  v_role text;
  t text;
begin
  if v_profile_id is null then
    raise exception 'Conta não encontrada para exclusão.';
  end if;

  select role into v_role from public.profiles where id = v_profile_id;
  if v_role is null then
    raise exception 'Conta não encontrada para exclusão.';
  end if;
  if v_role = 'trainer' then
    raise exception 'A conta do treinador não pode ser excluída pelo app.';
  end if;

  insert into public.account_deletions (profile_id) values (v_profile_id);

  -- Tabelas ligadas ao aluno por student_id (só as que existirem).
  foreach t in array array[
    'assessments','anamnesis','workout_completions','prescriptions',
    'progress_photos','posture_records','diet_plans','notifications',
    'timeline_events','student_suggestions'
  ] loop
    if to_regclass('public.' || t) is not null then
      execute format('delete from public.%I where student_id = $1', t)
        using v_profile_id;
    end if;
  end loop;

  -- Comunidade e consentimentos.
  if to_regclass('public.feed_likes') is not null then
    delete from public.feed_likes where profile_id = v_profile_id;
  end if;
  if to_regclass('public.feed_comments') is not null then
    delete from public.feed_comments where author_id = v_profile_id;
  end if;
  if to_regclass('public.feed_posts') is not null then
    delete from public.feed_posts where author_id = v_profile_id;
  end if;
  if to_regclass('public.feed_reports') is not null then
    delete from public.feed_reports where reporter_id = v_profile_id;
  end if;
  if to_regclass('public.feed_blocks') is not null then
    delete from public.feed_blocks
     where blocker_id = v_profile_id or blocked_id = v_profile_id;
  end if;
  if to_regclass('public.consents') is not null then
    delete from public.consents where profile_id = v_profile_id;
  end if;
  if to_regclass('public.push_tokens') is not null then
    -- push_tokens pode ligar por profile_id ou student_id; tenta os dois.
    begin
      delete from public.push_tokens where profile_id = v_profile_id;
    exception when undefined_column then
      begin
        delete from public.push_tokens where student_id = v_profile_id;
      exception when undefined_column then
        null;
      end;
    end;
  end if;

  -- Perfil e login.
  delete from public.profiles where id = v_profile_id;
  if v_auth_id is not null then
    delete from auth.users where id = v_auth_id;
  end if;
end;
$$;

revoke all on function public.delete_my_account() from public;
revoke all on function public.delete_my_account() from anon;
grant execute on function public.delete_my_account() to authenticated;

-- Conferência rápida após executar:
-- select tablename from pg_tables
--  where schemaname = 'public'
--    and tablename in ('consents','feed_reports','feed_blocks','account_deletions');
-- select proname from pg_proc where proname = 'delete_my_account';
