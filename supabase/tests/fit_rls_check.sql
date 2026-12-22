-- Run as postgres, after 0006. Self-contained; all synthetic users and writes rolled back.
begin;
select set_config('vyg.fit_a',gen_random_uuid()::text,true),set_config('vyg.fit_b',gen_random_uuid()::text,true);
insert into auth.users(id,email) values(current_setting('vyg.fit_a')::uuid,'vyg-fit-'||current_setting('vyg.fit_a')||'@example.invalid'),(current_setting('vyg.fit_b')::uuid,'vyg-fit-'||current_setting('vyg.fit_b')||'@example.invalid');
set local role authenticated;
select set_config('request.jwt.claim.sub',current_setting('vyg.fit_a'),true),set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('vyg.fit_a'),'role','authenticated')::text,true);
do $$ begin
 if auth.uid() is distinct from current_setting('vyg.fit_a')::uuid or not row_security_active('public.garmin_activity_details'::regclass) then raise exception 'Test identity or RLS failed'; end if;
end $$;
insert into public.garmin_activities(user_id,activity_id,activity_date,metrics) values(auth.uid(),'999999999999999999999996','2000-01-01','{}');
insert into public.garmin_activity_details(user_id,activity_id,start_utc,version,sample_count,points,laps,session) values(auth.uid(),'999999999999999999999996','2000-01-01T12:00:00Z',1,1,'[[0,100,null,null,null,null,null,null,null]]','[]','{}');
insert into public.garmin_activity_details(user_id,activity_id,start_utc,version,sample_count,points,laps,session) values(auth.uid(),'999999999999999999999996','2000-01-01T12:00:00Z',1,0,'[]','[]','{}') on conflict(user_id,activity_id) do nothing;
do $$ begin
 if not exists(select 1 from public.garmin_activity_details where user_id=auth.uid() and sample_count=1) then raise exception 'Owner read or duplicate preservation failed';end if;
 begin insert into public.garmin_activity_details(user_id,activity_id,start_utc,version,sample_count,points,laps,session) values(auth.uid(),'999999999999999999999995','2000-01-01T12:00:00Z',1,0,'[]','[]','{}');raise exception 'Unmatched detail accepted';exception when foreign_key_violation then null;end;
end $$;
select set_config('request.jwt.claim.sub',current_setting('vyg.fit_b'),true),set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('vyg.fit_b'),'role','authenticated')::text,true);
do $$ declare a uuid:=current_setting('vyg.fit_a')::uuid;n int;begin
 if auth.uid() is distinct from current_setting('vyg.fit_b')::uuid then raise exception 'Test identity B failed';end if;
 if exists(select 1 from public.garmin_activity_details where user_id=a) then raise exception 'Cross-account read';end if;
 delete from public.garmin_activity_details where user_id=a;get diagnostics n=row_count;if n<>0 then raise exception 'Cross-account delete';end if;
 begin insert into public.garmin_activity_details(user_id,activity_id,start_utc,version,sample_count,points,laps,session) values(a,'999999999999999999999996','2000-01-01T12:00:00Z',1,0,'[]','[]','{}');raise exception 'Cross-account insert';exception when insufficient_privilege then null;end;
 begin update public.garmin_activity_details set sample_count=0 where user_id=a;raise exception 'Unexpected UPDATE grant';exception when insufficient_privilege then null;end;
 insert into public.garmin_activities(user_id,activity_id,activity_date,metrics) values(auth.uid(),'999999999999999999999996','2000-01-01','{}');
 insert into public.garmin_activity_details(user_id,activity_id,start_utc,version,sample_count,points,laps,session) values(auth.uid(),'999999999999999999999996','2000-01-01T12:00:00Z',1,0,'[]','[]','{}');
 if not exists(select 1 from public.garmin_activity_details where user_id=auth.uid()) then raise exception 'B owner read failed';end if;
 delete from public.garmin_activity_details where user_id=auth.uid();get diagnostics n=row_count;if n<>1 then raise exception 'Owner delete failed';end if;
end $$;
reset role;set local role anon;
select set_config('request.jwt.claim.sub','',true),set_config('request.jwt.claims','{"role":"anon"}',true);
do $$ begin begin perform 1 from public.garmin_activity_details;raise exception 'Anonymous read allowed';exception when insufficient_privilege then null;end;end $$;
reset role;rollback;
select 'FIT detail RLS, duplicate and foreign key checks passed; test users and writes rolled back' as result;
