-- reset_password_106139.sql
-- Reset 106139's Supabase Auth password to a known value, and clear
-- any failed login counters on the public.User row.
-- Run in Supabase SQL Editor.
-- =============================================================================

BEGIN;

-- Reset password to "Welcome@2026" (bcrypt hashed)
UPDATE auth.users
SET encrypted_password = crypt('Welcome@2026', gen_salt('bf')),
    updated_at = NOW()
WHERE raw_user_meta_data->>'service_number' = '106139';

-- Also clear the failed-login counters on the public.User row so we
-- start from a clean slate
UPDATE "User"
SET "failedLoginAttempts" = 0,
    "lockedUntil" = NULL
WHERE "serviceNumber" = '106139';

COMMIT;
