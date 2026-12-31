-- برگه‌های امتحان. پیش‌نیاز: cm-portal.sql قبلا اجرا شده باشد.
create table if not exists public.cm_papers (
  id uuid primary key default gen_random_uuid(),
  owner uuid not null default auth.uid() references auth.users(id) on delete cascade,
  pkey text not null,
  title text not null,
  score text,
  note text,
  pages jsonb not null,
  created_at timestamptz not null default now()
);
create index if not exists cm_papers_pkey on public.cm_papers(pkey);
alter table public.cm_papers enable row level security;
drop policy if exists cm_papers_owner on public.cm_papers;
create policy cm_papers_owner on public.cm_papers for all to authenticated
  using (owner = auth.uid()) with check (owner = auth.uid());
grant select, insert, delete on public.cm_papers to authenticated;

-- دانش‌آموز فقط پس از تأیید رمز، برگه‌های خودش را می‌گیرد
create or replace function public.cm_student_papers(p_username text, p_password text)
returns jsonb language plpgsql volatile security definer set search_path = public, extensions as $$
declare j jsonb;
begin
  j := to_jsonb(public.cm_student_login(p_username => p_username, p_password => p_password));
  if coalesce(j->>'ok','') <> 'true' or coalesce(j->'card'->>'pk','') = '' then
    return '[]'::jsonb;
  end if;
  return coalesce((select jsonb_agg(jsonb_build_object('title',title,'score',score,'note',note,'pages',pages) order by created_at desc)
    from public.cm_papers where pkey = j->'card'->>'pk'), '[]'::jsonb);
end $$;
revoke all on function public.cm_student_papers(text,text) from public;
grant execute on function public.cm_student_papers(text,text) to anon, authenticated;
