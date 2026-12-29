-- fix_cpl_mwansa_j_advance.sql
-- Corrects the Mwansa J / Chairman confusion:
--   - Cpl Mwansa J (svc 106140) paid K200 in July (advance for July + August)
--   - Chairman (svc 106147) paid K100 in July (regular, NOT advance)
--   - Cpl Mwansa J (svc 106140) did NOT pay in August (already covered by July advance)
--   - Chairman (svc 106147) paid K100 in August (per updated paper)
--
-- Run AFTER the 4 main insert scripts.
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
  -- ==============================
  -- CPL MWANSA J (svc 106140)
  -- ==============================
  -- Find his id
  SELECT id INTO member_id FROM "User" WHERE "serviceNumber" = '106140';
  IF member_id IS NULL THEN RAISE EXCEPTION '106140 not found'; END IF;

  -- Get his July contribution
  SELECT id, amount INTO july_id, july_amt
  FROM "Contribution"
  WHERE "memberId" = member_id AND year = 2026 AND month = 7;

  -- Remove his August contribution (paid in advance)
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
    RAISE NOTICE 'Removed August 2026 contribution for 106140 (Cpl Mwansa J, paid advance)';
  END IF;

  -- Upgrade his July from K100 to K200
  IF july_id IS NOT NULL AND july_amt = 100 THEN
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
    RAISE NOTICE 'Updated July 2026 contribution for 106140 (Cpl Mwansa J) from K100 to K200';
  END IF;

  -- ==============================
  -- CHAIRMAN (svc 106147)
  -- ==============================
  SELECT id INTO member_id FROM "User" WHERE "serviceNumber" = '106147';
  IF member_id IS NULL THEN RAISE EXCEPTION '106147 not found'; END IF;

  -- Get his July contribution
  SELECT id, amount INTO july_id, july_amt
  FROM "Contribution"
  WHERE "memberId" = member_id AND year = 2026 AND month = 7;

  -- Downgrade his July from K200 to K100
  IF july_id IS NOT NULL AND july_amt = 200 THEN
    -- Remove the 6 extra bucket allocations/transactions for the K100 catch-up portion
    -- (The K200 contribution has 6 allocation rows; the K100 catch-up portion added 6 more)
    DELETE FROM "BucketAllocation" WHERE "contributionId" = july_id;
    DELETE FROM "BucketTransaction" WHERE "referenceType" = 'Contribution' AND "referenceId" = july_id::text;

    -- Recompute K100 allocations fresh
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
    UPDATE "Contribution" SET amount = 100 WHERE id = july_id;
    RAISE NOTICE 'Updated July 2026 contribution for 106147 (Chairman) from K200 to K100';
  END IF;

  -- Add his August contribution (he pays K100 in August per updated paper)
  SELECT id INTO aug_id FROM "Contribution"
  WHERE "memberId" = member_id AND year = 2026 AND month = 8;

  IF aug_id IS NULL THEN
    -- Get recorder
    DECLARE fw_id UUID;
    BEGIN
      SELECT id INTO fw_id FROM "User" WHERE "serviceNumber" = 'FW-001' LIMIT 1;
      IF fw_id IS NULL THEN SELECT id INTO fw_id FROM "User" WHERE role = 'FW' AND "isActive" = true LIMIT 1; END IF;
      IF fw_id IS NULL THEN SELECT id INTO fw_id FROM "User" WHERE role = 'TREASURER' AND "isActive" = true LIMIT 1; END IF;
      IF fw_id IS NULL THEN SELECT id INTO fw_id FROM "User" WHERE "serviceNumber" = '106759' LIMIT 1; END IF;

      INSERT INTO "Contribution" (id, "memberId", amount, month, year, "paymentMethod",
        "receiptNumber", "receivedAt", "recordedById", "createdAt", "updatedAt")
      VALUES (gen_random_uuid(), member_id, 100, 8, 2026, 'CASH',
        'RCT-2026-08-106147', '2026-08-28', fw_id, NOW(), NOW())
      RETURNING id INTO aug_id;

      FOR b_id, b_pct IN SELECT id, percentage FROM "Bucket"
      LOOP
        b_amt := ROUND(100 * b_pct, 2);
        UPDATE "Bucket" SET balance = balance + b_amt WHERE id = b_id;
        INSERT INTO "BucketAllocation" (id, "contributionId", "bucketId", amount)
          VALUES (gen_random_uuid(), aug_id, b_id, b_amt);
        INSERT INTO "BucketTransaction" (id, "bucketId", amount, type, "referenceType",
          "referenceId", "createdAt")
          VALUES (gen_random_uuid(), b_id, b_amt, 'CONTRIBUTION_ALLOCATION',
            'Contribution', aug_id::text, NOW());
      END LOOP;
      RAISE NOTICE 'Added August 2026 contribution for 106147 (Chairman) at K100';
    END;
  END IF;
END $$;

-- Verify
SELECT "serviceNumber", "fullName" FROM "User"
WHERE "serviceNumber" IN ('106140', '106147');

SELECT u."serviceNumber", u."fullName", c.year, c.month, c.amount FROM "Contribution" c
JOIN "User" u ON u.id = c."memberId"
WHERE u."serviceNumber" IN ('106140', '106147')
  AND c.year = 2026
ORDER BY u."serviceNumber", c.month;

SELECT code, balance FROM "Bucket" ORDER BY code;
SELECT year, month, COUNT(*), SUM(amount) AS total
FROM "Contribution" WHERE year = 2026 GROUP BY year, month ORDER BY year, month;

COMMIT;
