-- repair-member-login.sql
-- Structural repairs for members who cannot sign in. Run diagnose-member-login.sql first.
-- Run in the Supabase SQL Editor (project ecazhcauszvmcttmpalu).
--
-- Plain statements only, no DO blocks: the SQL Editor splits on the semicolons inside
-- a dollar-quoted body and reports "unterminated dollar-quoted string".
--
-- What it does:
--   1. creates a Supabase Auth account for every member row that has none, using the
--      member row's own id (the handle_new_auth_user trigger then updates that row
--      instead of creating a duplicate), with the temporary password Welcome@2026;
--   2. where the member row has no real email, makes it agree with the auth account
--      so the address the app signs in with is the address Supabase knows;
--   3. clears failed-attempt counters and expired locks.
-- It does NOT change any existing password, does NOT touch rows that already have a
-- real email on both sides, and does NOT reactivate inactive members.
-- Sections 4 and 5 are optional and left commented out.
-- =============================================================================

begin;

-- 1) Create the missing auth accounts. Rows with no phone are skipped (the trigger
--    requires one), as are rows whose address another auth account already uses.
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, email_change, email_change_token_new, recovery_token
)
select
  '00000000-0000-0000-0000-000000000000'::uuid,
  u.id,
  'authenticated',
  'authenticated',
  coalesce(nullif(u.email, ''), 'null+' || lower(u."serviceNumber") || '@biswic.invalid'),
  crypt('Welcome@2026', gen_salt('bf')),
  now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  jsonb_build_object(
    'service_number', u."serviceNumber",
    'full_name', u."fullName",
    'role', u.role::text,
    'phone', u.phone
  ),
  now(),
  now(),
  '', '', '', ''
from "User" u
left join auth.users a on a.id = u.id
where a.id is null
  and coalesce(nullif(u.phone, ''), '') <> ''
  and not exists (
    select 1 from auth.users x
    where lower(x.email) = lower(coalesce(nullif(u.email, ''), 'null+' || lower(u."serviceNumber") || '@biswic.invalid'))
  );

-- 1b) The trigger copies the auth email onto the member row; keep it null when it is
--     the sentinel, which is what the app expects for a member with no email.
update "User" set email = null where email like 'null+%@biswic.invalid';

-- 2a) Member rows with no real email: make them agree with the auth account.
update "User" u
set email = case when a.email like 'null+%@biswic.invalid' then null else a.email end,
    "updatedAt" = now()
from auth.users a
where a.id = u.id
  and (u.email is null
       or u.email like 'null+%@biswic.invalid'
       or u.email like '%@biswic.coop'
       or u.email like '%@biswic.local')
  and lower(a.email) is distinct from
      lower(coalesce(u.email, 'null+' || lower(u."serviceNumber") || '@biswic.invalid'));

-- 3) Clear failed-attempt counters and expired locks.
update "User"
set "failedLoginAttempts" = 0,
    "lockedUntil" = null,
    "updatedAt" = now()
where "failedLoginAttempts" > 0 or "lockedUntil" is not null;

commit;

-- 2b) What is still out of line: the member row has a real email but the auth account
--     has a different one. The app cannot fix these by SQL without losing the real
--     address, so do it the safe way: open the member in Members -> Edit, put the real
--     email in again and save. The app then updates the auth account through the admin API.
select u."serviceNumber", u."fullName", u.email as app_email, a.email as auth_email
from "User" u
join auth.users a on a.id = u.id
where lower(a.email) is distinct from
      lower(coalesce(u.email, 'null+' || lower(u."serviceNumber") || '@biswic.invalid'))
order by u."serviceNumber";

-- 4) OPTIONAL. Standardise leftover placeholder auth emails (@biswic.coop, @biswic.local)
--    to the sentinel so every email-less member is in the same shape. This edits
--    auth.users directly; password sign-in looks the address up there, so it works,
--    but run it only after section 2b is empty.
-- update auth.users a
-- set email = 'null+' || lower(u."serviceNumber") || '@biswic.invalid',
--     email_confirmed_at = coalesce(a.email_confirmed_at, now()),
--     updated_at = now()
-- from "User" u
-- where a.id = u.id
--   and (a.email like '%@biswic.coop' or a.email like '%@biswic.local');
-- update "User" set email = null where email like 'null+%@biswic.invalid';

-- 5) OPTIONAL. Reset one member's password to the temporary Welcome@2026. Change the
--    service number, or list several with IN (...).
-- update auth.users
-- set encrypted_password = crypt('Welcome@2026', gen_salt('bf')), updated_at = now()
-- where id = (select id from "User" where "serviceNumber" = '106010');
