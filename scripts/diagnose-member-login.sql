-- diagnose-member-login.sql
-- READ ONLY. Classifies every member by what the sign-in action will do with them.
-- Run in the Supabase SQL Editor (project ecazhcauszvmcttmpalu).
--
-- The app signs a member in by resolving the service number to the public."User" row,
-- then calling Supabase with coalesce(User.email, 'null+<service number>@biswic.invalid').
-- If that address is not the one on the auth.users row (or there is no auth row), the
-- password is never even checked and the member sees "Invalid service number or password."
-- =============================================================================

-- 1) Every member, with the address the app will send and the address on the auth account.
select
  u."serviceNumber",
  u."fullName",
  u.role,
  u."isActive",
  u.email as app_email,
  a.email as auth_email,
  coalesce(u.email, 'null+' || lower(u."serviceNumber") || '@biswic.invalid') as email_app_sends,
  u.phone,
  u."failedLoginAttempts",
  u."lockedUntil",
  case
    when a.id is null then 'NO AUTH ACCOUNT'
    when lower(a.email) is distinct from
         lower(coalesce(u.email, 'null+' || lower(u."serviceNumber") || '@biswic.invalid'))
      then 'EMAIL MISMATCH'
    when u."isActive" is false then 'INACTIVE'
    when u."lockedUntil" > now() then 'LOCKED'
    else 'ok - password must match'
  end as login_state
from "User" u
left join auth.users a on a.id = u.id
order by login_state, u."serviceNumber";

-- 2) Summary by state.
with state as (
  select
    case
      when a.id is null then 'NO AUTH ACCOUNT'
      when lower(a.email) is distinct from
           lower(coalesce(u.email, 'null+' || lower(u."serviceNumber") || '@biswic.invalid'))
        then 'EMAIL MISMATCH'
      when u."isActive" is false then 'INACTIVE'
      when u."lockedUntil" > now() then 'LOCKED'
      else 'ok - password must match'
    end as login_state
  from "User" u
  left join auth.users a on a.id = u.id
)
select login_state, count(*) as members
from state
group by login_state
order by members desc;

-- 3) Auth accounts that do not line up with any member row (orphans, or the same
--    service number on a different id). These need a manual decision.
select a.id as auth_id, a.email as auth_email,
       a.raw_user_meta_data->>'service_number' as svc_in_metadata,
       u.id as user_id, u."serviceNumber" as user_svc
from auth.users a
left join "User" u on u.id = a.id
where u.id is null
   or upper(coalesce(a.raw_user_meta_data->>'service_number', '')) <> u."serviceNumber"
order by auth_email;

-- 4) Active members with no contribution on file. They get the "not in good standing"
--    message, not the invalid-credentials one, so they are a different problem.
select u."serviceNumber", u."fullName"
from "User" u
left join "Contribution" c on c."memberId" = u.id
where u.role = 'MEMBER' and u."isActive"
group by u.id, u."serviceNumber", u."fullName"
having count(c.id) = 0
order by u."serviceNumber";

-- 5) Auth accounts that cannot accept a password sign-in even though the address matches:
--    the email was never confirmed, or the account is banned.
select u."serviceNumber", u."fullName", u."isActive",
       a.email as auth_email, a.email_confirmed_at, a.banned_until, a.last_sign_in_at
from "User" u
join auth.users a on a.id = u.id
where a.email_confirmed_at is null
   or a.banned_until is not null
order by u."serviceNumber";
