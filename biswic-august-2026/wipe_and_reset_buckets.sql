-- wipe_and_reset_buckets.sql
-- Wipes ALL 2026 contribution data and resets bucket balances to 0.
-- This is the starting point for a clean re-record from physical records.
-- After this runs, no 2026 contributions or bucket transactions will exist.
-- =============================================================================

BEGIN;

-- 1. Wipe all 2026 contribution data
DELETE FROM "BucketTransaction" WHERE "referenceType" = 'Contribution';
DELETE FROM "BucketAllocation";
DELETE FROM "Contribution" WHERE year = 2026;

-- 2. Reset all bucket balances to 0
UPDATE "Bucket" SET balance = 0;

-- 3. Verify
SELECT 'contributions' AS what, COUNT(*)::text AS count FROM "Contribution" WHERE year = 2026
UNION ALL
SELECT 'bucket_allocations', COUNT(*)::text FROM "BucketAllocation"
UNION ALL
SELECT 'bucket_transactions_contribution', COUNT(*)::text FROM "BucketTransaction" WHERE "referenceType" = 'Contribution'
UNION ALL
SELECT 'bucket_balance_total', SUM(balance)::text FROM "Bucket";

COMMIT;
