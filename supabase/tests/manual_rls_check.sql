-- Replace BOTH placeholder UUIDs with distinct disposable test-account IDs from Auth > Users.
-- Run in SQL Editor as postgres. All writes roll back; use test accounts only.
begin;
set local role authenticated;
select set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',true);
insert into public.manual_measurements(user_id,measured_on,metric_id,value,unit) values (auth.uid(),'2000-01-01','weight',180,'lb') on conflict(user_id,measured_on,metric_id) do update set value=excluded.value;
do $$ begin
 if not exists(select 1 from public.manual_measurements where user_id=auth.uid() and measured_on='2000-01-01' and metric_id='weight') then raise exception 'Owner read failed'; end if;
end $$;
select set_config('request.jwt.claim.sub','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',true);
do $$ declare n int; begin
 if exists(select 1 from public.manual_measurements where user_id='aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa') then raise exception 'Cross-account read leak'; end if;
 update public.manual_measurements set value=181 where user_id='aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'; get diagnostics n=row_count; if n<>0 then raise exception 'Cross-account update leak'; end if;
 delete from public.manual_measurements where user_id='aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'; get diagnostics n=row_count; if n<>0 then raise exception 'Cross-account delete leak'; end if;
 begin
 insert into public.manual_measurements(user_id,measured_on,metric_id,value,unit) values ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','2000-01-02','weight',180,'lb');
 raise exception 'Cross-account insert was allowed';
 exception when insufficient_privilege then null; end;
end $$;
reset role;
set local role anon;
do $$ begin
 begin perform 1 from public.manual_measurements; raise exception 'Anonymous read allowed'; exception when insufficient_privilege then null; end;
end $$;
reset role;
rollback;
select 'Manual measurement RLS checks passed; test writes rolled back' as result;
