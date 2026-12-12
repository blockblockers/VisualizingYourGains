-- Proposed foundation: apply only in development; integration/RLS tests not run here.
begin;
create table public.profiles (user_id uuid primary key references auth.users(id) on delete cascade, display_name text not null check (length(display_name) between 1 and 80), timezone text not null default 'UTC', units text not null default 'imperial' check (units in ('metric','imperial')), created_at timestamptz not null default now());
create table public.activities (id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade, source text not null, source_id text not null, sport text not null, started_at timestamptz not null, ended_at timestamptz not null check (ended_at >= started_at), original_timezone text, distance_m numeric check (distance_m >= 0), active_seconds integer check (active_seconds >= 0), created_at timestamptz not null default now(), unique(user_id,source,source_id));
create table public.daily_metrics (id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade, local_date date not null, metric_id text not null, formula_version integer not null default 1, source text not null, unit text not null, value double precision, created_at timestamptz not null default now(), unique(user_id,local_date,metric_id,source,formula_version));
create table public.share_grants (id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade, recipient_id uuid not null references auth.users(id) on delete cascade, metric_id text not null, start_date date not null, end_date date not null check (end_date >= start_date), expires_at timestamptz not null, revoked_at timestamptz, consent_version integer not null default 1, created_at timestamptz not null default now(), check(owner_id<>recipient_id));
create index activities_owner_date on public.activities(user_id,started_at);
create index daily_metrics_owner_date on public.daily_metrics(user_id,local_date);
create index grants_recipient on public.share_grants(recipient_id,expires_at);
alter table public.profiles enable row level security;
alter table public.activities enable row level security;
alter table public.daily_metrics enable row level security;
alter table public.share_grants enable row level security;
-- No peer reads of raw records, even with a grant. Future summary RPC must check grant.
create policy profiles_self on public.profiles for all to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
create policy activities_self_read on public.activities for select to authenticated using ((select auth.uid())=user_id);
create policy metrics_self_read on public.daily_metrics for select to authenticated using ((select auth.uid())=user_id);
create policy grants_self_read on public.share_grants for select to authenticated using ((select auth.uid())=owner_id);
revoke all on public.profiles,public.activities,public.daily_metrics,public.share_grants from anon,authenticated;
grant select,insert,update on public.profiles to authenticated;
grant select on public.activities,public.daily_metrics,public.share_grants to authenticated;
-- Ingestion and consent writes are server-only until reviewed API exists.
commit;
