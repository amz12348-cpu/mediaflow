create schema if not exists mediaflow_private;
revoke all on schema mediaflow_private from public, anon;
grant usage on schema mediaflow_private to authenticated;
create function mediaflow_private.member_names() returns table(name text)
language sql stable security definer set search_path = ''
as $$ select distinct m.name from public.team_members m
where m.active and m.name is not null and exists
(select 1 from public.team_members caller where caller.user_id=(select auth.uid()) and caller.active)
order by m.name $$;
revoke all on function mediaflow_private.member_names() from public, anon;
grant execute on function mediaflow_private.member_names() to authenticated;
create function public.mf3_member_names() returns table(name text)
language sql stable security invoker set search_path = ''
as $$ select * from mediaflow_private.member_names() $$;
revoke all on function public.mf3_member_names() from public, anon;
grant execute on function public.mf3_member_names() to authenticated;
