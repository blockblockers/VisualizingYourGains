-- Substitute two distinct disposable account UUIDs before running. No real records needed.
begin;
set local role authenticated;
select set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',true);
insert into public.garmin_activities(user_id,activity_id,activity_date,metrics) values(auth.uid(),'999999999999999999999999','2000-01-01','{}');
do $$ begin if not exists(select 1 from public.garmin_activities where activity_id='999999999999999999999999') then raise exception 'Owner read failed'; end if; end $$;
select set_config('request.jwt.claim.sub','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',true);
do $$ declare n int; begin
 if exists(select 1 from public.garmin_activities where user_id='aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa') then raise exception 'Cross-account read'; end if;
 update public.garmin_activities set sport='test' where user_id='aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'; get diagnostics n=row_count; if n<>0 then raise exception 'Cross-account update'; end if;
 delete from public.garmin_activities where user_id='aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'; get diagnostics n=row_count; if n<>0 then raise exception 'Cross-account delete'; end if;
 begin insert into public.garmin_activities(user_id,activity_id,activity_date,metrics) values('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','999999999999999999999998','2000-01-01','{}'); raise exception 'Cross-account insert'; exception when insufficient_privilege then null; end;
end $$;
reset role; set local role anon;
do $$ begin begin perform 1 from public.garmin_activities; raise exception 'Anonymous read allowed'; exception when insufficient_privilege then null; end; end $$;
reset role; rollback;
select 'Garmin RLS checks passed; test writes rolled back' as result;
