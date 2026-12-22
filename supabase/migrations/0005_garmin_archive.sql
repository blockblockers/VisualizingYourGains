-- v0.2.4 additive migration. Run after 0004. Does not delete existing records.
begin;
create table if not exists public.garmin_observations (
 user_id uuid not null references auth.users(id) on delete cascade,
 category text not null check (category in ('wellness','sleep','training','fitness','hydration','predictions','records','biometrics','zones')),
 record_key text not null check (length(record_key) between 1 and 400),
 observed_on date,
 source_series text not null check (length(source_series)<=400),
 source_timestamp text check (length(source_timestamp)<=100),
 metrics jsonb not null check (jsonb_typeof(metrics)='object' and octet_length(metrics::text)<=8192),
 check (observed_on is not null or category='zones'),
 primary key(user_id,category,record_key)
);
create index if not exists garmin_observations_date on public.garmin_observations(user_id,category,observed_on);
alter table public.garmin_observations enable row level security;
revoke all on public.garmin_observations from public,anon,authenticated;
grant select,insert,update,delete on public.garmin_observations to authenticated;
drop policy if exists observation_owner on public.garmin_observations;
create policy observation_owner on public.garmin_observations for all to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
-- Non-null incoming metrics enrich existing rows atomically, including API upserts.
-- When an archive provides inferred units, keep already-known API fields; always retain
-- the archive's source-local date over a previously timezone-converted date.
create or replace function public.merge_garmin_activity() returns trigger language plpgsql security invoker set search_path='' as $$
begin
 if new.metrics->>'source'='garmin_archive' and old.metrics->>'source' in ('garmin_api','garmin_api_extract') then
  new.metrics := jsonb_strip_nulls(new.metrics)||jsonb_strip_nulls(old.metrics)||jsonb_build_object('date_basis',coalesce(new.metrics->>'date_basis',old.metrics->>'date_basis'));
 else
  new.metrics := jsonb_strip_nulls(old.metrics)||jsonb_strip_nulls(new.metrics);
 end if;
 if new.metrics->>'date_basis' like 'converted:%' and old.metrics->>'date_basis'='source_local' then
  new.activity_date:=old.activity_date; new.start_local:=old.start_local;
  new.metrics:=new.metrics||jsonb_build_object('date_basis','source_local');
 end if;
 new.activity_name:=coalesce(new.activity_name,old.activity_name);
 new.sport:=coalesce(new.sport,old.sport);
 new.start_local:=coalesce(new.start_local,old.start_local);
 new.start_gmt:=coalesce(new.start_gmt,old.start_gmt);
 new.is_parent:=coalesce(new.is_parent,old.is_parent);
 new.is_manual:=coalesce(new.is_manual,old.is_manual);
 new.garmin_pr:=coalesce(new.garmin_pr,old.garmin_pr);
 return new;
end $$;
drop trigger if exists garmin_activity_enrich on public.garmin_activities;
create trigger garmin_activity_enrich before update on public.garmin_activities for each row execute function public.merge_garmin_activity();
create or replace function public.merge_garmin_observation() returns trigger language plpgsql security invoker set search_path='' as $$
begin
 -- Sleep stages belong to one version of the source record. Do not mix stages
 -- across versions or retain measurements after OFF_WRIST/unconfirmed status.
 if new.category='sleep' then return new; end if;
 new.metrics:=jsonb_strip_nulls(old.metrics)||jsonb_strip_nulls(new.metrics);
 return new;
end $$;
drop trigger if exists garmin_observation_enrich on public.garmin_observations;
create trigger garmin_observation_enrich before update on public.garmin_observations for each row execute function public.merge_garmin_observation();
-- Exercise summaries can exceed the original 8 KB limit. Bound the new payload.
alter table public.garmin_activities drop constraint if exists garmin_activities_metrics_check;
alter table public.garmin_activities add constraint garmin_activities_metrics_check check (jsonb_typeof(metrics)='object' and octet_length(metrics::text)<=32768);
commit;
