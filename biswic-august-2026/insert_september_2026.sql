-- insert_september_2026.sql
-- Inserts the September 2026 contributions from the Welfare Warriors paper list.
-- Total: 39 entries = K4,100
--   38 K100 entries + 1 K300 catch-up (Chama J 104865, for 3 months)
-- Run AFTER the August scripts.
-- Idempotent: skips entries that already exist.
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

  -- Insert 39 September contributions
  FOR rec IN
    SELECT * FROM (VALUES
      ('106147', 100),  -- Chairman Sgt MWANSA M J
      ('105152', 100),  -- Vice Chairman Sgt FWOLOSHI T
      ('104865', 300),  -- SSgt CHAMA J (catch-up for 3 months)
      ('105734', 100),  -- Sgt MPHANDE G
      ('105065', 100),  -- Sgt CHISENGA A
      ('106180', 100),  -- Sgt MWANZA W
      ('106302', 100),  -- SSgt NEEBA G
      ('105716', 100),  -- SSgt MKEMBA W
      ('105294', 100),  -- Sgt KAMANGA E
      ('106759', 100),  -- Sgt TEMBO R
      ('106788', 100),  -- Sgt YASINI J
      ('105370', 100),  -- SSgt KASAMBO P
      ('104879', 100),  -- Sgt CHANDA C
      ('105099', 100),  -- Sgt CHIWALA T
      ('104797', 100),  -- Sgt BANDA S
      ('104905', 100),  -- Sgt CHANGWE M
      ('104784', 100),  -- SSgt BANDA L (paid via Airtel 0770556766)
      ('104969', 100),  -- Sgt CHILAMBE P
      ('106708', 100),  -- Cpl SUCHILILA S (paper: "Swale S")
      ('105257', 100),  -- SSgt KAKOMA R
      ('105801', 100),  -- Sgt MKOSHA J (paper: "Mukosha j")
      ('106593', 100),  -- Sgt SIAME A
      ('105399', 100),  -- Sgt KASONTA L (paper: "Kasonta R")
      ('106324', 100),  -- Sgt NGOMA C
      ('106691', 100),  -- Sgt SINYANGWE K
      ('104914', 100),  -- SSgt CHEWE D
      ('106075', 100),  -- Cpl MWALE K K
      ('106366', 100),  -- Sgt NKANDU R
      ('106108', 100),  -- Sgt MWANDILA D
      ('105358', 100),  -- Sgt KAPITA S
      ('106312', 100),  -- SSgt NG'OMBE B
      ('106288', 100),  -- Sgt HATEMBO N
      ('106140', 100),  -- Cpl MWANSA J
      ('105079', 100),  -- Sgt CHISHIMBA C
      ('105346', 100),  -- Cpl KAPANGE H (balance K100 carried from prev)
      ('105046', 100),  -- Sgt CHIRWA J
      ('106010', 100),  -- Sgt MUTAMBO S
      ('106809', 100),  -- Sgt ZULU E
      ('106641', 100)   -- Sgt SILUME K
    ) AS t(svc, amt)
  LOOP
    -- Skip if already exists
    IF EXISTS (
      SELECT 1 FROM "Contribution" c
      JOIN "User" u ON u.id = c."memberId"
      WHERE u."serviceNumber" = rec.svc AND c.year = 2026 AND c.month = 9
    ) THEN
      RAISE NOTICE 'September contribution for % already exists -- skipping', rec.svc;
      CONTINUE;
    END IF;

    -- Ensure the user exists
    IF NOT EXISTS (SELECT 1 FROM "User" WHERE "serviceNumber" = rec.svc) THEN
      RAISE NOTICE 'User with serviceNumber % not found -- skipping', rec.svc;
      CONTINUE;
    END IF;

    INSERT INTO "Contribution" (id, "memberId", amount, month, year, "paymentMethod",
      "receiptNumber", "receivedAt", "recordedById", "createdAt", "updatedAt")
    SELECT gen_random_uuid(), u.id, rec.amt, 9, 2026, 'CASH',
      'RCT-2026-09-' || rec.svc, '2026-09-30', fw_id, NOW(), NOW()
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

    RAISE NOTICE 'Inserted September 2026 contribution for % -- K%', rec.svc, rec.amt;
  END LOOP;
END $$;

-- Verify
SELECT code, balance FROM "Bucket" ORDER BY code;
SELECT year, month, COUNT(*), SUM(amount) AS total
FROM "Contribution" WHERE year = 2026
GROUP BY year, month ORDER BY year, month;

COMMIT;
