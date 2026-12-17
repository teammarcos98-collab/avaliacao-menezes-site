-- MM Team — fecha brecha do convite (17/12/2026)
-- Executar no SQL Editor do Supabase, projeto app-mm-team. Idempotente.
-- Antes: claim_student_profile() sem código ligava a ficha só pelo e-mail
-- (com confirmação de e-mail desligada, quem soubesse o e-mail do aluno
-- podia criar conta e tomar a ficha). Agora exige o código secreto do
-- link de convite + mesmo e-mail, e apaga o código após o uso.
create or replace function public.claim_student_profile(p_invite_code text default null)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_email text;
  v_id uuid;
begin
  if auth.uid() is null then
    return null;
  end if;
  if p_invite_code is null or btrim(p_invite_code) = '' then
    return null;
  end if;
  select email into v_email from auth.users where id = auth.uid();
  update public.profiles
  set auth_user_id = auth.uid(), invite_code = null
  where role = 'student'
    and auth_user_id is null
    and lower(email) = lower(v_email)
    and invite_code = btrim(p_invite_code)
  returning id into v_id;
  return v_id;
end $$;

revoke execute on function public.claim_student_profile(text) from public, anon;
grant execute on function public.claim_student_profile(text) to authenticated;
