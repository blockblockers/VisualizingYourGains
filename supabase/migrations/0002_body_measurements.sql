-- Proposed development migration, not yet applied or RLS integration tested.
begin;
create table public.body_measurements (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade,
 source text not null, source_id text not null, device_model text,
 measured_at timestamptz not null, original_timezone text,
 metric_id text not null, formula_version integer not null default 1,
 region text not null default 'whole_body', measurement_site text not null default '',
 method text not null, unit text not null, value double precision not null check (value >= 0 and value < 'Infinity'::float8),
 created_at timestamptz not null default now(),
 unique(user_id,source,source_id,metric_id,region,measurement_site)
);
create index body_measurements_owner_time on public.body_measurements(user_id, measured_at, metric_id);
alter table public.body_measurements enable row level security;
revoke all on public.body_measurements from anon,authenticated;
grant select on public.body_measurements to authenticated;
create policy body_measurements_self_read on public.body_measurements for select to authenticated using ((select auth.uid())=user_id);
-- Future server-only writes: validate units, provenance, site and method; never trust user_id supplied by clients.
commit;
