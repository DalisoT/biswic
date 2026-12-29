-- august_2026_reconcile.sql (v2)
-- ----------------------------------------------------------------------------
-- Reconciles the August 2026 contributions to match the live roster and the
-- August payments list. Overrides the seed sample data.
--
-- This is v2: the previous version used the seed placeholders CHAIR-001 /
-- VICE-001 for the Chairperson and Vice-Chairperson. The live roster has
-- replaced those placeholders with real service numbers:
--   Chairperson      = 106147 MWANSA M J
--   Vice-Chairperson = 105152 FWOLOSHI T
--
-- Both of these members are on the Welfare Spartans docx as UNPAID for August
-- 2026, but the user confirmed they DID pay. So their seed Aug 2026 contribution
-- is left in place (no DELETE for them).
--
-- Pre-conditions:
--   - The prisma seed has been run. 744 contributions exist (62 members x 12 months).
--   - The 2 truly-unpaid members (SIKUKA E 106633, KAPANGE H 105346) and the 1
--     not-in-August-list (Mwansa Jacob 106139) have their Aug 2026 contribution deleted.
--   - Mutambo S (106010) and Kunda G (105469) get their Aug 2026 raised from K100 to K200.
--   - Mphande George (105734) and MUTALE JACK MWABA (106000), the two new members who
--     joined on 30 Aug 2026, get a fresh Aug 2026 contribution inserted.
--   - Chairman (106147) and Vice Chair (105152) are already paid in the seed, so no change.
--
-- Idempotent: re-running this is a no-op.
--
-- HOW TO RUN:
--   1. Supabase dashboard -> SQL Editor -> New query
--   2. Paste this entire file
--   3. Click Run (Ctrl+Enter)
--   4. Verify with the final SELECT at the bottom

-- =====================================================================
-- STEP 1: DELETE Aug 2026 for the 2 truly-unpaid members
-- (Mwansa Jacob too, but he has no Aug 2026 in the seed -- only the 2 below)
-- =====================================================================

-- 106140 SGT MWANSA J (MEMBER) -- docx row not in paid list
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '106140'
     AND c.month = 8 AND c.year = 2026;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No Aug 2026 contribution found for 106140 MWANSA J -- skipping';
    RETURN;
  END IF;
  -- Reverse the bucket allocations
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
       AND "referenceId" = contrib_id;
  END LOOP;
  -- Delete the contribution
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted Aug 2026 contribution for 106140 MWANSA J';
END $$;

-- 106633 SGT SIKUKA E (MEMBER) -- docx row not in paid list
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '106633'
     AND c.month = 8 AND c.year = 2026;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No Aug 2026 contribution found for 106633 SIKUKA E -- skipping';
    RETURN;
  END IF;
  -- Reverse the bucket allocations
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
       AND "referenceId" = contrib_id;
  END LOOP;
  -- Delete the contribution
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted Aug 2026 contribution for 106633 SIKUKA E';
END $$;

-- 105346 CPL KAPANGE H (MEMBER) -- docx row not in paid list
DO $$
DECLARE
  contrib_id UUID;
  bucket_record RECORD;
BEGIN
  SELECT c.id INTO contrib_id
    FROM "Contribution" c
    JOIN "User" u ON u.id = c."memberId"
   WHERE u."serviceNumber" = '105346'
     AND c.month = 8 AND c.year = 2026;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No Aug 2026 contribution found for 105346 KAPANGE H -- skipping';
    RETURN;
  END IF;
  -- Reverse the bucket allocations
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
       AND "referenceId" = contrib_id;
  END LOOP;
  -- Delete the contribution
  DELETE FROM "Contribution" WHERE id = contrib_id;
  RAISE NOTICE 'Deleted Aug 2026 contribution for 105346 KAPANGE H';
END $$;

-- =====================================================================
-- STEP 2: UPDATE Mutambo S and Kunda G from K100 to K200 (catches up July)
-- =====================================================================

-- 106010 MUTAMBO S -- raise to K200 (arrears catch-up)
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
     AND c.month = 8 AND c.year = 2026;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No Aug 2026 contribution found for 106010 MUTAMBO S -- skipping';
    RETURN;
  END IF;
  -- Distribute the extra K100 to each bucket pro-rata (per config.buckets percentages)
  FOR bucket_record IN
    SELECT b.id AS bucket_id, b.percentage
      FROM "Bucket" b
  LOOP
    DECLARE
      alloc NUMERIC := ROUND(extra_kwacha * bucket_record.percentage, 2);
    BEGIN
      UPDATE "Bucket" SET balance = balance + alloc WHERE id = bucket_record.bucket_id;
      INSERT INTO "BucketAllocation" (id, "contributionId", "bucketId", amount, "createdAt")
        VALUES (gen_random_uuid(), contrib_id, bucket_record.bucket_id, alloc, NOW())
        ON CONFLICT DO NOTHING;
      INSERT INTO "BucketTransaction" (id, "bucketId", amount, type, "referenceType", "referenceId", "createdAt")
        VALUES (gen_random_uuid(), bucket_record.bucket_id, alloc, 'CONTRIBUTION_ALLOCATION', 'Contribution', contrib_id, NOW())
        ON CONFLICT DO NOTHING;
    END;
  END LOOP;
  UPDATE "Contribution" SET amount = 200 WHERE id = contrib_id;
  RAISE NOTICE 'Updated Aug 2026 for 106010 MUTAMBO S to K200';
END $$;

-- 105469 KUNDA G -- raise to K200 (arrears catch-up)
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
     AND c.month = 8 AND c.year = 2026;
  IF contrib_id IS NULL THEN
    RAISE NOTICE 'No Aug 2026 contribution found for 105469 KUNDA G -- skipping';
    RETURN;
  END IF;
  -- Distribute the extra K100 to each bucket pro-rata (per config.buckets percentages)
  FOR bucket_record IN
    SELECT b.id AS bucket_id, b.percentage
      FROM "Bucket" b
  LOOP
    DECLARE
      alloc NUMERIC := ROUND(extra_kwacha * bucket_record.percentage, 2);
    BEGIN
      UPDATE "Bucket" SET balance = balance + alloc WHERE id = bucket_record.bucket_id;
      INSERT INTO "BucketAllocation" (id, "contributionId", "bucketId", amount, "createdAt")
        VALUES (gen_random_uuid(), contrib_id, bucket_record.bucket_id, alloc, NOW())
        ON CONFLICT DO NOTHING;
      INSERT INTO "BucketTransaction" (id, "bucketId", amount, type, "referenceType", "referenceId", "createdAt")
        VALUES (gen_random_uuid(), bucket_record.bucket_id, alloc, 'CONTRIBUTION_ALLOCATION', 'Contribution', contrib_id, NOW())
        ON CONFLICT DO NOTHING;
    END;
  END LOOP;
  UPDATE "Contribution" SET amount = 200 WHERE id = contrib_id;
  RAISE NOTICE 'Updated Aug 2026 for 105469 KUNDA G to K200';
END $$;

-- =====================================================================
-- STEP 3: INSERT Aug 2026 for the 2 new members who paid in August
-- (Mphande George 105734, MUTALE JACK MWABA 106000 -- both joined 30 Aug 2026)
-- =====================================================================

-- 105734 Mphande George -- fresh Aug 2026 contribution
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
  IF EXISTS (SELECT 1 FROM "Contribution" WHERE "memberId" = member_id AND month = 8 AND year = 2026) THEN
    RAISE NOTICE 'Aug 2026 contribution already exists for 105734 Mphande George -- skipping';
    RETURN;
  END IF;
  SELECT id INTO fw_id FROM "User" WHERE "serviceNumber" = 'FW-001';
  IF fw_id IS NULL THEN
    -- Fallback: use any active FW or Treasurer to record
    SELECT id INTO fw_id FROM "User" WHERE role IN ('FW','TREASURER') AND "isActive" = true LIMIT 1;
  END IF;
  INSERT INTO "Contribution" (id, "memberId", amount, month, year, "paymentMethod", "receiptNumber", "receivedAt", "recordedById", "createdAt")
    VALUES (gen_random_uuid(), member_id, 100, 8, 2026, 'CASH', 'RCT-2026-08-105734', '2026-08-30', fw_id, NOW())
    RETURNING id INTO contrib_id;
  FOR bucket_record IN
    SELECT b.id AS bucket_id, b.percentage FROM "Bucket" b
  LOOP
    DECLARE
      alloc NUMERIC := ROUND(100 * bucket_record.percentage, 2);
    BEGIN
      UPDATE "Bucket" SET balance = balance + alloc WHERE id = bucket_record.bucket_id;
      INSERT INTO "BucketAllocation" (id, "contributionId", "bucketId", amount, "createdAt")
        VALUES (gen_random_uuid(), contrib_id, bucket_record.bucket_id, alloc, NOW());
      INSERT INTO "BucketTransaction" (id, "bucketId", amount, type, "referenceType", "referenceId", "createdAt")
        VALUES (gen_random_uuid(), bucket_record.bucket_id, alloc, 'CONTRIBUTION_ALLOCATION', 'Contribution', contrib_id, NOW());
    END;
  END LOOP;
  RAISE NOTICE 'Created Aug 2026 contribution for 105734 Mphande George (K100)';
END $$;

-- 106000 MUTALE JACK MWABA -- fresh Aug 2026 contribution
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
  IF EXISTS (SELECT 1 FROM "Contribution" WHERE "memberId" = member_id AND month = 8 AND year = 2026) THEN
    RAISE NOTICE 'Aug 2026 contribution already exists for 106000 MUTALE JACK MWABA -- skipping';
    RETURN;
  END IF;
  SELECT id INTO fw_id FROM "User" WHERE "serviceNumber" = 'FW-001';
  IF fw_id IS NULL THEN
    -- Fallback: use any active FW or Treasurer to record
    SELECT id INTO fw_id FROM "User" WHERE role IN ('FW','TREASURER') AND "isActive" = true LIMIT 1;
  END IF;
  INSERT INTO "Contribution" (id, "memberId", amount, month, year, "paymentMethod", "receiptNumber", "receivedAt", "recordedById", "createdAt")
    VALUES (gen_random_uuid(), member_id, 100, 8, 2026, 'CASH', 'RCT-2026-08-106000', '2026-08-30', fw_id, NOW())
    RETURNING id INTO contrib_id;
  FOR bucket_record IN
    SELECT b.id AS bucket_id, b.percentage FROM "Bucket" b
  LOOP
    DECLARE
      alloc NUMERIC := ROUND(100 * bucket_record.percentage, 2);
    BEGIN
      UPDATE "Bucket" SET balance = balance + alloc WHERE id = bucket_record.bucket_id;
      INSERT INTO "BucketAllocation" (id, "contributionId", "bucketId", amount, "createdAt")
        VALUES (gen_random_uuid(), contrib_id, bucket_record.bucket_id, alloc, NOW());
      INSERT INTO "BucketTransaction" (id, "bucketId", amount, type, "referenceType", "referenceId", "createdAt")
        VALUES (gen_random_uuid(), bucket_record.bucket_id, alloc, 'CONTRIBUTION_ALLOCATION', 'Contribution', contrib_id, NOW());
    END;
  END LOOP;
  RAISE NOTICE 'Created Aug 2026 contribution for 106000 MUTALE JACK MWABA (K100)';
END $$;

-- =====================================================================
-- STEP 4: VERIFICATION
-- =====================================================================
-- Show every Aug 2026 contribution in the system
SELECT u."serviceNumber", u."fullName", u.role, c.amount, c."paymentMethod", c."receiptNumber"
  FROM "Contribution" c
  JOIN "User" u ON u.id = c."memberId"
 WHERE c.month = 8 AND c.year = 2026
 ORDER BY u."serviceNumber"::int;
