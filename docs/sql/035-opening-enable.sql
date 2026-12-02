-- OPERATOR ACTION ONLY, separate activation approval required. Never run as preflight.
BEGIN;
SET LOCAL lock_timeout='3s';
SET LOCAL statement_timeout='15s';
DO $enable$
DECLARE operator_verified_new_worker boolean := false; actor uuid;
BEGIN
 IF NOT operator_verified_new_worker THEN RAISE EXCEPTION 'STOP: separately approve activation and verify the new deployment/worker, then set operator_verified_new_worker=true'; END IF;
 SELECT p.id INTO STRICT actor FROM public.profiles p JOIN auth.users u ON u.id=p.id
 WHERE p.role='owner' AND u.deleted_at IS NULL AND (u.banned_until IS NULL OR u.banned_until<=clock_timestamp());
 PERFORM public.set_whatsapp_opening_control(actor,true);
END;$enable$;
COMMIT;
SELECT enabled FROM public.whatsapp_opening_control WHERE singleton;
