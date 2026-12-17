-- Independent migration for v0.2.0. Apply in SQL Editor before beta use.
begin;
create table public.manual_measurements (
 user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
 measured_on date not null, metric_id text not null, value double precision not null, unit text not null,
 primary key(user_id,measured_on,metric_id),
 constraint valid_measurement check (
    (metric_id = 'weight' and unit = 'lb' and value between 1 and 1500)
    or (metric_id = 'fat' and unit = '%' and value between 0 and 100)
    or (metric_id = 'muscle' and unit = 'lb' and value between 0 and 1500)
    or (metric_id = 'bone' and unit = 'lb' and value between 0 and 150)
    or (metric_id = 'water' and unit = '%' and value between 0 and 100)
    or (metric_id = 'lean' and unit = 'lb' and value between 0 and 1500)
    or (metric_id = 'fatMass' and unit = 'lb' and value between 0 and 1500)
    or (metric_id = 'bmi' and unit = 'kg/m²' and value between 1 and 150)
    or (metric_id = 'visceral' and unit = 'index' and value between 0 and 1000)
    or (metric_id = 'bmr' and unit = 'kcal/day' and value between 1 and 15000)
    or (metric_id = 'bmd' and unit = 'g/cm²' and value between 0.01 and 5)
    or (metric_id = 'tape0' and unit = 'in' and value between 0.1 and 200)
    or (metric_id = 'tape1' and unit = 'in' and value between 0.1 and 200)
    or (metric_id = 'tape2' and unit = 'in' and value between 0.1 and 200)
    or (metric_id = 'tape3' and unit = 'in' and value between 0.1 and 200)
    or (metric_id = 'tape4' and unit = 'in' and value between 0.1 and 200)
    or (metric_id = 'tape5' and unit = 'in' and value between 0.1 and 200)
    or (metric_id = 'tape6' and unit = 'in' and value between 0.1 and 200)
    or (metric_id = 'tape7' and unit = 'in' and value between 0.1 and 200)
    or (metric_id = 'tape8' and unit = 'in' and value between 0.1 and 200)
    or (metric_id = 'tape9' and unit = 'in' and value between 0.1 and 200)
    or (metric_id = 'tape10' and unit = 'in' and value between 0.1 and 200)
    or (metric_id = 'tape11' and unit = 'in' and value between 0.1 and 200)
    or (metric_id = 'tape12' and unit = 'in' and value between 0.1 and 200)
    or (metric_id = 'segMuscle0' and unit = 'lb' and value between 0 and 1500)
    or (metric_id = 'segFat0' and unit = 'lb' and value between 0 and 1500)
    or (metric_id = 'segFatPct0' and unit = '%' and value between 0 and 100)
    or (metric_id = 'segMuscle1' and unit = 'lb' and value between 0 and 1500)
    or (metric_id = 'segFat1' and unit = 'lb' and value between 0 and 1500)
    or (metric_id = 'segFatPct1' and unit = '%' and value between 0 and 100)
    or (metric_id = 'segMuscle2' and unit = 'lb' and value between 0 and 1500)
    or (metric_id = 'segFat2' and unit = 'lb' and value between 0 and 1500)
    or (metric_id = 'segFatPct2' and unit = '%' and value between 0 and 100)
    or (metric_id = 'segMuscle3' and unit = 'lb' and value between 0 and 1500)
    or (metric_id = 'segFat3' and unit = 'lb' and value between 0 and 1500)
    or (metric_id = 'segFatPct3' and unit = '%' and value between 0 and 100)
    or (metric_id = 'segMuscle4' and unit = 'lb' and value between 0 and 1500)
    or (metric_id = 'segFat4' and unit = 'lb' and value between 0 and 1500)
    or (metric_id = 'segFatPct4' and unit = '%' and value between 0 and 100)
 )
);
alter table public.manual_measurements enable row level security;
revoke all on public.manual_measurements from public, anon, authenticated;
grant select,insert,update,delete on public.manual_measurements to authenticated;
create policy manual_self_select on public.manual_measurements for select to authenticated using ((select auth.uid()) = user_id);
create policy manual_self_insert on public.manual_measurements for insert to authenticated with check ((select auth.uid()) = user_id);
create policy manual_self_update on public.manual_measurements for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy manual_self_delete on public.manual_measurements for delete to authenticated using ((select auth.uid()) = user_id);
commit;
