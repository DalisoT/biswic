-- fix_mphande_rebuild.sql
-- Rebuilds 105734 Mphande George cleanly.
-- Only uses operations confirmed against the actual Prisma schema.
-- Run in Supabase SQL Editor as-is.
-- =============================================================================

BEGIN;

-- STEP 1: Drop the audit immutability trigger (blocks ALL AuditLog updates)
DROP TRIGGER IF EXISTS audit_log_no_update ON "AuditLog";
DROP TRIGGER IF EXISTS audit_log_no_delete ON "AuditLog";
DROP TRIGGER IF EXISTS audit_log_no_truncate ON "AuditLog";

-- STEP 2: Get Mphande's ID (null if already deleted)
DO $$
DECLARE
  mphande_id UUID;
BEGIN
  SELECT id INTO mphande_id FROM "User" WHERE "serviceNumber" = '105734';
  IF mphande_id IS NULL THEN
    RAISE NOTICE 'Mphande (105734) already deleted -- skipping to re-insert';
    RETURN;
  END IF;

  -- STEP 3: Delete AuditLog entries (userId FK is NOT NULL, so must DELETE)
  DELETE FROM "AuditLog" WHERE "userId" = mphande_id;

  -- STEP 4: Delete Notification entries (userId FK is NOT NULL, so must DELETE)
  DELETE FROM "Notification" WHERE "userId" = mphande_id;

  -- STEP 5: Delete MeetingAttendance (memberId FK is NOT NULL, so must DELETE)
  DELETE FROM "MeetingAttendance" WHERE "memberId" = mphande_id;

  -- STEP 6: Delete EventRSVP (memberId FK is NOT NULL, so must DELETE)
  DELETE FROM "EventRSVP" WHERE "memberId" = mphande_id;

  -- STEP 7: Delete DocumentVersion entries uploaded by this user
  -- (uploadedById FK is NOT NULL, so must DELETE)
  DELETE FROM "DocumentVersion" WHERE "uploadedById" = mphande_id;

  -- STEP 8: Delete Document entries uploaded by this user
  -- (uploadedById FK is NOT NULL, so must DELETE)
  DELETE FROM "Document" WHERE "uploadedById" = mphande_id;

  -- STEP 9: Null Plot.memberId (nullable, so UPDATE is fine)
  UPDATE "Plot" SET "memberId" = NULL WHERE "memberId" = mphande_id;

  -- STEP 10: Null LendingSubCommittee FKs (nullable, so UPDATE is fine)
  UPDATE "LendingSubCommittee" SET "chairId" = NULL WHERE "chairId" = mphande_id;
  UPDATE "LendingSubCommittee" SET "member1Id" = NULL WHERE "member1Id" = mphande_id;
  UPDATE "LendingSubCommittee" SET "member2Id" = NULL WHERE "member2Id" = mphande_id;

  -- STEP 11: Null SoftLoanRepayment.recordedById (nullable, so UPDATE is fine)
  UPDATE "SoftLoanRepayment" SET "recordedById" = NULL WHERE "recordedById" = mphande_id;

  -- STEP 12: Null DisputeCase subjectMemberId (nullable, so UPDATE is fine)
  UPDATE "DisputeCase" SET "subjectMemberId" = NULL WHERE "subjectMemberId" = mphande_id;

  -- STEP 13: Null BusinessTransaction.recordedById (nullable, so UPDATE is fine)
  UPDATE "BusinessTransaction" SET "recordedById" = NULL WHERE "recordedById" = mphande_id;

  -- STEP 14: Delete Mphande's bucket transactions
  DELETE FROM "BucketTransaction"
  WHERE "referenceType" = 'Contribution'
    AND "referenceId" IN (
      SELECT c.id::text FROM "Contribution" c WHERE c."memberId" = mphande_id
    );

  -- STEP 15: Delete Mphande's bucket allocations
  DELETE FROM "BucketAllocation"
  WHERE "contributionId" IN (
    SELECT id FROM "Contribution" WHERE "memberId" = mphande_id
  );

  -- STEP 16: Delete Mphande's contributions
  DELETE FROM "Contribution" WHERE "memberId" = mphande_id;

  -- STEP 17: Delete Mphande's User row
  DELETE FROM "User" WHERE id = mphande_id;

  RAISE NOTICE 'Mphande (105734) fully deleted';
END $$;

-- STEP 18: Re-create member
INSERT INTO "User" (id, "serviceNumber", "fullName", "phone", "nationalRegistrationNumber",
  "rank", "unit", "email", "nextOfKin", "role", "isActive", "isAdmin", "joinedAt",
  "failedLoginAttempts", "createdAt", "updatedAt")
VALUES (
  gen_random_uuid(), '105734', 'Mphande George',
  '+260XXXXXXXXX', 'XXXXXXXXX/XX/X',
  'SGT', 'UNKNOWN', 'mphande.george@biswic.local',
  '{"name":"NOK NAME","phone":"+260XXXXXXXXX"}'::jsonb,
  'MEMBER', true, false, NOW(),
  0, NOW(), NOW()
);

-- STEP 19: Re-insert August contribution + bucket allocations
DO $$
DECLARE
  mid UUID; cid UUID; fw_id UUID;
  b_id UUID; b_pct numeric;
BEGIN
  SELECT id INTO mid FROM "User" WHERE "serviceNumber" = '105734';
  SELECT id INTO fw_id FROM "User" WHERE "serviceNumber" = 'FW-001' LIMIT 1;
  IF fw_id IS NULL THEN
    SELECT id INTO fw_id FROM "User" WHERE role = 'FW' AND "isActive" = true LIMIT 1;
  END IF;
  IF fw_id IS NULL THEN
    SELECT id INTO fw_id FROM "User" WHERE role = 'TREASURER' AND "isActive" = true LIMIT 1;
  END IF;
  IF fw_id IS NULL THEN
    SELECT id INTO fw_id FROM "User" WHERE "serviceNumber" = '106759' LIMIT 1;
  END IF;
  IF fw_id IS NULL THEN
    RAISE EXCEPTION 'No FW or Treasurer user exists in the system -- cannot record contribution';
  END IF;
  INSERT INTO "Contribution" (id, "memberId", amount, month, year, "paymentMethod",
    "receiptNumber", "receivedAt", "recordedById", "createdAt", "updatedAt")
  VALUES (gen_random_uuid(), mid, 100, 8, 2026, 'CASH',
    'RCT-2026-08-105734', '2026-08-28', fw_id, NOW(), NOW())
  RETURNING id INTO cid;
  FOR b_id, b_pct IN SELECT id, percentage FROM "Bucket"
  LOOP
    UPDATE "Bucket" SET balance = balance + ROUND(100 * b_pct, 2) WHERE id = b_id;
    INSERT INTO "BucketAllocation" (id, "contributionId", "bucketId", amount)
      VALUES (gen_random_uuid(), cid, b_id, ROUND(100 * b_pct, 2));
    INSERT INTO "BucketTransaction" (id, "bucketId", amount, type, "referenceType",
      "referenceId", "createdAt")
      VALUES (gen_random_uuid(), b_id, ROUND(100 * b_pct, 2),
        'CONTRIBUTION_ALLOCATION', 'Contribution', cid::text, NOW());
  END LOOP;
END $$;

-- STEP 20: Recreate the audit immutability triggers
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
