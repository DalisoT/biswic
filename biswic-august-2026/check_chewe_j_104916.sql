-- check_chewe_j_104916.sql
-- Run this first to see if Chewe J (104916) is already registered.
-- =============================================================================

SELECT
  "serviceNumber",
  "fullName",
  role,
  "isActive",
  "leftAt"
FROM "User"
WHERE "serviceNumber" = '104916';
