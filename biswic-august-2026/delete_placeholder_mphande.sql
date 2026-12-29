-- delete_placeholder_mphande.sql
-- Run BEFORE creating the auth user in Supabase Dashboard.
-- This drops the audit trigger, deletes the placeholder, then recreates the trigger.
-- =============================================================================

BEGIN;

DROP TRIGGER IF EXISTS audit_log_no_update ON "AuditLog";
DROP TRIGGER IF EXISTS audit_log_no_delete ON "AuditLog";
DROP TRIGGER IF EXISTS audit_log_no_truncate ON "AuditLog";

DELETE FROM "Contribution" WHERE "memberId" IN (SELECT id FROM "User" WHERE "serviceNumber" = '105734');
DELETE FROM "Notification" WHERE "userId" IN (SELECT id FROM "User" WHERE "serviceNumber" = '105734');
DELETE FROM "AuditLog" WHERE "userId" IN (SELECT id FROM "User" WHERE "serviceNumber" = '105734');
DELETE FROM "User" WHERE "serviceNumber" = '105734';

CREATE OR REPLACE FUNCTION public.prevent_audit_log_mutation()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
begin
  RAISE EXCEPTION 'AuditLog is append-only (operation: %)', tg_op USING ERRCODE = 'P0001';
end;
$$;

DROP TRIGGER IF EXISTS audit_log_no_update ON "AuditLog";
CREATE TRIGGER audit_log_no_update
  BEFORE UPDATE ON "AuditLog"
  FOR EACH ROW EXECUTE FUNCTION public.prevent_audit_log_mutation();

DROP TRIGGER IF EXISTS audit_log_no_delete ON "AuditLog";
CREATE TRIGGER audit_log_no_delete
  BEFORE DELETE ON "AuditLog"
  FOR EACH ROW EXECUTE FUNCTION public.prevent_audit_log_mutation();

DROP TRIGGER IF EXISTS audit_log_no_truncate ON "AuditLog";
CREATE TRIGGER audit_log_no_truncate
  BEFORE TRUNCATE ON "AuditLog"
  FOR EACH STATEMENT EXECUTE FUNCTION public.prevent_audit_log_mutation();

COMMIT;
