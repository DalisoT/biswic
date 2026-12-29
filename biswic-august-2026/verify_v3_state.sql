-- verify_v3_state.sql
-- One-shot query to figure out the K1,000 gap between expected K10,000 and actual K9,000.
-- Run in Supabase SQL Editor and paste the output back to me.

-- 1. Monthly contribution counts and totals
SELECT
  year,
  month,
  COUNT(*) AS row_count,
  SUM(amount) AS total_kwacha,
  COUNT(*) FILTER (WHERE amount = 200) AS k200_count,
  COUNT(*) FILTER (WHERE amount = 100) AS k100_count
FROM "Contribution"
WHERE year = 2026 AND month IN (7, 8)
GROUP BY year, month
ORDER BY year, month;

-- 2. List of all July 2026 contributions (expected: 48 or 49 rows)
SELECT u."serviceNumber", u."fullName", c.amount, c."receiptNumber", c."receivedAt"
  FROM "Contribution" c
  JOIN "User" u ON u.id = c."memberId"
 WHERE c.year = 2026 AND c.month = 7
 ORDER BY u."serviceNumber"::int;

-- 3. List of all August 2026 contributions (expected: 42-48 rows)
SELECT u."serviceNumber", u."fullName", c.amount, c."receiptNumber", c."receivedAt"
  FROM "Contribution" c
  JOIN "User" u ON u.id = c."memberId"
 WHERE c.year = 2026 AND c.month = 8
 ORDER BY u."serviceNumber"::int;

-- 4. Are the 2 August K200 (Mutambo, Kunda) in place?
SELECT u."serviceNumber", u."fullName", c.amount
  FROM "Contribution" c
  JOIN "User" u ON u.id = c."memberId"
 WHERE c.year = 2026 AND c.month = 8
   AND c.amount = 200
 ORDER BY u."serviceNumber"::int;
