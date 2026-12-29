-- insert_three_missing_august.sql
-- Adds the 3 missing August 2026 contributions from the updated paper list:
--   - Sgt Chisenga A (svc 105065) K100
--   - Sgt Akapelwa A (svc 104760) K100
--   - Sgt Mutale J M (svc 106000) K100
--
-- Total added: K300
--
-- Run AFTER insert_chewe_j_104916.sql.
-- =============================================================================

BEGIN;

DO $$
DECLARE
  fw_id UUID;
  rec RECORD;
  cid UUID;
  b_id UUID;
  b_pct numeric;
  b_amt numeric;
BEGIN
  -- Get recorder (FW fallback chain)
  SELECT id INTO fw_id FROM "User" WHERE "serviceNumber" = 'FW-001' LIMIT 1;
  IF fw_id IS NULL THEN SELECT id INTO fw_id FROM "User" WHERE role = 'FW' AND "isActive" = true LIMIT 1; END IF;
  IF fw_id IS NULL THEN SELECT id INTO fw_id FROM "User" WHERE role = 'TREASURER' AND "isActive" = true LIMIT 1; END IF;
  IF fw_id IS NULL THEN SELECT id INTO fw_id FROM "User" WHERE "serviceNumber" = '106759' LIMIT 1; END IF;
  IF fw_id IS NULL THEN RAISE EXCEPTION 'No recorder user found'; END IF;

  -- Insert the 3 missing August contributions
  FOR rec IN
    SELECT * FROM (VALUES
      ('105065', 100),  -- Sgt CHISENGA A
      ('104760', 100),  -- Sgt AKAPELWA A
      ('106000', 100)   -- Sgt MUTALE J M
    ) AS t(svc, amt)
  LOOP
    -- Skip if already exists
    IF EXISTS (
      SELECT 1 FROM "Contribution" c
      JOIN "User" u ON u.id = c."memberId"
      WHERE u."serviceNumber" = rec.svc AND c.year = 2026 AND c.month = 8
    ) THEN
      RAISE NOTICE 'August contribution for % already exists -- skipping', rec.svc;
      CONTINUE;
    END IF;

    INSERT INTO "Contribution" (id, "memberId", amount, month, year, "paymentMethod",
      "receiptNumber", "receivedAt", "recordedById", "createdAt", "updatedAt")
    SELECT gen_random_uuid(), u.id, rec.amt, 8, 2026, 'CASH',
      'RCT-2026-08-' || rec.svc, '2026-08-28', fw_id, NOW(), NOW()
    FROM "User" u WHERE u."serviceNumber" = rec.svc
    RETURNING id INTO cid;

    FOR b_id, b_pct IN SELECT id, percentage FROM "Bucket"
    LOOP
      b_amt := ROUND(rec.amt * b_pct, 2);
      UPDATE "Bucket" SET balance = balance + b_amt WHERE id = b_id;
      INSERT INTO "BucketAllocation" (id, "contributionId", "bucketId", amount)
        VALUES (gen_random_uuid(), cid, b_id, b_amt);
      INSERT INTO "BucketTransaction" (id, "bucketId", amount, type, "referenceType",
        "referenceId", "createdAt")
        VALUES (gen_random_uuid(), b_id, b_amt, 'CONTRIBUTION_ALLOCATION',
          'Contribution', cid::text, NOW());
    END LOOP;

    RAISE NOTICE 'Inserted August 2026 contribution for % -- K%', rec.svc, rec.amt;
  END LOOP;
END $$;

-- Verify
SELECT code, balance FROM "Bucket" ORDER BY code;
SELECT year, month, COUNT(*), SUM(amount) AS total
FROM "Contribution" WHERE year = 2026
GROUP BY year, month ORDER BY year, month;

COMMIT;
