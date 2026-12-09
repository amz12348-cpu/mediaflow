create table public.mf3_events (
 id uuid primary key default gen_random_uuid(),
 title text not null check (length(trim(title)) between 1 and 200),
 category text not null check (category in ('工作','拍攝','發布','會議','匹克球','羽球','財務','生活')),
 event_date date not null,
 event_time time,
 notes text not null default '' check (length(notes)<=2000)
);
create index mf3_events_date_idx on public.mf3_events(event_date);
create table public.mf3_time (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
 work_date date not null,
 seconds integer not null check (seconds between 1 and 86400),
 title text not null check (length(trim(title)) between 1 and 200),
 source text not null check (source in ('manual','focus'))
);
create index mf3_time_user_date_idx on public.mf3_time(user_id,work_date);
create table public.mf3_social (
 id uuid primary key default gen_random_uuid(),
 month date not null check (extract(day from month)=1),
 brand text not null check (length(trim(brand)) between 1 and 120),
 platform text not null check (length(trim(platform)) between 1 and 80),
 posts integer not null check(posts>=0),
 reach integer not null check(reach>=0),
 engagement integer not null check(engagement>=0),
 followers integer not null check(followers>=0),
 notes text not null default '' check(length(notes)<=2000),
 unique(month,brand,platform)
);
alter table public.mf3_events enable row level security;
revoke all on public.mf3_events from public, anon, authenticated;
grant select,insert,update,delete on public.mf3_events to authenticated;
create policy read_rows on public.mf3_events for select to authenticated using (exists (select 1 from public.team_members m where m.user_id=(select auth.uid()) and m.active));
create policy add_rows on public.mf3_events for insert to authenticated with check (exists (select 1 from public.team_members m where m.user_id=(select auth.uid()) and m.active));
create policy edit_rows on public.mf3_events for update to authenticated using (exists (select 1 from public.team_members m where m.user_id=(select auth.uid()) and m.active)) with check (exists (select 1 from public.team_members m where m.user_id=(select auth.uid()) and m.active));
create policy remove_rows on public.mf3_events for delete to authenticated using (exists (select 1 from public.team_members m where m.user_id=(select auth.uid()) and m.active and m.role='admin'));
alter table public.mf3_time enable row level security;
revoke all on public.mf3_time from public, anon, authenticated;
grant select,insert,update,delete on public.mf3_time to authenticated;
create policy read_rows on public.mf3_time for select to authenticated using (exists (select 1 from public.team_members m where m.user_id=(select auth.uid()) and m.active) and user_id=(select auth.uid()));
create policy add_rows on public.mf3_time for insert to authenticated with check (exists (select 1 from public.team_members m where m.user_id=(select auth.uid()) and m.active) and user_id=(select auth.uid()));
create policy edit_rows on public.mf3_time for update to authenticated using (exists (select 1 from public.team_members m where m.user_id=(select auth.uid()) and m.active) and user_id=(select auth.uid())) with check (exists (select 1 from public.team_members m where m.user_id=(select auth.uid()) and m.active) and user_id=(select auth.uid()));
create policy remove_rows on public.mf3_time for delete to authenticated using (exists (select 1 from public.team_members m where m.user_id=(select auth.uid()) and m.active) and user_id=(select auth.uid()));
alter table public.mf3_social enable row level security;
revoke all on public.mf3_social from public, anon, authenticated;
grant select,insert,update,delete on public.mf3_social to authenticated;
create policy read_rows on public.mf3_social for select to authenticated using (exists (select 1 from public.team_members m where m.user_id=(select auth.uid()) and m.active));
create policy add_rows on public.mf3_social for insert to authenticated with check (exists (select 1 from public.team_members m where m.user_id=(select auth.uid()) and m.active));
create policy edit_rows on public.mf3_social for update to authenticated using (exists (select 1 from public.team_members m where m.user_id=(select auth.uid()) and m.active)) with check (exists (select 1 from public.team_members m where m.user_id=(select auth.uid()) and m.active));
create policy remove_rows on public.mf3_social for delete to authenticated using (exists (select 1 from public.team_members m where m.user_id=(select auth.uid()) and m.active and m.role='admin'));
