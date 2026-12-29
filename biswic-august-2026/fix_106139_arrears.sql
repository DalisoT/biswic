-- fix_106139_arrears.sql
-- Records 3 months of K100 contributions for 106139 (LCPL Mwansa Jacob)
-- so the login "good standing" gate in auth.ts line 107-134 will let him in.
-- Idempotent: skips months that already have a contribution.
-- =============================================================================

BEGIN;

DO $$
DECLARE
  mid UUID;
  fw_id UUID;
  rec RECORD;
  cid UUID;
  b_id UUID;
  b_pct numeric;
  b_amt numeric;
BEGIN
  -- Resolve Mwansa Jacob's user id
  SELECT id INTO mid FROM "User" WHERE "serviceNumber" = '106139';
  IF mid IS NULL THEN
    RAISE EXCEPTION 'User 106139 not found';
  END IF;

  -- Get recorder (FW / Treasurer / 106759 fallback chain)
  SELECT id INTO fw_id FROM "User" WHERE "serviceNumber" = 'FW-001' LIMIT 1;
  IF fw_id IS NULL THEN SELECT id INTO fw_id FROM "User" WHERE role = 'FW' AND "isActive" = true LIMIT 1; END IF;
  IF fw_id IS NULL THEN SELECT id INTO fw_id FROM "User" WHERE role = 'TREASURER' AND "isActive" = true LIMIT 1; END IF;
  IF fw_id IS NULL THEN SELECT id INTO fw_id FROM "User" WHERE "serviceNumber" = '106759' LIMIT 1; END IF;

  -- Insert K100 for Aug, Sep, Oct 2026 (skip any that already exist)
  FOR rec IN
    SELECT * FROM (VALUES (8), (9), (10)) AS t(m)
  LOOP
    IF EXISTS (
      SELECT 1 FROM "Contribution"
      WHERE "memberId" = mid AND year = 2026 AND month = rec.m
    ) THEN
      RAISE NOTICE '106139 already has 2026-% contribution -- skipping', rec.m;
      CONTINUE;
    END IF;

    INSERT INTO "Contribution" (id, "memberId", amount, month, year, "paymentMethod",
      "receiptNumber", "receivedAt", "recordedById", "createdAt", "updatedAt")
    VALUES (gen_random_uuid(), mid, 100, rec.m, 2026, 'CASH',
      'RCT-2026-' || LPAD(rec.m::text, 2, '0') || '-106139',
      make_date(2026, rec.m, 28), fw_id, NOW(), NOW())
    RETURNING id INTO cid;

    FOR b_id, b_pct IN SELECT id, percentage FROM "Bucket"
    LOOP
      b_amt := ROUND(100 * b_pct, 2);
      UPDATE "Bucket" SET balance = balance + b_amt WHERE id = b_id;
      INSERT INTO "BucketAllocation" (id, "contributionId", "bucketId", amount)
        VALUES (gen_random_uuid(), cid, b_id, b_amt);
      INSERT INTO "BucketTransaction" (id, "bucketId", amount, type, "referenceType",
        "referenceId", "createdAt")
        VALUES (gen_random_uuid(), b_id, b_amt, 'CONTRIBUTION_ALLOCATION',
          'Contribution', cid::text, NOW());
    END LOOP;

    RAISE NOTICE 'Inserted 2026-% K100 contribution for 106139', rec.m;
  END LOOP;
END $$;

-- Verify
SELECT year, month, amount, "paymentMethod", "receiptNumber"
FROM "Contribution"
WHERE "memberId" = (SELECT id FROM "User" WHERE "serviceNumber" = '106139')
ORDER BY year, month;

SELECT code, balance FROM "Bucket" ORDER BY code;

COMMIT;
