-- fix_mwansa_mj_advance.sql
-- Corrects Sgt Mwansa M J (Chairman, svc 106147):
--   - July contribution: K100 -> K200 (paid advance for August)
--   - August contribution: REMOVED (already covered)
-- Run AFTER insert_chewe_j_104916.sql.
-- =============================================================================

BEGIN;

DO $$
DECLARE
  member_id UUID;
  july_id UUID;
  july_amt numeric;
  aug_id UUID;
  b_id UUID;
  b_pct numeric;
  b_amt numeric;
BEGIN
  -- Find 106147's user id
  SELECT id INTO member_id FROM "User" WHERE "serviceNumber" = '106147';
  IF member_id IS NULL THEN RAISE EXCEPTION '106147 not found'; END IF;

  -- Get their July contribution
  SELECT id, amount INTO july_id, july_amt
  FROM "Contribution"
  WHERE "memberId" = member_id AND year = 2026 AND month = 7;

  IF july_id IS NULL THEN
    RAISE EXCEPTION 'No July 2026 contribution for 106147 -- need to re-run insert_july_august_2026.sql first';
  END IF;

  -- Delete their August contribution if it exists
  SELECT id INTO aug_id FROM "Contribution"
  WHERE "memberId" = member_id AND year = 2026 AND month = 8;

  IF aug_id IS NOT NULL THEN
    FOR b_id, b_amt IN
      SELECT "bucketId", amount FROM "BucketAllocation" WHERE "contributionId" = aug_id
    LOOP
      UPDATE "Bucket" SET balance = balance - b_amt WHERE id = b_id;
    END LOOP;
    DELETE FROM "BucketAllocation" WHERE "contributionId" = aug_id;
    DELETE FROM "BucketTransaction" WHERE "referenceType" = 'Contribution' AND "referenceId" = aug_id::text;
    DELETE FROM "Contribution" WHERE id = aug_id;
    RAISE NOTICE 'Removed August 2026 contribution for 106147 (paid in advance)';
  END IF;

  -- Upgrade July from K100 to K200 (add K100 to each bucket)
  IF july_amt = 100 THEN
    FOR b_id, b_pct IN SELECT id, percentage FROM "Bucket"
    LOOP
      b_amt := ROUND(100 * b_pct, 2);
      UPDATE "Bucket" SET balance = balance + b_amt WHERE id = b_id;
      INSERT INTO "BucketAllocation" (id, "contributionId", "bucketId", amount)
        VALUES (gen_random_uuid(), july_id, b_id, b_amt);
      INSERT INTO "BucketTransaction" (id, "bucketId", amount, type, "referenceType",
        "referenceId", "createdAt")
        VALUES (gen_random_uuid(), b_id, b_amt, 'CONTRIBUTION_ALLOCATION',
          'Contribution', july_id::text, NOW());
    END LOOP;
    UPDATE "Contribution" SET amount = 200 WHERE id = july_id;
    RAISE NOTICE 'Updated July 2026 contribution for 106147 from K100 to K200';
  ELSE
    RAISE NOTICE 'July 2026 contribution for 106147 is already at K% (skipping)', july_amt;
  END IF;
END $$;

-- Verify
SELECT "serviceNumber", "fullName" FROM "User" WHERE "serviceNumber" = '106147';
SELECT year, month, amount FROM "Contribution"
WHERE "memberId" = (SELECT id FROM "User" WHERE "serviceNumber" = '106147')
  AND year = 2026 ORDER BY month;
SELECT code, balance FROM "Bucket" ORDER BY code;

COMMIT;
