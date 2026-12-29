-- fix_bucket_surplus_k200.sql
-- Corrects the K200 surplus in the buckets from earlier fix script bugs.
-- Buckets should show totals summing to K10,000 (matches contributions).
-- =============================================================================

BEGIN;

-- Subtract K200 proportionally from each bucket (4/20/15/50/3/8 split)
UPDATE "Bucket" SET balance = balance - ROUND(200 * percentage, 2);

-- Verify
SELECT code, balance, balance - (
  CASE code
    WHEN 'ADMIN'      THEN 400
    WHEN 'BUSINESS'   THEN 2000
    WHEN 'FUNERAL'    THEN 1500
    WHEN 'LAND'       THEN 5000
    WHEN 'MEDICAL'    THEN 300
    WHEN 'SOFT_LOANS' THEN 800
  END
) AS diff_from_expected
FROM "Bucket"
ORDER BY code;

SELECT SUM(balance) AS total_bucket_balance FROM "Bucket";

COMMIT;
