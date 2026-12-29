-- insert_july_august_2026.sql
-- Inserts the 91 known July + August 2026 contributions from the paper lists.
-- Skipped: Chewe J (Jul+Aug) and Suchilila S (Jul) - service numbers unknown.
-- After this runs, bucket total = K9,800.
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
  total_alloc numeric;
BEGIN
  -- Get the recorder (FW, fallback to 106759 admin)
  SELECT id INTO fw_id FROM "User" WHERE "serviceNumber" = 'FW-001' LIMIT 1;
  IF fw_id IS NULL THEN SELECT id INTO fw_id FROM "User" WHERE role = 'FW' AND "isActive" = true LIMIT 1; END IF;
  IF fw_id IS NULL THEN SELECT id INTO fw_id FROM "User" WHERE role = 'TREASURER' AND "isActive" = true LIMIT 1; END IF;
  IF fw_id IS NULL THEN SELECT id INTO fw_id FROM "User" WHERE "serviceNumber" = '106759' LIMIT 1; END IF;
  IF fw_id IS NULL THEN RAISE EXCEPTION 'No recorder user found'; END IF;

  -- =================================================================
  -- JULY 2026 -- 47 K100 + 1 K200 (Mwansa J covers July+Aug advance)
  -- =================================================================
  FOR rec IN
    SELECT * FROM (VALUES
      ('106147', 200),  -- Sgt MWANSA M J (Chair, paid K200 advance for July + August)
      ('106302', 100),  -- SSgt NEEBA G
      ('105638', 100),  -- Sgt MAPOLISA A
      ('106759', 100),  -- Sgt TEMBO RIC
      ('104797', 100),  -- Sgt BANDA S
      ('104905', 100),  -- Sgt CHANGWE M
      ('104879', 100),  -- Sgt CHANDA C
      ('105079', 100),  -- Sgt CHISHIMBA C
      ('105370', 100),  -- SSgt KASAMBO P
      ('104760', 100),  -- Sgt AKAPELWA A
      ('104865', 100),  -- SSgt CHAMA J
      ('105257', 100),  -- SSgt KAKOMA R
      ('105358', 100),  -- Cpl KAPITA S
      ('106180', 100),  -- Sgt MWANZA W
      ('105725', 100),  -- Sgt MOONO A
      ('106481', 100),  -- Sgt PHIRI L
      ('105734', 100),  -- Sgt MPHANDE G
      ('106366', 100),  -- Sgt NKANDU R
      ('105046', 100),  -- Sgt CHIRWA J
      ('106691', 100),  -- Sgt SINYANGWE K
      ('106788', 100),  -- Sgt YASINI J
      ('105600', 100),  -- Sgt MALISHENI A
      ('106312', 100),  -- Sgt NG'OMBE B
      ('105242', 100),  -- Sgt KAFULA R
      ('104784', 100),  -- Sgt BANDA L
      ('105801', 100),  -- Sgt MKOSHA J
      ('105716', 100),  -- SSgt MKEMBA W
      ('106593', 100),  -- Sgt SIAME A
      ('106108', 100),  -- Sgt MWANDILA D
      ('106324', 100),  -- Sgt NGOMA C
      ('106641', 100),  -- Sgt SILUME K
      ('105065', 100),  -- Sgt CHISENGA A
      ('106809', 100),  -- Sgt ZULU E
      ('106075', 100),  -- Sgt MWALE K K
      ('105346', 100),  -- Cpl KAPANGE H
      ('104914', 100),  -- Sgt CHEWE D
      ('106529', 100),  -- Sgt SAKALA F
      ('105152', 100),  -- Sgt FOLOSHI T (Vice Chair)
      ('105399', 100),  -- Sgt KASONTA L
      ('105099', 100),  -- Sgt CHIWALA T
      ('105636', 100),  -- Sgt NAMAFE M
      ('104969', 100),  -- Sgt CHILAMBE P
      ('106633', 100),  -- Sgt SIKUKA E
      ('106288', 100),  -- Sgt HATEMBO N
      ('106000', 100),  -- Sgt MUTALE J
      ('105294', 100),  -- Sgt KAMANGA E
      ('106140', 100)   -- Cpl MWANSA J (paid K100 in July, again in August)
    ) AS t(svc, amt)
  LOOP
    -- Skip if already exists (idempotent)
    IF EXISTS (
      SELECT 1 FROM "Contribution" c
      JOIN "User" u ON u.id = c."memberId"
      WHERE u."serviceNumber" = rec.svc AND c.year = 2026 AND c.month = 7
    ) THEN
      CONTINUE;
    END IF;

    INSERT INTO "Contribution" (id, "memberId", amount, month, year, "paymentMethod",
      "receiptNumber", "receivedAt", "recordedById", "createdAt", "updatedAt")
    SELECT gen_random_uuid(), u.id, rec.amt, 7, 2026, 'CASH',
      'RCT-2026-07-' || rec.svc, '2026-07-15', fw_id, NOW(), NOW()
    FROM "User" u WHERE u."serviceNumber" = rec.svc
    RETURNING id INTO cid;

    -- Allocate to buckets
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
  END LOOP;

  -- =================================================================
  -- AUGUST 2026 -- 43 K100 + 2 K200 (Mutambo + Kunda catch-up)
  -- =================================================================
  FOR rec IN
    SELECT * FROM (VALUES
      ('106108', 100),  -- Sgt MWANDILA D
      ('106140', 100),  -- Cpl MWANSA JACOB
      ('106302', 100),  -- SSgt NEEBA G
      ('105152', 100),  -- Vice Chair FOLOSHI T
      ('106759', 100),  -- Sgt TEMBO R
      ('104905', 100),  -- Sgt CHANGWE M
      ('105638', 100),  -- Sgt MAPOLISA A
      -- 106147 (Chair) NOT IN AUGUST -- paid K200 in July for two months
      ('105734', 100),  -- Sgt MPHANDE G
      ('105294', 100),  -- Sgt KAMANGA E
      ('105257', 100),  -- SSgt KAKOMA R
      ('106593', 100),  -- Sgt SIAME A
      ('106075', 100),  -- Sgt MWALE K K
      ('105358', 100),  -- Sgt KAPITA S
      ('106481', 100),  -- Sgt PHIRI L
      ('106691', 100),  -- Sgt SINYANGWE K
      ('106708', 100),  -- Sgt SIWALE S
      ('104797', 100),  -- Sgt BANDA S
      ('104914', 100),  -- SSgt CHEWE D
      ('105079', 100),  -- Sgt CHISHIMBA C
      ('106180', 100),  -- Sgt MWANZA W
      ('106366', 100),  -- Sgt NKANDU R
      ('105370', 100),  -- SSgt KASAMBO P
      ('106788', 100),  -- Sgt YASINI J
      ('104865', 100),  -- SSgt CHAMA J
      ('105725', 100),  -- Sgt MOONO A
      ('106529', 100),  -- Sgt SAKALA F
      ('106324', 100),  -- Sgt NGOMA C
      ('104879', 100),  -- Sgt CHANDA C
      ('105399', 100),  -- Sgt KASONTA L
      ('106312', 100),  -- SSgt NG'OMBE B
      ('105099', 100),  -- Sgt CHIWALA T
      ('106010', 200),  -- Sgt MUTAMBO S (K200, this month + arrears)
      ('106809', 100),  -- Sgt ZULU E
      ('105716', 100),  -- SSgt MKEMBA W
      ('105046', 100),  -- Sgt CHIRWA J
      ('105469', 200),  -- Sgt KUNDA G (K200, this month + arrears)
      ('104784', 100),  -- SSgt BANDA L
      ('105801', 100),  -- Sgt MKOSHA J
      ('106641', 100),  -- Sgt SILUME K
      ('105242', 100),  -- Sgt KAFULA R
      ('105600', 100),  -- Sgt MALISHENI A
      ('105636', 100),  -- Sgt NAMAFE M
      ('104969', 100),  -- Sgt CHILAMBE P
      ('106288', 100)   -- Sgt HATEMBO N
    ) AS t(svc, amt)
  LOOP
    IF EXISTS (
      SELECT 1 FROM "Contribution" c
      JOIN "User" u ON u.id = c."memberId"
      WHERE u."serviceNumber" = rec.svc AND c.year = 2026 AND c.month = 8
    ) THEN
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
  END LOOP;

  RAISE NOTICE 'Insert complete. Verify bucket total below.';
END $$;

-- Verify
SELECT code, balance FROM "Bucket" ORDER BY code;

SELECT year, month, COUNT(*), SUM(amount) AS total
FROM "Contribution"
WHERE year = 2026
GROUP BY year, month
ORDER BY year, month;

COMMIT;
