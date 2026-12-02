-- OPERATOR ACTION ONLY: disables opening pay, not attendance/inventory/AI or Cron.
-- Pending opening approvals become unusable; submit a fresh report after reenable.
BEGIN;
SET LOCAL lock_timeout='3s';
SET LOCAL statement_timeout='15s';
DO $disable$
DECLARE actor uuid;
BEGIN
 SELECT p.id INTO STRICT actor FROM public.profiles p JOIN auth.users u ON u.id=p.id
 WHERE p.role='owner' AND u.deleted_at IS NULL AND (u.banned_until IS NULL OR u.banned_until<=clock_timestamp());
 PERFORM public.set_whatsapp_opening_control(actor,false);
END;$disable$;
COMMIT;
SELECT enabled FROM public.whatsapp_opening_control WHERE singleton;
-- Already issued Meta requests cannot be recalled. Approved wages/audits are retained.
