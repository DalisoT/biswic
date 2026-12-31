# Security hardening pass

**Date:** 30 December 2026
**Status:** approved by the chairman (Richard Tembo, CCD, service number 106759)
**Repo:** `biswic` (local working copy on `main`)

---

## 1. Why this is being done

A full audit of the codebase on 30 December 2026 found eight security problems. None of them
breaks the app for a member who uses it normally; all of them let someone do something they
should not be able to do.

| # | Problem | Evidence |
| --- | --- | --- |
| 1 | Any signed-in member can reject, disburse or record a repayment on any soft loan | `src/server/actions/soft-loans.ts:142,173,209` call only `requireUser()`; `rejectLoan` (`src/server/services/soft-loan-service.ts:368`) checks the loan's status, not the actor |
| 2 | A member can rewrite their own `role` and `isAdmin` through the Supabase API | `supabase/migrations/0002_rls.sql:78-81` allows UPDATE on the member's own row with no column restriction |
| 3 | Twelve tables have no row-level security | `0002_rls.sql` stops at `Notification` (line 263); `0007_soft_loans.sql` and `prisma/migrations/20261012120000_learning_and_quiz/migration.sql` create tables and never enable it |
| 4 | Unauthenticated server actions | `src/server/actions/notifications.ts` is a `'use server'` file exporting `markAllRead`, `createNotification`, `notifyAllMembers`, `notifyAdmins`; `getMonthlyContributionStats` (`contributions.ts:324`) has no auth check and returns the top defaulters by name |
| 5 | A deactivated member keeps a working session | `src/lib/auth/require-user.ts` never selects `isActive`; it is only checked at sign-in (`auth.ts:112`) |
| 6 | Documents leak to non-member roles | `src/app/(authed)/documents/page.tsx:31` applies the access filter only when `role === 'MEMBER'` |
| 7 | The service worker caches authenticated page data | `public/sw.js` is cache-first for every same-origin GET that is not HTML, which includes Next's client-navigation requests |
| 8 | The lockout only protects the app | Members without an email sign in as `null+<service number>@biswic.invalid`; guessing against Supabase's auth endpoint directly skips the five-attempt lockout |

Three smaller items are fixed in the same pass: the bootstrap route takes its token in a GET
query string, `scripts/check-secrets.mjs` can skip a file, and `prisma/seed.ts` prints passwords
and defaults to `ChangeMe123!`.

## 2. What the chairman decided

| Decision | Answer |
| --- | --- |
| The twelve tables without RLS | Per-role read policies now, no write policies |
| The lockout bypass (item 8) | Supabase rate limits in the dashboard. No code change |
| `/api/admin/bootstrap` | Delete it |

## 3. Facts that shape the design

- **Every table read and write goes through Prisma**, which connects as the table owner
  (`DATABASE_URL` is the `postgres` pooler user) and therefore bypasses RLS. Policies govern
  PostgREST and Realtime only, so they cannot break the app.
- **The browser uses the Supabase client for one thing**: a Realtime subscription on
  `Notification` (`src/components/notifications/notification-bell.tsx:61`). No client code calls
  `.from()` on any table.
- **`public.handle_new_auth_user()` is `SECURITY DEFINER`**
  (`supabase/migrations/0003_post_prisma.sql`), so revoking privileges from `authenticated`
  does not affect account creation.
- **The existing `public.is_officer()` means "role is not MEMBER"**, which includes the
  sub-committee roles. The app's `OFFICER_ROLES` in `src/lib/permissions.ts` is a narrower list
  of eight. New policies use a new helper that matches the app.

## 4. Database: `supabase/migrations/0015_rls_loans_learning_and_user_update.sql`

Applied by hand in the Supabase SQL Editor (project `ecazhcauszvmcttmpalu`), after 0014.
No `DO` blocks and no semicolons inside function bodies: the SQL Editor splits statements on
semicolons and mis-parses dollar-quoted bodies that contain them.

```sql
-- 0015 - Row-level security for the soft-loan and learning tables, and the User update hole
-- Apply in the Supabase SQL Editor (project ecazhcauszvmcttmpalu), after 0014.
--
-- The app reads every table through Prisma as the table owner, so these policies do not
-- change what the app can do. They close the Supabase API (PostgREST) to the public anon key
-- and to signed-in members acting outside the app.
-- =============================================================================

-- 1) Helpers ----------------------------------------------------------------

-- Committee officer, matching OFFICER_ROLES in src/lib/permissions.ts, plus the
-- global admin override (isAdmin), which the app treats as passing every check.
create or replace function public.is_committee_officer()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    public.current_member_role() in (
      'CHAIRPERSON', 'VICE_CHAIRPERSON', 'CCD', 'INTERNAL_AUDITOR',
      'SECRETARY', 'TREASURER', 'DEPUTY_TREASURER', 'TRUSTEE'
    )
    or exists (
      select 1 from public."User" u where u.id = auth.uid() and u."isAdmin"
    ),
    false
  )
$$;

-- Can the current user read this learning module? Mirrors isAudienceMatch in
-- src/server/services/daily-provision-service.ts: an empty audience is everyone,
-- otherwise the role must be named. Unpublished modules are officers only.
create or replace function public.can_read_learning_module(p_module_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public."LearningModule" m
    where m.id = p_module_id
      and (
        (
          m."isPublished"
          and (
            cardinality(m."audience") = 0
            or public.current_member_role()::"Role" = any(m."audience")
          )
        )
        or public.is_committee_officer()
      )
  )
$$;

-- 2) Enable RLS --------------------------------------------------------------

alter table public."SoftLoan" enable row level security;
alter table public."SoftLoanRepayment" enable row level security;
alter table public."LendingSubCommittee" enable row level security;
alter table public."DisputeCase" enable row level security;
alter table public."LearningModule" enable row level security;
alter table public."LearningLesson" enable row level security;
alter table public."LessonProgress" enable row level security;
alter table public."Quiz" enable row level security;
alter table public."QuizQuestion" enable row level security;
alter table public."QuizOption" enable row level security;
alter table public."QuizAttempt" enable row level security;
alter table public."QuizAnswer" enable row level security;

-- 3) Privileges: nobody but the server writes; members read through policies --

revoke all on table
  public."SoftLoan", public."SoftLoanRepayment", public."LendingSubCommittee", public."DisputeCase",
  public."LearningModule", public."LearningLesson", public."LessonProgress",
  public."Quiz", public."QuizQuestion", public."QuizOption", public."QuizAttempt", public."QuizAnswer"
from anon, authenticated;

grant select on table
  public."SoftLoan", public."SoftLoanRepayment", public."LendingSubCommittee", public."DisputeCase",
  public."LearningModule", public."LearningLesson", public."LessonProgress",
  public."Quiz", public."QuizQuestion", public."QuizAttempt", public."QuizAnswer"
to authenticated;

-- The answer key is not readable through the API: isCorrect is left out of the grant.
grant select (id, "questionId", text, "order") on table public."QuizOption" to authenticated;

-- 4) Read policies ------------------------------------------------------------

drop policy if exists "softloan_select" on public."SoftLoan";
create policy "softloan_select" on public."SoftLoan"
  for select to authenticated
  using ("applicantId" = auth.uid() or public.is_committee_officer());

drop policy if exists "softloanrepayment_select" on public."SoftLoanRepayment";
create policy "softloanrepayment_select" on public."SoftLoanRepayment"
  for select to authenticated
  using (
    exists (
      select 1 from public."SoftLoan" l
      where l.id = "loanId" and l."applicantId" = auth.uid()
    )
    or public.is_committee_officer()
  );

drop policy if exists "lendingsubcommittee_select" on public."LendingSubCommittee";
create policy "lendingsubcommittee_select" on public."LendingSubCommittee"
  for select to authenticated
  using (
    public.is_committee_officer()
    or auth.uid() in ("chairId", "member1Id", "member2Id")
  );

drop policy if exists "disputecase_select" on public."DisputeCase";
create policy "disputecase_select" on public."DisputeCase"
  for select to authenticated
  using ("subjectMemberId" = auth.uid() or public.is_committee_officer());

drop policy if exists "learningmodule_select" on public."LearningModule";
create policy "learningmodule_select" on public."LearningModule"
  for select to authenticated
  using (public.can_read_learning_module(id));

drop policy if exists "learninglesson_select" on public."LearningLesson";
create policy "learninglesson_select" on public."LearningLesson"
  for select to authenticated
  using (public.can_read_learning_module("moduleId"));

drop policy if exists "quiz_select" on public."Quiz";
create policy "quiz_select" on public."Quiz"
  for select to authenticated
  using (public.can_read_learning_module("moduleId"));

drop policy if exists "quizquestion_select" on public."QuizQuestion";
create policy "quizquestion_select" on public."QuizQuestion"
  for select to authenticated
  using (
    exists (
      select 1 from public."Quiz" q
      where q.id = "quizId" and public.can_read_learning_module(q."moduleId")
    )
  );

drop policy if exists "quizoption_select" on public."QuizOption";
create policy "quizoption_select" on public."QuizOption"
  for select to authenticated
  using (
    exists (
      select 1 from public."QuizQuestion" qq
      join public."Quiz" q on q.id = qq."quizId"
      where qq.id = "questionId" and public.can_read_learning_module(q."moduleId")
    )
  );

drop policy if exists "lessonprogress_select" on public."LessonProgress";
create policy "lessonprogress_select" on public."LessonProgress"
  for select to authenticated
  using ("userId" = auth.uid() or public.is_committee_officer());

drop policy if exists "quizattempt_select" on public."QuizAttempt";
create policy "quizattempt_select" on public."QuizAttempt"
  for select to authenticated
  using ("userId" = auth.uid() or public.is_committee_officer());

drop policy if exists "quizanswer_select" on public."QuizAnswer";
create policy "quizanswer_select" on public."QuizAnswer"
  for select to authenticated
  using (
    exists (
      select 1 from public."QuizAttempt" a
      where a.id = "attemptId" and a."userId" = auth.uid()
    )
    or public.is_committee_officer()
  );

-- 5) User: a member may read their own row but never write one -----------------

revoke insert, update, delete, truncate on table public."User" from anon, authenticated;
drop policy if exists "user_update_own" on public."User";
```

There are no INSERT, UPDATE or DELETE policies on any of the twelve tables, so writes through
the API are refused by default. `service_role` and the table owner are unaffected, which is what
the app uses.

Migration `supabase/migrations/0016_revoke_public_execute_on_rls_helpers.sql` (new, run after 0015) revokes the default `PUBLIC` execute privilege on the two helpers above and grants it to `authenticated` only, closing `anon` RPC access to them.

## 5. Server actions

### 5.1 Role lists in `src/lib/permissions.ts`

```ts
// Rejecting is decided in the service: it needs the Lending Sub-Committee membership.
export const DISBURSE_LOAN_ROLES: Role[] = [TREASURER, DEPUTY_TREASURER, CCD, CHAIRPERSON];
export const RECORD_REPAYMENT_ROLES: Role[] = [TREASURER, DEPUTY_TREASURER, CCD];

export type DocumentAccessLevel = 'PUBLIC' | 'MEMBER' | 'OFFICER' | 'EXECUTIVE' | 'RESTRICTED';
export function canViewDocument(role: string, isAdmin: boolean, level: DocumentAccessLevel): boolean;
```

`canViewDocument` returns true for `PUBLIC` and `MEMBER`; for `OFFICER` and `EXECUTIVE` it
requires `isOfficer(role)` or `isAdmin`; for `RESTRICTED` it requires `CHAIRPERSON` or `isAdmin`.

### 5.2 Soft loans

- `disburseLoanAction` and `recordRepaymentAction` call `canActAs(user, canDisburseLoan)` and
  `canActAs(user, canRecordLoanRepayment)` before doing anything and return an error when the
  check fails. `rejectLoanAction` adds no role list: who may reject depends on the Lending
  Sub-Committee, which only the service can read.
- The service functions re-check the actor from the database, the way `approveLoan` already
  does. `rejectLoan` requires the actor to be one of the three members of the active
  `LendingSubCommittee`, the `CHAIRPERSON` or an admin, and refuses when the actor is the
  applicant. `disburseLoan` re-reads the
  actor's role against `DISBURSE_LOAN_ROLES`; `recordRepayment` re-reads it against
  `RECORD_REPAYMENT_ROLES`. `rejectLoan` authorises the actor before it reads the loan's status.
- The three rules live as pure functions in a new `src/lib/soft-loan-auth.ts` so they can be unit
  tested without a database; the service loads the actor and the active committee and calls them.
- `approveLoanAction` and `detectDefaultsAction` are already gated correctly and are left alone.

### 5.3 Notifications

`createNotification`, `notifyAllMembers`, `notifyAdmins` and `markAllRead` move to a new plain
module `src/server/notifications.ts` with no `'use server'` directive. Their bodies are unchanged
except `notifyAdmins`, which now reads `OFFICER_ROLES` from `src/lib/permissions.ts` instead of
its own hard-coded role list (chairman's ruling, 30 December 2026): the CCD and the Trustees are
now notified, the Welfare Officer and the IT/Comms Lead no longer are.
`src/server/actions/notifications.ts` keeps only `markNotificationReadAction` and
`markAllNotificationsReadAction`. Importers to update: `src/server/actions/soft-loans.ts`,
`members.ts`, `learn.ts`, `contributions.ts`, and `src/app/api/meetings/route.ts`,
`src/app/api/documents/route.ts`.

### 5.4 Deletions

- `getMonthlyContributionStats` (`contributions.ts:324`): no caller anywhere in `src`. Its
  `MonthlyContributionStats` type goes with it if nothing imports it.
- `previewLoanScheduleAction` (`soft-loans.ts:83`): pure arithmetic with no auth check; the apply
  page and the review page already import `computeLoanSchedule` from `src/lib/soft-loan-math.ts`.

### 5.5 Guard test

`tests/unit/server-actions-auth.test.ts` reads every file in `src/server/actions`, and for each
`export async function` asserts that its body calls `requireUser(`, `requireUserOrError(` or
`requireLearningEditor(`. Four functions are public by design and sit on an explicit allowlist with a comment:
`signInAction`, `signOutAction`, `requestPasswordResetAction` and `acceptTermsAction`. The
test fails the build if a new export appears without a check, or if a helper is exported from a
`'use server'` file again.

## 6. Sessions, documents and files

- **`src/lib/auth/require-user.ts`** selects `isActive` and returns `null` when it is false, so a
  deactivated member's next request lands on `/login`. The `AuthUser` shape does not change. The
  row-to-`AuthUser` mapping moves to a pure `toAuthUser` in a new `src/lib/auth/auth-user.ts` so
  the inactive case can be unit tested.
- **`src/app/(authed)/documents/page.tsx`** filters with `canViewDocument` instead of the
  `role === 'MEMBER'` test, and links each document to `/api/documents/[id]/url` instead of
  embedding a signed URL.
- **`src/app/api/documents/[id]/url/route.ts`** (new): `getUser()`, 401 when signed out; loads the
  document; 403 unless `canViewDocument`; 404 when it does not exist; otherwise
  `getSignedDocumentUrl(path, 60)` and a 302 redirect with `Cache-Control: no-store`.
- **`src/lib/supabase/storage.ts`**: `DEFAULT_EXPIRY_SECONDS` becomes 60.
- **`public/sw.js`**: the catch-all "other same-origin GET, cache-first" branch is replaced by an
  extension allowlist (`css, js, woff, woff2, png, svg, jpg, jpeg, gif, webp, ico, json,
  webmanifest`) plus `/_next/static`. Everything else, including client-navigation requests, is
  network-only. The push handler is untouched.

## 7. Deletions and hygiene

- Delete `src/app/api/admin/bootstrap/route.ts`. Remove the four references to it in
  `CODEBASE_ANALYSIS.md` so the document does not point at a file that no longer exists.
- `scripts/check-secrets.mjs`: drop the `g` flag from both patterns so `.test()` cannot carry
  `lastIndex` from one file into the next.
- `prisma/seed.ts`: send `phone` in `user_metadata` (the 0003 trigger requires it, so a fresh
  seed currently fails); throw when `SEED_OFFICER_PASSWORD` or `SEED_MEMBER_PASSWORD` is unset;
  stop printing the passwords.

## 8. Out of scope

- The money-correctness bugs found in the same audit (repayment crediting, arrears by amount,
  ledger deletions, loan schedule rounding).
- The dormant governance tables (attendance, action items, RSVPs, document versions).
- An applied-migrations ledger, CI, and the stale handover documents beyond the bootstrap
  references.
- Banning a deactivated member's Supabase auth account; the `isActive` check is enough to keep
  them out of the app.
- Narrowing `user_select_officers`, which lets sub-committee roles read every member row.
- (Removed 30 December 2026: the chairman ruled that `notifyAdmins` must read `OFFICER_ROLES`, so
  its recipients now match the eight officer roles. See section 5.3.)

## 9. Rollout

1. Paste migration 0015 into the Supabase SQL Editor and run it.
2. Deploy the app.
3. In the Supabase dashboard, set the authentication rate limit for sign-ins and, optionally,
   enable CAPTCHA on the password grant.

The three steps are independent. Neither the migration nor the deploy requires the other, and
there is no downtime.

## 10. Verification

**Automated:** `pnpm typecheck`, `pnpm test` (including the new guard test and
`canViewDocument` cases in `tests/unit/permissions.test.ts`), `pnpm build`.

**Database, pasted into the SQL Editor after the migration:**

```sql
select c.relname, c.relrowsecurity
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relkind = 'r'
order by c.relname;

select tablename, policyname, cmd
from pg_policies where schemaname = 'public'
order by tablename, policyname;

select
  has_table_privilege('authenticated', 'public."User"', 'UPDATE') as user_update,
  has_table_privilege('authenticated', 'public."SoftLoan"', 'INSERT') as loan_insert,
  has_column_privilege('authenticated', 'public."QuizOption"', 'isCorrect', 'SELECT') as answer_key;

select "serviceNumber", "fullName", role, "isAdmin"
from public."User" where "isAdmin" = true;
```

Every table must show `relrowsecurity = true`, `user_update` and `loan_insert` must be `false`,
`answer_key` must be `false`, and the last query must list only the people intended to hold the
admin override.

**By hand:** a plain member sees only public and member documents; a deactivated member lands on
`/login`; a signed document URL stops working after a minute while the page link keeps minting a
fresh one; the Treasurer can still disburse and record a repayment.

## 11. Risks and rollback

- The database change cannot break the app, because the app reads as the table owner. The only
  way it bites is if some client code read these tables directly, and there is none.
- Realtime is unaffected: the only subscription is on `Notification`, which keeps its existing
  policies.
- Members will notice two things: a deactivated account is signed out, and a document link
  expires after 60 seconds.
- Rollback, if a policy is wrong:

```sql
drop policy if exists "softloan_select" on public."SoftLoan";
-- repeat for each policy created above, then:
alter table public."SoftLoan" disable row level security;
grant all on table public."SoftLoan" to anon, authenticated;
grant update on table public."User" to authenticated;
```

## 12. Files touched

| File | Change |
| --- | --- |
| `supabase/migrations/0015_rls_loans_learning_and_user_update.sql` | new |
| `supabase/migrations/0016_revoke_public_execute_on_rls_helpers.sql` | new; revoke PUBLIC execute on the two 0015 helpers and grant to `authenticated` |
| `src/lib/permissions.ts` | loan role lists, `canViewDocument` |
| `src/server/actions/soft-loans.ts` | role gates, delete `previewLoanScheduleAction` |
| `src/server/services/soft-loan-service.ts` | actor checks in reject, disburse, repayment |
| `src/server/notifications.ts` | new plain module |
| `src/server/actions/notifications.ts` | keep the two member actions only |
| `src/server/actions/contributions.ts` | delete `getMonthlyContributionStats`, new import |
| `src/server/actions/members.ts`, `learn.ts` | new import |
| `src/app/api/meetings/route.ts`, `src/app/api/documents/route.ts` | new import |
| `src/lib/auth/require-user.ts` | `isActive` check |
| `src/app/(authed)/documents/page.tsx` | `canViewDocument`, link to the new route |
| `src/app/api/documents/[id]/url/route.ts` | new |
| `src/lib/supabase/storage.ts` | 60-second default |
| `public/sw.js` | allowlist caching |
| `src/app/api/admin/bootstrap/route.ts` | deleted |
| `scripts/check-secrets.mjs` | no `g` flag |
| `prisma/seed.ts` | phone in metadata, passwords from env, no printing |
| `tests/unit/server-actions-auth.test.ts` | new |
| `tests/unit/permissions.test.ts` | `canViewDocument` cases |
| `src/lib/soft-loan-auth.ts` | new pure actor rules |
| `src/lib/auth/auth-user.ts` | new pure `toAuthUser` |
| `tests/unit/soft-loan-auth.test.ts`, `tests/unit/auth-user.test.ts` | new |
| `CODEBASE_ANALYSIS.md` | remove bootstrap references |