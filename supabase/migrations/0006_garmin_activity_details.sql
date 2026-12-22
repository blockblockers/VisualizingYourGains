-- Additive v0.2.5 migration. Import activity summaries before FIT details.
begin;
create table if not exists public.garmin_activity_details (
 user_id uuid not null,
 activity_id text not null,
 start_utc timestamptz not null,
 version smallint not null check(version=1),
 sample_count integer not null check(sample_count between 0 and 200000),
 points jsonb not null check(jsonb_typeof(points)='array' and jsonb_array_length(points)<=1800 and octet_length(points::text)<=360000),
 laps jsonb not null check(jsonb_typeof(laps)='array' and jsonb_array_length(laps)<=1000 and octet_length(laps::text)<=160000),
 session jsonb not null check(jsonb_typeof(session)='object' and octet_length(session::text)<=4096),
 imported_at timestamptz not null default now(),
 primary key(user_id,activity_id),
 foreign key(user_id,activity_id) references public.garmin_activities(user_id,activity_id) on delete cascade,
 check(sample_count>=jsonb_array_length(points))
);
alter table public.garmin_activity_details enable row level security;
revoke all on public.garmin_activity_details from public,anon,authenticated;
grant select,insert,delete on public.garmin_activity_details to authenticated;
drop policy if exists detail_owner_select on public.garmin_activity_details;
create policy detail_owner_select on public.garmin_activity_details for select to authenticated using ((select auth.uid())=user_id);
drop policy if exists detail_owner_insert on public.garmin_activity_details;
create policy detail_owner_insert on public.garmin_activity_details for insert to authenticated with check ((select auth.uid())=user_id);
drop policy if exists detail_owner_delete on public.garmin_activity_details;
create policy detail_owner_delete on public.garmin_activity_details for delete to authenticated using ((select auth.uid())=user_id);
commit;
