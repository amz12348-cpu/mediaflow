create function mediaflow_private.rename_owner(p_old_name text,p_new_name text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 new_name text := trim(p_new_name);
 member_count integer;
 video_count integer;
 task_count integer;
begin
 if not exists(select 1 from public.team_members m
  where m.user_id=(select auth.uid()) and m.active and m.role='admin') then
  raise exception using errcode='42501',message='只有團隊管理員可以編輯人員名稱';
 end if;
 if p_old_name is null or trim(p_old_name)='' or new_name is null or length(new_name) not between 1 and 100 then
  raise exception using errcode='22023',message='請輸入 1 至 100 字的人員名稱';
 end if;
 perform pg_advisory_xact_lock(638215037,14);
 if p_old_name=new_name then
  return jsonb_build_object('members',0,'videos',0,'tasks',0);
 end if;
 if exists(
  select 1 from (
   select name from public.team_members
   union all select owner from public.videos
   union all select owner from public.work_tasks
  ) names
  where lower(trim(name))=lower(new_name) and name<>p_old_name
 ) then
  raise exception using errcode='23505',message='此名稱已被使用，請換一個名稱';
 end if;
 update public.team_members set name=new_name where name=p_old_name and active;
 get diagnostics member_count=row_count;
 update public.videos set owner=new_name where owner=p_old_name;
 get diagnostics video_count=row_count;
 update public.work_tasks set owner=new_name where owner=p_old_name;
 get diagnostics task_count=row_count;
 if member_count+video_count+task_count=0 then
  raise exception using errcode='22023',message='找不到此人員，請重新整理後再試';
 end if;
 return jsonb_build_object('members',member_count,'videos',video_count,'tasks',task_count);
end;
$$;
revoke all on function mediaflow_private.rename_owner(text,text) from public, anon, authenticated;
grant execute on function mediaflow_private.rename_owner(text,text) to authenticated;
create function public.mf3_rename_owner(p_old_name text,p_new_name text)
returns jsonb language sql security invoker set search_path='' as $$
 select mediaflow_private.rename_owner(p_old_name,p_new_name);
$$;
revoke all on function public.mf3_rename_owner(text,text) from public, anon, authenticated;
grant execute on function public.mf3_rename_owner(text,text) to authenticated;
