create table public.mf3_gantt_days (
 id uuid primary key default gen_random_uuid(),
 video_id bigint references public.videos(id) on delete cascade,
 task_id uuid references public.work_tasks(id) on delete cascade,
 work_date date not null,
 notes text not null check (char_length(trim(notes)) between 1 and 4000),
 constraint mf3_gantt_one_work_item check (num_nonnulls(video_id,task_id)=1),
 constraint mf3_gantt_one_day unique nulls not distinct(video_id,task_id,work_date)
);
create index mf3_gantt_days_task_idx on public.mf3_gantt_days(task_id);
alter table public.mf3_gantt_days enable row level security;
revoke all on public.mf3_gantt_days from public, anon, authenticated;
grant select,insert,update,delete on public.mf3_gantt_days to authenticated;
create policy gantt_day_team_access on public.mf3_gantt_days for all to authenticated
using (exists(select 1 from public.team_members m where m.user_id=(select auth.uid()) and m.active))
with check (exists(select 1 from public.team_members m where m.user_id=(select auth.uid()) and m.active));
