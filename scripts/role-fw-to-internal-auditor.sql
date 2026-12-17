-- ============================================================================
-- Retire the Finance Warrant role: FW -> INTERNAL_AUDITOR
-- ============================================================================
-- By-laws Art. 6.1(b). The Internal Auditor replaces the Finance Warrant as an
-- elected Board director, and is audit-only: it may not sign on the bank
-- account, authorise or approve any payment, record, correct or void a
-- contribution, adjust an allocation between funds, or approve a loan.
--
-- This is a DATA change only. "Role" is a real Postgres enum that already
-- contains both FW and INTERNAL_AUDITOR, so no schema migration is needed and
-- none is performed here.
--
-- *** RUN THIS ONLY AFTER THE CODE CHANGE HAS DEPLOYED. ***
-- The application code was changed first: it now treats INTERNAL_AUDITOR as an
-- officer and strips FW of every power. If you run this SQL before that build
-- is live, the affected user becomes INTERNAL_AUDITOR while the old code still
-- expects FW, and they will lose access to most of the platform.
--
-- Run it in the Supabase SQL editor, or with psql against DATABASE_URL.
-- ============================================================================


-- ---------------------------------------------------------------------------
-- STEP 1 - Look before you leap.
-- ---------------------------------------------------------------------------
-- If INTERNAL_AUDITOR already has a holder, you are about to end up with two
-- people in one seat. Decide which one is the Internal Auditor before you
-- continue; the by-laws say the office may not be held by more than one member
-- and the Internal Auditor may not hold any other office.

SELECT role, COUNT(*) AS users
FROM "User"
WHERE role IN ('FW', 'INTERNAL_AUDITOR')
GROUP BY role
ORDER BY role;


-- ---------------------------------------------------------------------------
-- STEP 2 - See exactly who is about to change, and SAVE THIS OUTPUT.
-- ---------------------------------------------------------------------------
-- Keep the result. If you need to undo the change, this list is the only record
-- of who used to hold FW, because the UPDATE does not keep one.

SELECT "serviceNumber", "fullName", role
FROM "User"
WHERE role = 'FW'
ORDER BY "fullName";


-- ---------------------------------------------------------------------------
-- STEP 3 - The change. Wrapped in a transaction so you can abort.
-- ---------------------------------------------------------------------------

BEGIN;

UPDATE "User"
SET role = 'INTERNAL_AUDITOR',
    "updatedAt" = NOW()
WHERE role = 'FW';

-- Compare the row count reported here with the number of rows in STEP 2.
-- If they differ, run ROLLBACK; instead of COMMIT; and investigate.
COMMIT;


-- ---------------------------------------------------------------------------
-- STEP 4 - Verify.
-- ---------------------------------------------------------------------------
-- FW should now show zero users. INTERNAL_AUDITOR should show the people from
-- STEP 2 (plus anyone who already held it).

SELECT role, COUNT(*) AS users
FROM "User"
WHERE role IN ('FW', 'INTERNAL_AUDITOR')
GROUP BY role
ORDER BY role;

SELECT "serviceNumber", "fullName", role
FROM "User"
WHERE role = 'INTERNAL_AUDITOR'
ORDER BY "fullName";


-- ---------------------------------------------------------------------------
-- STEP 5 - Confirm no FW is left anywhere.
-- ---------------------------------------------------------------------------
-- This must return zero rows. The FW enum value cannot be dropped from the
-- Postgres type without a migration, so it stays in the type and in
-- src/lib/permissions.ts, but nothing should reference it any more.

SELECT COUNT(*) AS fw_users_remaining
FROM "User"
WHERE role = 'FW';


-- ============================================================================
-- ROLLBACK - only if you have to.
-- ============================================================================
-- Replace the service numbers below with the list you saved in STEP 2.
-- Do NOT run a blanket "set everything back to FW": if anyone already held
-- INTERNAL_AUDITOR before this change, that would wrongly promote them.
--
--   UPDATE "User"
--   SET role = 'FW', "updatedAt" = NOW()
--   WHERE role = 'INTERNAL_AUDITOR'
--     AND "serviceNumber" IN ('<service number from STEP 2>', '<and so on>');
--
-- ============================================================================
