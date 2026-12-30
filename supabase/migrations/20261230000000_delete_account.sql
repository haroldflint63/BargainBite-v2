-- Lets students delete their own account. Their rows go with it, because every
-- table refers to auth.users with "on delete cascade".
-- Safe to run more than once.

create or replace function public.delete_my_account()
returns void
language sql
security definer
set search_path = ''
as $$
  delete from auth.users where id = auth.uid();
$$;

revoke execute on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
