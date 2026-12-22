-- VisualizingYourGains v0.2.4: self-contained RLS and merge test (revision 2).
-- Run as postgres in Supabase SQL Editor, all at once, after migration 0005.
-- Prefer a staging database. Two synthetic Auth users and test rows are
-- created inside this transaction only. No real users are selected or edited.
-- No password, email delivery or external API call is required.
-- If an error interrupts execution, run ROLLBACK; before retrying.
BEGIN;
SELECT set_config('vyg.test_user_a', gen_random_uuid()::text, true),
       set_config('vyg.test_user_b', gen_random_uuid()::text, true);
INSERT INTO auth.users (id, email)
VALUES (current_setting('vyg.test_user_a')::uuid, 'vyg-rls-' || current_setting('vyg.test_user_a') || '@example.invalid'),
       (current_setting('vyg.test_user_b')::uuid, 'vyg-rls-' || current_setting('vyg.test_user_b') || '@example.invalid');

SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', current_setting('vyg.test_user_a'), true),
       set_config('request.jwt.claims', jsonb_build_object('sub',current_setting('vyg.test_user_a'),'role','authenticated')::text,true);
DO $$ BEGIN
 IF auth.uid() IS DISTINCT FROM current_setting('vyg.test_user_a')::uuid OR current_user <> 'authenticated' THEN RAISE EXCEPTION 'Test identity A not established'; END IF;
 IF NOT row_security_active('public.garmin_observations'::regclass) OR NOT row_security_active('public.garmin_activities'::regclass) THEN RAISE EXCEPTION 'RLS not active for authenticated role'; END IF;
END $$;
INSERT INTO public.garmin_observations(user_id,category,record_key,observed_on,source_series,metrics)
 VALUES(auth.uid(),'wellness','v024-security-fixture','2000-01-01','daily','{"resting_hr":60,"steps":100}');
INSERT INTO public.garmin_observations(user_id,category,record_key,observed_on,source_series,metrics)
 VALUES(auth.uid(),'wellness','v024-security-fixture','2000-01-01','daily','{"resting_hr":null,"steps":0}')
 ON CONFLICT(user_id,category,record_key) DO UPDATE SET metrics=excluded.metrics;
INSERT INTO public.garmin_activities(user_id,activity_id,activity_date,metrics)
 VALUES(auth.uid(),'999999999999999999999997','2000-01-01','{"source":"garmin_api","date_basis":"source_local","distance":1000,"duration":600}');
INSERT INTO public.garmin_activities(user_id,activity_id,activity_date,metrics)
 VALUES(auth.uid(),'999999999999999999999997','2000-01-01','{"source":"garmin_archive","date_basis":"source_local","distance":null,"duration":500,"hrTimeInZone_4":100}')
 ON CONFLICT(user_id,activity_id) DO UPDATE SET metrics=excluded.metrics;
DO $$ BEGIN
 IF NOT EXISTS(SELECT 1 FROM public.garmin_observations WHERE user_id=auth.uid() AND category='wellness' AND record_key='v024-security-fixture' AND metrics->>'resting_hr'='60' AND metrics->>'steps'='0') THEN RAISE EXCEPTION 'Observation merge failed'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.garmin_activities WHERE user_id=auth.uid() AND activity_id='999999999999999999999997' AND metrics->>'distance'='1000' AND metrics->>'duration'='600' AND metrics->>'hrTimeInZone_4'='100') THEN RAISE EXCEPTION 'Activity merge failed'; END IF;
END $$;

-- Simulate the second authenticated user. Own writes must succeed; foreign rows must be inaccessible.
SELECT set_config('request.jwt.claim.sub', current_setting('vyg.test_user_b'), true),
       set_config('request.jwt.claims', jsonb_build_object('sub',current_setting('vyg.test_user_b'),'role','authenticated')::text,true);
DO $$ DECLARE a uuid := current_setting('vyg.test_user_a')::uuid; n int; BEGIN
 IF auth.uid() IS DISTINCT FROM current_setting('vyg.test_user_b')::uuid THEN RAISE EXCEPTION 'Test identity B not established'; END IF;
 INSERT INTO public.garmin_observations(user_id,category,record_key,observed_on,source_series,metrics) VALUES(auth.uid(),'wellness','v024-security-fixture','2000-01-01','daily','{"steps":42}');
 INSERT INTO public.garmin_activities(user_id,activity_id,activity_date,metrics) VALUES(auth.uid(),'999999999999999999999997','2000-01-01','{"distance":42}');
 IF NOT EXISTS(SELECT 1 FROM public.garmin_observations WHERE user_id=auth.uid() AND record_key='v024-security-fixture' AND metrics->>'steps'='42') OR NOT EXISTS(SELECT 1 FROM public.garmin_activities WHERE user_id=auth.uid() AND activity_id='999999999999999999999997' AND metrics->>'distance'='42') THEN RAISE EXCEPTION 'Account B own read failed'; END IF;
 IF EXISTS(SELECT 1 FROM public.garmin_observations WHERE user_id=a) OR EXISTS(SELECT 1 FROM public.garmin_activities WHERE user_id=a) THEN RAISE EXCEPTION 'Cross-account read'; END IF;
 UPDATE public.garmin_observations SET metrics='{}' WHERE user_id=a AND record_key='v024-security-fixture'; GET DIAGNOSTICS n=ROW_COUNT; IF n<>0 THEN RAISE EXCEPTION 'Cross-account observation update'; END IF;
 UPDATE public.garmin_activities SET metrics='{}' WHERE user_id=a AND activity_id='999999999999999999999997'; GET DIAGNOSTICS n=ROW_COUNT; IF n<>0 THEN RAISE EXCEPTION 'Cross-account activity update'; END IF;
 DELETE FROM public.garmin_observations WHERE user_id=a AND record_key='v024-security-fixture'; GET DIAGNOSTICS n=ROW_COUNT; IF n<>0 THEN RAISE EXCEPTION 'Cross-account observation delete'; END IF;
 DELETE FROM public.garmin_activities WHERE user_id=a AND activity_id='999999999999999999999997'; GET DIAGNOSTICS n=ROW_COUNT; IF n<>0 THEN RAISE EXCEPTION 'Cross-account activity delete'; END IF;
 BEGIN INSERT INTO public.garmin_observations(user_id,category,record_key,observed_on,source_series,metrics) VALUES(a,'wellness','v024-forbidden','2000-01-01','daily','{}'); RAISE EXCEPTION 'Cross-account observation insert'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 BEGIN INSERT INTO public.garmin_activities(user_id,activity_id,activity_date,metrics) VALUES(a,'999999999999999999999998','2000-01-01','{}'); RAISE EXCEPTION 'Cross-account activity insert'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 -- Verify own deletes remain allowed.
 DELETE FROM public.garmin_observations WHERE user_id=auth.uid() AND record_key='v024-security-fixture'; GET DIAGNOSTICS n=ROW_COUNT; IF n<>1 THEN RAISE EXCEPTION 'Owner observation delete failed'; END IF;
 DELETE FROM public.garmin_activities WHERE user_id=auth.uid() AND activity_id='999999999999999999999997'; GET DIAGNOSTICS n=ROW_COUNT; IF n<>1 THEN RAISE EXCEPTION 'Owner activity delete failed'; END IF;
END $$;

RESET ROLE;
SET LOCAL ROLE anon;
SELECT set_config('request.jwt.claim.sub','',true), set_config('request.jwt.claims','{"role":"anon"}',true);
DO $$ BEGIN
 IF auth.uid() IS NOT NULL OR current_user <> 'anon' THEN RAISE EXCEPTION 'Anonymous identity not established'; END IF;
 BEGIN PERFORM 1 FROM public.garmin_observations WHERE user_id=current_setting('vyg.test_user_a')::uuid; RAISE EXCEPTION 'Anonymous observation SELECT grant allowed'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 BEGIN PERFORM 1 FROM public.garmin_activities WHERE user_id=current_setting('vyg.test_user_a')::uuid; RAISE EXCEPTION 'Anonymous activity SELECT grant allowed'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
ROLLBACK;
SELECT 'Archive RLS and merge checks passed; test users and writes rolled back' AS result;
