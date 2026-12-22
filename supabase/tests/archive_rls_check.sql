-- Substitute two distinct disposable Supabase Auth user UUIDs before running.
-- This transaction rolls back synthetic rows. Use only after migration 0005.
begin;
set local role authenticated;
select set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',true);
insert into public.garmin_observations(user_id,category,record_key,observed_on,source_series,metrics) values(auth.uid(),'wellness','v024-security-fixture','2000-01-01','daily','{"resting_hr":60,"steps":100}');
insert into public.garmin_observations(user_id,category,record_key,observed_on,source_series,metrics) values(auth.uid(),'wellness','v024-security-fixture','2000-01-01','daily','{"resting_hr":null,"steps":0}') on conflict(user_id,category,record_key) do update set metrics=excluded.metrics;
insert into public.garmin_activities(user_id,activity_id,activity_date,metrics) values(auth.uid(),'999999999999999999999997','2000-01-01','{"source":"garmin_api","date_basis":"source_local","distance":1000,"duration":600}');
insert into public.garmin_activities(user_id,activity_id,activity_date,metrics) values(auth.uid(),'999999999999999999999997','2000-01-01','{"source":"garmin_archive","date_basis":"source_local","distance":null,"duration":500,"hrTimeInZone_4":100}') on conflict(user_id,activity_id) do update set metrics=excluded.metrics;
do $$ begin
 if not exists(select 1 from public.garmin_observations where record_key='v024-security-fixture' and metrics->>'resting_hr'='60' and metrics->>'steps'='0') then raise exception 'Observation merge failed'; end if;
 if not exists(select 1 from public.garmin_activities where activity_id='999999999999999999999997' and metrics->>'distance'='1000' and metrics->>'duration'='600' and metrics->>'hrTimeInZone_4'='100') then raise exception 'Activity merge failed'; end if;
end $$;
select set_config('request.jwt.claim.sub','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',true);
do $$ declare n int; begin
 if exists(select 1 from public.garmin_observations where user_id='aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa') or exists(select 1 from public.garmin_activities where user_id='aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa') then raise exception 'Cross-account read'; end if;
 update public.garmin_observations set metrics='{}' where user_id='aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'; get diagnostics n=row_count; if n<>0 then raise exception 'Cross-account update'; end if;
 delete from public.garmin_observations where user_id='aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'; get diagnostics n=row_count; if n<>0 then raise exception 'Cross-account delete'; end if;
 begin insert into public.garmin_observations(user_id,category,record_key,observed_on,source_series,metrics) values('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','wellness','v024-forbidden','2000-01-01','daily','{}'); raise exception 'Cross-account insert'; exception when insufficient_privilege then null; end;
end $$;
reset role; set local role anon;
do $$ begin begin perform 1 from public.garmin_observations; raise exception 'Anonymous read allowed'; exception when insufficient_privilege then null; end; end $$;
reset role; rollback;
select 'Archive RLS and merge checks passed; test writes rolled back' as result;
