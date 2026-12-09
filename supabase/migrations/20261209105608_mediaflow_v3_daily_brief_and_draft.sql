create extension if not exists pg_cron;
create table public.mf3_daily (
 user_id uuid not null references auth.users(id) on delete cascade,
 work_date date not null,
 generated_at timestamptz not null default now(),
 summary jsonb not null,
 draft jsonb not null,
 primary key (user_id, work_date)
);
alter table public.mf3_daily enable row level security;
revoke all on public.mf3_daily from public, anon, authenticated;
grant select on public.mf3_daily to authenticated;
create policy read_own_daily on public.mf3_daily for select to authenticated
using (user_id=(select auth.uid()) and exists (
  select 1 from public.team_members m where m.user_id=(select auth.uid()) and m.active
));
create function mediaflow_private.generate_daily(target_day date)
returns void language sql security invoker set search_path='' as $$
with assigned as (
 select owner,title,due_date,start_date,'影片' as kind from public.videos
 where status is distinct from '已上片' and due_date is not null
 union all
 select owner,title,due_date,start_date,'待辦' from public.work_tasks where status <> '已完成'
), ranked as (
 select m.user_id,a.*,
 row_number() over(partition by m.user_id order by a.due_date,a.title,a.kind) as item_rank
 from public.team_members m join assigned a on lower(trim(m.name))=lower(trim(a.owner))
 where m.active and (a.due_date<=target_day or a.start_date<=target_day)
), open_slots as (
 select n.slot::time as start_time, (n.slot+interval '30 minutes')::time as end_time,
 row_number() over(order by n.slot) as slot_rank
 from generate_series(target_day+time '09:00',target_day+time '17:30',interval '30 minutes') n(slot)
 where n.slot::time not between time '12:00' and time '12:59:59'
 and not exists (
  select 1 from public.mf3_events e
  where e.event_date=target_day and e.event_time is not null
  and n.slot < target_day+e.event_time+interval '60 minutes'
  and n.slot+interval '30 minutes' > target_day+e.event_time
 )
), summaries as (
 select user_id,jsonb_agg(jsonb_build_object('title',title,'due',due_date,'kind',kind) order by item_rank) as items
 from ranked group by user_id
), plans as (
 select r.user_id,jsonb_agg(jsonb_build_object('title',r.title,'start',to_char(s.start_time,'HH24:MI'),'end',to_char(s.end_time,'HH24:MI')) order by r.item_rank) as items
 from ranked r join open_slots s on s.slot_rank=r.item_rank where r.item_rank<=3 group by r.user_id
)
insert into public.mf3_daily(user_id, work_date, summary, draft)
select m.user_id,target_day,coalesce(s.items,'[]'::jsonb),coalesce(p.items,'[]'::jsonb)
from public.team_members m left join summaries s using(user_id) left join plans p using(user_id)
where m.active
on conflict (user_id,work_date) do nothing;
$$;
revoke all on function mediaflow_private.generate_daily(date) from public, anon, authenticated;
select cron.schedule('mediaflow-v3-daily-0800-taipei','0 0 * * *',
 $cron$select mediaflow_private.generate_daily((now() at time zone 'Asia/Taipei')::date)$cron$);
select mediaflow_private.generate_daily((now() at time zone 'Asia/Taipei')::date);
