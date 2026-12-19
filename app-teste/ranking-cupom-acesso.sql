-- MM Team — Ranking da tropa + acesso de 1 ano (19/12/2026)
-- Rodar no SQL Editor do Supabase app-mm-team (ref uktqmbghbvxylodzffts).
-- Seguro rodar mais de uma vez. Não apaga nenhum dado.
--
-- O que faz:
-- 1) Garante profiles.plan_expires_at (validade do acesso de 1 ano;
--    a coluna já existe no schema, isto é só garantia) e photo_url.
-- 2) Cria ranking_treinos(p_start, p_end): devolve SOMENTE nome, foto e
--    contagem de treinos/dias dos alunos ativos no período, para o aluno
--    ver o ranking da tropa sem enxergar avaliação, peso ou ficha de
--    ninguém. Só quem tem perfil no app (treinador ou aluno) pode chamar.
-- Indicação/cupom NÃO precisa de SQL: vai no marcador da anamnese.

alter table public.profiles
  add column if not exists plan_expires_at date;

alter table public.profiles
  add column if not exists photo_url text;

create or replace function public.ranking_treinos(
  p_start timestamptz,
  p_end timestamptz
)
returns table (
  student_id uuid,
  name text,
  photo_url text,
  treinos bigint,
  dias bigint
)
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'nao autenticado';
  end if;
  if not exists (
    select 1 from public.profiles
    where id = auth.uid() or auth_user_id = auth.uid()
  ) then
    raise exception 'sem perfil no app';
  end if;

  return query
  select
    p.id,
    p.name,
    p.photo_url,
    count(w.id) as treinos,
    count(distinct (w.completed_at at time zone 'America/Sao_Paulo')::date) as dias
  from public.profiles p
  join public.workout_completions w
    on w.student_id = p.id
   and w.completed_at >= p_start
   and w.completed_at < p_end
  where p.role = 'student'
    and p.active = true
  group by p.id, p.name, p.photo_url
  order by treinos desc, dias desc, p.name asc;
end;
$$;

revoke all on function public.ranking_treinos(timestamptz, timestamptz) from public;
revoke all on function public.ranking_treinos(timestamptz, timestamptz) from anon;
grant execute on function public.ranking_treinos(timestamptz, timestamptz) to authenticated;

-- Conferência (deve retornar linhas ou vazio, sem erro):
-- select * from public.ranking_treinos(now() - interval '30 days', now() + interval '1 day');
