-- insert_chewe_j_104916.sql
-- Registers Chewe J (svc 104916) and inserts their July + August 2026 contributions.
-- Run AFTER wipe_and_reset_buckets.sql, insert_july_august_2026.sql,
-- and insert_suchilila_svc106708.sql.
-- Expected end state: bucket total = K10,100 (matches actual money).
-- =============================================================================

BEGIN;

-- 1. Register Chewe J in the public.User table (skip if already exists)
INSERT INTO "User" (id, "serviceNumber", "fullName", "phone", "rank", "unit",
  "email", "nextOfKin", "role", "isActive", "isAdmin", "joinedAt",
  "failedLoginAttempts", "createdAt", "updatedAt")
SELECT gen_random_uuid(), '104916', 'Chewe J',
  '+260971000007', 'SGT', 'UNKNOWN',
  'chewe.j@biswic.local',
  '{"name":"NOK","phone":"+260XXXXXXXXX"}'::jsonb,
  'MEMBER', true, false, NOW(),
  0, NOW(), NOW()
WHERE NOT EXISTS (SELECT 1 FROM "User" WHERE "serviceNumber" = '104916');

-- 2. Create their auth.users record (skip if User record already exists;
--    the trigger mirror would otherwise fail on a duplicate serviceNumber.
--    Auth account can be created later via the Supabase Dashboard.)
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "User" WHERE "serviceNumber" = '104916') THEN
    IF NOT EXISTS (SELECT 1 FROM auth.users WHERE email = 'chewe.j@biswic.local') THEN
      -- Delete the public.User we just created so the trigger can mirror cleanly
      DELETE FROM "User" WHERE "serviceNumber" = '104916';

      INSERT INTO auth.users (
        instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
        raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
        confirmation_token, email_change, email_change_token_new, recovery_token
      )
      VALUES (
        '00000000-0000-0000-0000-000000000000',
        gen_random_uuid(),
        'authenticated',
        'authenticated',
        'chewe.j@biswic.local',
        crypt('Welcome@2026', gen_salt('bf')),
        NOW(),
        '{"provider":"email","providers":["email"]}'::jsonb,
        '{"service_number":"104916","full_name":"Chewe J","role":"MEMBER","phone":"+260971000007"}'::jsonb,
        NOW(),
        NOW(),
        '', '', '', ''
      );
      RAISE NOTICE 'auth.users row created, trigger mirrored public.User';
    END IF;
  END IF;
END $$;

-- 3. Insert the two contributions (July + August) and allocate to buckets
DO $$
DECLARE
  mid UUID;
  fw_id UUID;
  cid UUID;
  b_id UUID;
  b_pct numeric;
  b_amt numeric;
BEGIN
  -- Get Chewe J's user id
  SELECT id INTO mid FROM "User" WHERE "serviceNumber" = '104916';
  IF mid IS NULL THEN RAISE EXCEPTION 'Chewe J (104916) not found in public.User'; END IF;

  -- Get recorder (FW fallback chain)
  SELECT id INTO fw_id FROM "User" WHERE "serviceNumber" = 'FW-001' LIMIT 1;
  IF fw_id IS NULL THEN SELECT id INTO fw_id FROM "User" WHERE role = 'FW' AND "isActive" = true LIMIT 1; END IF;
  IF fw_id IS NULL THEN SELECT id INTO fw_id FROM "User" WHERE role = 'TREASURER' AND "isActive" = true LIMIT 1; END IF;
  IF fw_id IS NULL THEN SELECT id INTO fw_id FROM "User" WHERE "serviceNumber" = '106759' LIMIT 1; END IF;

  -- Insert July 2026 contribution
  IF NOT EXISTS (
    SELECT 1 FROM "Contribution" WHERE "memberId" = mid AND year = 2026 AND month = 7
  ) THEN
    INSERT INTO "Contribution" (id, "memberId", amount, month, year, "paymentMethod",
      "receiptNumber", "receivedAt", "recordedById", "createdAt", "updatedAt")
    VALUES (gen_random_uuid(), mid, 100, 7, 2026, 'CASH',
      'RCT-2026-07-104916', '2026-07-15', fw_id, NOW(), NOW())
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
    RAISE NOTICE 'Inserted July 2026 contribution for Chewe J (104916) -- K100';
  END IF;

  -- Insert August 2026 contribution
  IF NOT EXISTS (
    SELECT 1 FROM "Contribution" WHERE "memberId" = mid AND year = 2026 AND month = 8
  ) THEN
    INSERT INTO "Contribution" (id, "memberId", amount, month, year, "paymentMethod",
      "receiptNumber", "receivedAt", "recordedById", "createdAt", "updatedAt")
    VALUES (gen_random_uuid(), mid, 100, 8, 2026, 'CASH',
      'RCT-2026-08-104916', '2026-08-28', fw_id, NOW(), NOW())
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
    RAISE NOTICE 'Inserted August 2026 contribution for Chewe J (104916) -- K100';
  END IF;
END $$;

-- Verify
SELECT "serviceNumber", "fullName" FROM "User" WHERE "serviceNumber" = '104916';
SELECT year, month, COUNT(*), SUM(amount) AS total
FROM "Contribution"
WHERE year = 2026
GROUP BY year, month
ORDER BY year, month;
SELECT code, balance FROM "Bucket" ORDER BY code;

COMMIT;
