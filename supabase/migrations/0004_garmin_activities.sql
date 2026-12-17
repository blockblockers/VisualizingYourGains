-- Additive migration; does not alter or erase manual measurements.
begin;
create table if not exists public.garmin_activities (
 user_id uuid not null references auth.users(id) on delete cascade,
 activity_id text not null check (activity_id ~ '^[0-9]{1,24}$'),
 activity_date date not null,
 activity_name text check (length(activity_name)<=200),
 sport text check (length(sport)<=100),
 start_local text, start_gmt text,
 is_parent boolean, is_manual boolean, garmin_pr boolean,
 metrics jsonb not null check (jsonb_typeof(metrics)='object' and octet_length(metrics::text)<=8192),
 imported_at timestamptz not null default now(),
 primary key (user_id,activity_id)
);
create index if not exists garmin_activities_user_date on public.garmin_activities(user_id,activity_date desc);
alter table public.garmin_activities enable row level security;
revoke all on public.garmin_activities from public, anon, authenticated;
grant select,insert,update,delete on public.garmin_activities to authenticated;
drop policy if exists garmin_self_select on public.garmin_activities;
drop policy if exists garmin_self_insert on public.garmin_activities;
drop policy if exists garmin_self_update on public.garmin_activities;
drop policy if exists garmin_self_delete on public.garmin_activities;
create policy garmin_self_select on public.garmin_activities for select to authenticated using ((select auth.uid())=user_id);
create policy garmin_self_insert on public.garmin_activities for insert to authenticated with check ((select auth.uid())=user_id);
create policy garmin_self_update on public.garmin_activities for update to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
create policy garmin_self_delete on public.garmin_activities for delete to authenticated using ((select auth.uid())=user_id);
commit;
