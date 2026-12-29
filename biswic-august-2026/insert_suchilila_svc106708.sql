-- insert_suchilila_svc106708.sql
-- Adds the missing July 2026 contribution for Suchilila S (svc 106708)
-- AND fixes the name spelling in the User record (currently "Siwale S").
-- Run AFTER insert_july_august_2026.sql.
-- =============================================================================

BEGIN;

-- 1. Update the User record's name to match the paper list
-- "Siwale S" -> "Suchilila S" (the user has confirmed this is the same person)
UPDATE "User" SET "fullName" = 'SUCHILILA S' WHERE "serviceNumber" = '106708';

-- 2. Insert the July 2026 contribution
DO $$
DECLARE
  mid UUID;
  fw_id UUID;
  cid UUID;
  b_id UUID;
  b_pct numeric;
  b_amt numeric;
BEGIN
  -- Get member ID
  SELECT id INTO mid FROM "User" WHERE "serviceNumber" = '106708';
  IF mid IS NULL THEN RAISE EXCEPTION 'No user with serviceNumber 106708 -- register Suchilila S first'; END IF;

  -- Skip if already inserted
  IF EXISTS (
    SELECT 1 FROM "Contribution" WHERE "memberId" = mid AND year = 2026 AND month = 7
  ) THEN
    RAISE NOTICE 'July 2026 contribution for 106708 already exists -- skipping';
  ELSE
    -- Get recorder (FW fallback chain)
    SELECT id INTO fw_id FROM "User" WHERE "serviceNumber" = 'FW-001' LIMIT 1;
    IF fw_id IS NULL THEN SELECT id INTO fw_id FROM "User" WHERE role = 'FW' AND "isActive" = true LIMIT 1; END IF;
    IF fw_id IS NULL THEN SELECT id INTO fw_id FROM "User" WHERE role = 'TREASURER' AND "isActive" = true LIMIT 1; END IF;
    IF fw_id IS NULL THEN SELECT id INTO fw_id FROM "User" WHERE "serviceNumber" = '106759' LIMIT 1; END IF;

    -- Insert contribution
    INSERT INTO "Contribution" (id, "memberId", amount, month, year, "paymentMethod",
      "receiptNumber", "receivedAt", "recordedById", "createdAt", "updatedAt")
    VALUES (gen_random_uuid(), mid, 100, 7, 2026, 'CASH',
      'RCT-2026-07-106708', '2026-07-15', fw_id, NOW(), NOW())
    RETURNING id INTO cid;

    -- Allocate to buckets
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

    RAISE NOTICE 'Inserted July 2026 contribution for Suchilila S (106708) -- K100';
  END IF;
END $$;

-- Verify
SELECT "serviceNumber", "fullName" FROM "User" WHERE "serviceNumber" = '106708';
SELECT code, balance FROM "Bucket" ORDER BY code;

COMMIT;
