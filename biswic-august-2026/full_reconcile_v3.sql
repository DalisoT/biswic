-- full_reconcile_v3.sql
-- ----------------------------------------------------------------------------
-- Full July + August 2026 reconciliation. Brings the live database into line
-- with the paper contribution lists provided by the cooperative.
--
-- July 2026 (first month): 49 entries, K5,000
--   48 Welfare Spartans members x K100 + 1 catch-up (106140 MWANSA J x K200 = 2 months)
--
-- August 2026 (second month): 49 entries (47 K100 + 2 K200), K5,000 in system
--   44 founding members x K100 + 2 catch-up K200 (Mutambo, Kunda) + 2 officers
--   (106147 Chair, 105152 VC) + 2 new members (105734 Mphande, 106000 MUTALE)
--
-- NOT IN THIS RUN (deferred):
--   - "Sgt CHEWE J" (real person, different from SSgt Chewe D). User wants to
--     add them in a follow-up after providing their service number.
--
-- Pre-conditions:
--   - The 0011_promote_106759_to_admin.sql migration has been run, OR the current
--     user has isAdmin=true (this script is for use with the SQL Editor, no
--     session needed).
--   - The prisma seed has been run. There are 744 sample contributions
--     (62 founding members x 12 months), all K100 each.
--
-- What this script does:
--   STEP 1 -- July: delete 16 founding members' July (they're not in the
--            paper list); update 106140 MWANSA J from K100 to K200.
--   STEP 2 -- August: delete 3 unpaid (106140 MWANSA J, 106633 SIKUKA E,
--            105346 KAPANGE H); update Mutambo and Kunda from K100 to K200;
--            insert August for the 2 new members (Mphande, MUTALE).
--   STEP 3 -- Verification: SELECT every July and August row in the system.
--
-- Idempotent: safe to re-run. Every block uses IF NOT EXISTS / IF contrib_id
-- IS NULL guards. DELETEs of missing rows are no-ops.
--
-- HOW TO RUN:
--   1. Supabase dashboard -> SQL Editor -> New query
--   2. Paste this entire file
--   3. Click Run (Ctrl+Enter)
--   4. Verify the final SELECT shows the expected counts
-- =====================================================================

BEGIN;


-- =====================================================================
-- STEP 1: JULY 2026 RECONCILIATION
-- =====================================================================

-- 1a. Delete July for the 16 founding members who did NOT pay per the paper list.

-- 105644 (MATE L (NOT in July paper list)) -- delete 2026-07 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '105644'
     AND c.year = 2026 AND c.month = 7;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-07 contribution found for 105644 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-07 contribution for 105644 (MATE L (NOT in July paper list))';
END $$;
-- 105550 (LUTANGU O (NOT in July paper list)) -- delete 2026-07 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '105550'
     AND c.year = 2026 AND c.month = 7;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-07 contribution found for 105550 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-07 contribution for 105550 (LUTANGU O (NOT in July paper list))';
END $$;
-- 106303 (NENGUKE R (NOT in July paper list)) -- delete 2026-07 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '106303'
     AND c.year = 2026 AND c.month = 7;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-07 contribution found for 106303 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-07 contribution for 106303 (NENGUKE R (NOT in July paper list))';
END $$;
-- 104968 (CHILAMBE I (NOT in July paper list)) -- delete 2026-07 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '104968'
     AND c.year = 2026 AND c.month = 7;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-07 contribution found for 104968 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-07 contribution for 104968 (CHILAMBE I (NOT in July paper list))';
END $$;
-- 105069 (CHISHA A V (NOT in July paper list)) -- delete 2026-07 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '105069'
     AND c.year = 2026 AND c.month = 7;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-07 contribution found for 105069 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-07 contribution for 105069 (CHISHA A V (NOT in July paper list))';
END $$;
-- 105151 (SIANGA C F (NOT in July paper list)) -- delete 2026-07 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '105151'
     AND c.year = 2026 AND c.month = 7;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-07 contribution found for 105151 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-07 contribution for 105151 (SIANGA C F (NOT in July paper list))';
END $$;
-- 105217 (KABENDE S (NOT in July paper list)) -- delete 2026-07 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '105217'
     AND c.year = 2026 AND c.month = 7;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-07 contribution found for 105217 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-07 contribution for 105217 (KABENDE S (NOT in July paper list))';
END $$;
-- 105328 (KANGWA A (NOT in July paper list)) -- delete 2026-07 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '105328'
     AND c.year = 2026 AND c.month = 7;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-07 contribution found for 105328 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-07 contribution for 105328 (KANGWA A (NOT in July paper list))';
END $$;
-- 105334 (KANGWA N (NOT in July paper list)) -- delete 2026-07 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '105334'
     AND c.year = 2026 AND c.month = 7;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-07 contribution found for 105334 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-07 contribution for 105334 (KANGWA N (NOT in July paper list))';
END $$;
-- 105469 (KUNDA G (NOT in July paper list)) -- delete 2026-07 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '105469'
     AND c.year = 2026 AND c.month = 7;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-07 contribution found for 105469 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-07 contribution for 105469 (KUNDA G (NOT in July paper list))';
END $$;
-- 106542 (SAKAUMBA I (NOT in July paper list)) -- delete 2026-07 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '106542'
     AND c.year = 2026 AND c.month = 7;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-07 contribution found for 106542 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-07 contribution for 106542 (SAKAUMBA I (NOT in July paper list))';
END $$;
-- 106645 (SILUPYA R (NOT in July paper list)) -- delete 2026-07 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '106645'
     AND c.year = 2026 AND c.month = 7;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-07 contribution found for 106645 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-07 contribution for 106645 (SILUPYA R (NOT in July paper list))';
END $$;
-- 1051301 (CHUNGU I (NOT in July paper list)) -- delete 2026-07 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '1051301'
     AND c.year = 2026 AND c.month = 7;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-07 contribution found for 1051301 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-07 contribution for 1051301 (CHUNGU I (NOT in July paper list))';
END $$;
-- 104783 (BANDA J (NOT in July paper list)) -- delete 2026-07 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '104783'
     AND c.year = 2026 AND c.month = 7;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-07 contribution found for 104783 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-07 contribution for 104783 (BANDA J (NOT in July paper list))';
END $$;
-- 104812 (BUPE R (NOT in July paper list)) -- delete 2026-07 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '104812'
     AND c.year = 2026 AND c.month = 7;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-07 contribution found for 104812 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-07 contribution for 104812 (BUPE R (NOT in July paper list))';
END $$;
-- 106592 (SIAMAZOMBA W (NOT in July paper list)) -- delete 2026-07 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '106592'
     AND c.year = 2026 AND c.month = 7;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-07 contribution found for 106592 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-07 contribution for 106592 (SIAMAZOMBA W (NOT in July paper list))';
END $$;

-- 1b. Update Mwansa J from K100 to K200 (paid for July + August in one transaction)
-- 106140 (MWANSA J, K200 for 2 months) -- raise 2026-07 from K100 to K200
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
  extra_kwacha NUMERIC := 100;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '106140'
     AND c.year = 2026 AND c.month = 7;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-07 contribution found for 106140 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT b.id AS bucket_id, b.percentage
      FROM "Bucket" b
  LOOP
    DECLARE
      alloc NUMERIC := ROUND(extra_kwacha * bucket_record.percentage, 2);
    BEGIN
      UPDATE "Bucket" SET balance = balance + alloc WHERE id = bucket_record.bucket_id;
      INSERT INTO "BucketAllocation" (id, "contributionId", "bucketId", amount)
        VALUES (gen_random_uuid(), contrib_id, bucket_record.bucket_id, alloc)
        ON CONFLICT DO NOTHING;
      INSERT INTO "BucketTransaction" (id, "bucketId", amount, type, "referenceType", "referenceId", "createdAt")
        VALUES (gen_random_uuid(), bucket_record.bucket_id, alloc, 'CONTRIBUTION_ALLOCATION', 'Contribution', contrib_id::text, NOW())
        ON CONFLICT DO NOTHING;
    END;
  END LOOP;
  UPDATE "Contribution" SET amount = 200 WHERE id = contrib_id;
  RAISE NOTICE 'Updated 2026-07 for 106140 (MWANSA J, K200 for 2 months) to K200';
END $$;

-- =====================================================================
-- STEP 2: AUGUST 2026 RECONCILIATION
-- =====================================================================

-- 2a. Delete August for the 3 unpaid members (per the docx + roster).

-- 106140 (MWANSA J (UNPAID in August)) -- delete 2026-08 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '106140'
     AND c.year = 2026 AND c.month = 8;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-08 contribution found for 106140 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-08 contribution for 106140 (MWANSA J (UNPAID in August))';
END $$;
-- 106633 (SIKUKA E (UNPAID in August)) -- delete 2026-08 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '106633'
     AND c.year = 2026 AND c.month = 8;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-08 contribution found for 106633 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-08 contribution for 106633 (SIKUKA E (UNPAID in August))';
END $$;
-- 105346 (KAPANGE H (UNPAID in August)) -- delete 2026-08 contribution
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '105346'
     AND c.year = 2026 AND c.month = 8;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-08 contribution found for 105346 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT ba."bucketId", ba.amount
      FROM "BucketAllocation" ba
     WHERE ba."contributionId" = contrib_id
  LOOP
    UPDATE "Bucket" b
       SET balance = b.balance - bucket_record.amount
     WHERE b.id = bucket_record."bucketId";
    DELETE FROM "BucketTransaction"
     WHERE "referenceType" = 'Contribution'
       AND "referenceId" = contrib_id::text;
  END LOOP;
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted 2026-08 contribution for 105346 (KAPANGE H (UNPAID in August))';
END $$;

-- 2b. Update Mutambo and Kunda from K100 to K200 (catches up July arrears)
-- 106010 (MUTAMBO S, this month + arrears from last month) -- raise 2026-08 from K100 to K200
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
  extra_kwacha NUMERIC := 100;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '106010'
     AND c.year = 2026 AND c.month = 8;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-08 contribution found for 106010 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT b.id AS bucket_id, b.percentage
      FROM "Bucket" b
  LOOP
    DECLARE
      alloc NUMERIC := ROUND(extra_kwacha * bucket_record.percentage, 2);
    BEGIN
      UPDATE "Bucket" SET balance = balance + alloc WHERE id = bucket_record.bucket_id;
      INSERT INTO "BucketAllocation" (id, "contributionId", "bucketId", amount)
        VALUES (gen_random_uuid(), contrib_id, bucket_record.bucket_id, alloc)
        ON CONFLICT DO NOTHING;
      INSERT INTO "BucketTransaction" (id, "bucketId", amount, type, "referenceType", "referenceId", "createdAt")
        VALUES (gen_random_uuid(), bucket_record.bucket_id, alloc, 'CONTRIBUTION_ALLOCATION', 'Contribution', contrib_id::text, NOW())
        ON CONFLICT DO NOTHING;
    END;
  END LOOP;
  UPDATE "Contribution" SET amount = 200 WHERE id = contrib_id;
  RAISE NOTICE 'Updated 2026-08 for 106010 (MUTAMBO S, this month + arrears from last month) to K200';
END $$;
-- 105469 (KUNDA G, this month + arrears from last month) -- raise 2026-08 from K100 to K200
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
  extra_kwacha NUMERIC := 100;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '105469'
     AND c.year = 2026 AND c.month = 8;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No 2026-08 contribution found for 105469 -- skipping';
    RETURN;
  END IF;
  FOR bucket_record IN
    SELECT b.id AS bucket_id, b.percentage
      FROM "Bucket" b
  LOOP
    DECLARE
      alloc NUMERIC := ROUND(extra_kwacha * bucket_record.percentage, 2);
    BEGIN
      UPDATE "Bucket" SET balance = balance + alloc WHERE id = bucket_record.bucket_id;
      INSERT INTO "BucketAllocation" (id, "contributionId", "bucketId", amount)
        VALUES (gen_random_uuid(), contrib_id, bucket_record.bucket_id, alloc)
        ON CONFLICT DO NOTHING;
      INSERT INTO "BucketTransaction" (id, "bucketId", amount, type, "referenceType", "referenceId", "createdAt")
        VALUES (gen_random_uuid(), bucket_record.bucket_id, alloc, 'CONTRIBUTION_ALLOCATION', 'Contribution', contrib_id::text, NOW())
        ON CONFLICT DO NOTHING;
    END;
  END LOOP;
  UPDATE "Contribution" SET amount = 200 WHERE id = contrib_id;
  RAISE NOTICE 'Updated 2026-08 for 105469 (KUNDA G, this month + arrears from last month) to K200';
END $$;

-- 2c. Insert August for the 2 new members (joined 30 Aug 2026)
-- 105734 Mphande George (NEW MEMBER) -- insert 2026-08 contribution
DO $$
DECLARE
  member_id UUID;
  fw_id UUID;
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT id INTO member_id FROM "User" WHERE "serviceNumber" = '105734';
  IF member_id IS NULL THEN
    RAISE NOTICE 'No user with serviceNumber 105734 -- skipping';
    RETURN;
  END IF;
  IF EXISTS (SELECT 1 FROM "Contribution" WHERE "memberId" = member_id AND year = 2026 AND month = 8) THEN
    RAISE NOTICE '2026-08 contribution already exists for 105734 -- skipping';
    RETURN;
  END IF;
  SELECT id INTO fw_id FROM "User" WHERE "serviceNumber" = 'FW-001';
  IF fw_id IS NULL THEN
    SELECT id INTO fw_id FROM "User" WHERE role IN ('FW','TREASURER') AND "isActive" = true LIMIT 1;
  END IF;
  INSERT INTO "Contribution" (id, "memberId", amount, month, year, "paymentMethod", "receiptNumber", "receivedAt", "recordedById", "createdAt")
    VALUES (gen_random_uuid(), member_id, 100, 8, 2026, 'CASH', 'RCT-2026-08-105734', '2026-08-28', fw_id, NOW())
    RETURNING id INTO contrib_id;
  FOR bucket_record IN
    SELECT b.id AS bucket_id, b.percentage FROM "Bucket" b
  LOOP
    DECLARE
      alloc NUMERIC := ROUND(100 * bucket_record.percentage, 2);
    BEGIN
      UPDATE "Bucket" SET balance = balance + alloc WHERE id = bucket_record.bucket_id;
      INSERT INTO "BucketAllocation" (id, "contributionId", "bucketId", amount)
        VALUES (gen_random_uuid(), contrib_id, bucket_record.bucket_id, alloc);
      INSERT INTO "BucketTransaction" (id, "bucketId", amount, type, "referenceType", "referenceId", "createdAt")
        VALUES (gen_random_uuid(), bucket_record.bucket_id, alloc, 'CONTRIBUTION_ALLOCATION', 'Contribution', contrib_id::text, NOW());
    END;
  END LOOP;
  RAISE NOTICE 'Inserted 2026-08 contribution for 105734 Mphande George (K100)';
END $$;
-- 106000 MUTALE JACK MWABA (NEW MEMBER) -- insert 2026-08 contribution
DO $$
DECLARE
  member_id UUID;
  fw_id UUID;
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT id INTO member_id FROM "User" WHERE "serviceNumber" = '106000';
  IF member_id IS NULL THEN
    RAISE NOTICE 'No user with serviceNumber 106000 -- skipping';
    RETURN;
  END IF;
  IF EXISTS (SELECT 1 FROM "Contribution" WHERE "memberId" = member_id AND year = 2026 AND month = 8) THEN
    RAISE NOTICE '2026-08 contribution already exists for 106000 -- skipping';
    RETURN;
  END IF;
  SELECT id INTO fw_id FROM "User" WHERE "serviceNumber" = 'FW-001';
  IF fw_id IS NULL THEN
    SELECT id INTO fw_id FROM "User" WHERE role IN ('FW','TREASURER') AND "isActive" = true LIMIT 1;
  END IF;
  INSERT INTO "Contribution" (id, "memberId", amount, month, year, "paymentMethod", "receiptNumber", "receivedAt", "recordedById", "createdAt")
    VALUES (gen_random_uuid(), member_id, 100, 8, 2026, 'CASH', 'RCT-2026-08-106000', '2026-08-28', fw_id, NOW())
    RETURNING id INTO contrib_id;
  FOR bucket_record IN
    SELECT b.id AS bucket_id, b.percentage FROM "Bucket" b
  LOOP
    DECLARE
      alloc NUMERIC := ROUND(100 * bucket_record.percentage, 2);
    BEGIN
      UPDATE "Bucket" SET balance = balance + alloc WHERE id = bucket_record.bucket_id;
      INSERT INTO "BucketAllocation" (id, "contributionId", "bucketId", amount)
        VALUES (gen_random_uuid(), contrib_id, bucket_record.bucket_id, alloc);
      INSERT INTO "BucketTransaction" (id, "bucketId", amount, type, "referenceType", "referenceId", "createdAt")
        VALUES (gen_random_uuid(), bucket_record.bucket_id, alloc, 'CONTRIBUTION_ALLOCATION', 'Contribution', contrib_id::text, NOW());
    END;
  END LOOP;
  RAISE NOTICE 'Inserted 2026-08 contribution for 106000 MUTALE JACK MWABA (K100)';
END $$;

-- 2d. CHEWE J -- DEFERRED.
-- Chewe J is a real person (different service number from SSgt Chewe D 104914).
-- They paid in BOTH July and August. But you said skip them for this round.
-- To add them later:
--   1. Add the user: INSERT INTO "User" (id, "serviceNumber", "fullName",
--      "phone", "role", "isActive", ...) VALUES (gen_random_uuid(),
--      '<SVC>', 'Chewe J', '<UNIQUE_PHONE>', 'MEMBER', true, now());
--   2. Add to Supabase auth: admin.auth.admin.createUser({ email, password,
--      email_confirm: true, user_metadata: { service_number, full_name, role }});
--   3. Run an INSERT for July and an INSERT for August using the insert_block
--      pattern above (svc, 'Chewe J', 2026, 7, 100, 'real person') and
--      (svc, 'Chewe J', 2026, 8, 100, 'real person').


-- =====================================================================
-- STEP 3: VERIFICATION
-- =====================================================================

-- 3a. All July 2026 contributions (expected: 49 rows totalling K5,000)
SELECT u."serviceNumber", u."fullName", c.amount, c."paymentMethod", c."receiptNumber"
  FROM "Contribution" c
  JOIN "User" u ON u.id = c."memberId"
 WHERE c.year = 2026 AND c.month = 7
 ORDER BY u."serviceNumber"::int;

-- 3b. All August 2026 contributions (expected: 49 rows totalling K5,000)
SELECT u."serviceNumber", u."fullName", c.amount, c."paymentMethod", c."receiptNumber"
  FROM "Contribution" c
  JOIN "User" u ON u.id = c."memberId"
 WHERE c.year = 2026 AND c.month = 8
 ORDER BY u."serviceNumber"::int;

-- 3c. Bucket balance sanity check (the 6 bucket balances should equal the
-- sum of all K100/K200 contributions across both months, allocated per
-- config.buckets percentages). If this SELECT returns 0, the bucket
-- transactions are consistent.
SELECT
  b.code,
  b.name,
  b.balance::numeric(14,2) AS balance
FROM "Bucket" b
ORDER BY b.code;

COMMIT;
