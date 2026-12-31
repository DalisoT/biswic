# Security Hardening Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Close the eight security holes found in the 30 December 2026 audit, plus three hygiene items, without changing how members and officers use the app.

**Architecture:** The rules that decide "who may" live as pure functions in `src/lib` and are unit tested; server actions and services load the actor from the database and call them. Notification helpers move out of the `'use server'` file into a plain module, and a guard test keeps them out. One hand-applied SQL migration adds read-only row-level security to the twelve unprotected tables and revokes the `User` update grant.

**Tech Stack:** Next.js 14 App Router, TypeScript 5.6 (strict), Prisma 5.22, Supabase (Postgres, Auth, Storage), Vitest 2.1, pnpm 9.15.

## Global Constraints

- No new dependencies. `package.json` and the lockfile are not touched.
- The app reads every table through Prisma as the table owner, so the SQL in Task 9 cannot change app behaviour. Do not write code that depends on the new policies.
- The migration is pasted by hand into the Supabase SQL Editor (project `ecazhcauszvmcttmpalu`). No `DO` blocks, and no semicolons inside dollar-quoted function bodies.
- Never reference `SUPABASE_SERVICE_ROLE_KEY` from `src/app/**` or `src/components/**`; `pnpm check:secrets` fails the build if you do.
- Tests are Vitest in a node environment and `vitest.config.ts` aliases `@` to `src`. Existing tests import with relative paths (`../../src/lib/...`); follow that.
- The shell is Windows PowerShell 5.1: one command per line, no `&&`, no `||`.
- There is no local `.env` and no database access from this machine. Verification is `pnpm typecheck`, `pnpm test`, `pnpm build` and reading the code. Nothing in this plan needs a running database.
- Commit after every task with a conventional prefix (`fix(security):`, `test:`, `chore:`). Do not push.
- Spec: `docs/superpowers/specs/2026-12-30-security-hardening-design.md`.

## File structure

| File | Responsibility after this plan |
| --- | --- |
| `src/lib/permissions.ts` | Every role list and `canX` helper, including document visibility and the loan officer lists |
| `src/lib/soft-loan-auth.ts` (new) | Pure "may this actor do this to this loan" rules, including Lending Sub-Committee membership |
| `src/lib/auth/auth-user.ts` (new) | Pure mapping from a `User` row to the `AuthUser` the app passes around, including the inactive case |
| `src/lib/auth/require-user.ts` | Reads the Supabase session and the row, delegates the mapping |
| `src/server/notifications.ts` (new) | Plain module: create and broadcast notifications. No `'use server'` |
| `src/server/actions/notifications.ts` | Only the two member-facing actions |
| `src/server/actions/soft-loans.ts` | Loan actions with role gates; no pure-arithmetic action |
| `src/server/services/soft-loan-service.ts` | Loan state changes, each re-checking its actor |
| `src/app/(authed)/documents/page.tsx` | Lists the documents the viewer may see, linking to the URL route |
| `src/app/api/documents/[id]/url/route.ts` (new) | Permission check plus a 60-second signed URL |
| `public/sw.js` | Caches build output and static files only |
| `supabase/migrations/0015_rls_loans_learning_and_user_update.sql` (new) | Row-level security for twelve tables; `User` update revoke |
| `tests/unit/server-actions-auth.test.ts` (new) | Fails the build when an exported server action has no auth check |

---

### Task 1: Document visibility and loan role lists

**Files:**
- Modify: `src/lib/permissions.ts`
- Test: `tests/unit/permissions.test.ts`

**Interfaces:**
- Consumes: `ROLES`, `OFFICER_ROLES`, `isOfficer` already in `src/lib/permissions.ts`.
- Produces:
  - `DISBURSE_LOAN_ROLES: Role[]`, `RECORD_REPAYMENT_ROLES: Role[]`
  - `canDisburseLoan(role: Role | string): boolean`, `canRecordLoanRepayment(role: Role | string): boolean`
  - `type DocumentAccessLevel = 'PUBLIC' | 'MEMBER' | 'OFFICER' | 'EXECUTIVE' | 'RESTRICTED'`
  - `canViewDocument(role: Role | string, isAdmin: boolean, level: DocumentAccessLevel): boolean`

- [ ] **Step 1: Write the failing tests**

In `tests/unit/permissions.test.ts`, replace the import block with:

```ts
import {
  canActAs,
  canActAsAnyRole,
  hasAdminAccess,
  canRecordContributions,
  canViewAllMembers,
  canViewReconciliation,
  canManageMembers,
  canViewDocument,
  canDisburseLoan,
  canRecordLoanRepayment,
  ADJUST_BUCKET_ROLES,
} from '../../src/lib/permissions';
```

Then append to the end of the file:

```ts
describe('canViewDocument', () => {
  it('lets everyone see PUBLIC and MEMBER documents', () => {
    expect(canViewDocument('MEMBER', false, 'PUBLIC')).toBe(true);
    expect(canViewDocument('MEMBER', false, 'MEMBER')).toBe(true);
    expect(canViewDocument('LSC_MEMBER', false, 'MEMBER')).toBe(true);
  });

  it('keeps OFFICER and EXECUTIVE documents from members and sub-committee roles', () => {
    expect(canViewDocument('MEMBER', false, 'OFFICER')).toBe(false);
    expect(canViewDocument('LSC_MEMBER', false, 'OFFICER')).toBe(false);
    expect(canViewDocument('BUSINESS_MEMBER', false, 'EXECUTIVE')).toBe(false);
    expect(canViewDocument('FINANCE_MEMBER', false, 'EXECUTIVE')).toBe(false);
    expect(canViewDocument('WELFARE_OFFICER', false, 'OFFICER')).toBe(false);
    expect(canViewDocument('IT_COMMS_LEAD', false, 'OFFICER')).toBe(false);
  });

  it('lets officers see OFFICER and EXECUTIVE documents', () => {
    expect(canViewDocument('TREASURER', false, 'OFFICER')).toBe(true);
    expect(canViewDocument('TRUSTEE', false, 'EXECUTIVE')).toBe(true);
  });

  it('keeps RESTRICTED documents to the Chairperson and admins', () => {
    expect(canViewDocument('CHAIRPERSON', false, 'RESTRICTED')).toBe(true);
    expect(canViewDocument('SECRETARY', false, 'RESTRICTED')).toBe(false);
    expect(canViewDocument('MEMBER', true, 'RESTRICTED')).toBe(true);
  });

  it('lets the admin override see everything', () => {
    expect(canViewDocument('MEMBER', true, 'EXECUTIVE')).toBe(true);
  });
});

describe('loan officer roles', () => {
  it('disburses for the Treasurer, Deputy Treasurer, CCD and Chairperson', () => {
    expect(canDisburseLoan('TREASURER')).toBe(true);
    expect(canDisburseLoan('DEPUTY_TREASURER')).toBe(true);
    expect(canDisburseLoan('CCD')).toBe(true);
    expect(canDisburseLoan('CHAIRPERSON')).toBe(true);
    expect(canDisburseLoan('SECRETARY')).toBe(false);
    expect(canDisburseLoan('MEMBER')).toBe(false);
  });

  it('records repayments for the Treasurer, Deputy Treasurer and CCD', () => {
    expect(canRecordLoanRepayment('TREASURER')).toBe(true);
    expect(canRecordLoanRepayment('DEPUTY_TREASURER')).toBe(true);
    expect(canRecordLoanRepayment('CCD')).toBe(true);
    expect(canRecordLoanRepayment('CHAIRPERSON')).toBe(false);
    expect(canRecordLoanRepayment('MEMBER')).toBe(false);
  });
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `pnpm test tests/unit/permissions.test.ts`
Expected: FAIL, with errors that `canViewDocument`, `canDisburseLoan` and `canRecordLoanRepayment` are not exported.

- [ ] **Step 3: Implement the helpers**

In `src/lib/permissions.ts`, add after `export const POST_MEETING_MINUTES_ROLES`:

```ts
/**
 * Who may disburse an approved soft loan, and who may record a repayment.
 *
 * Rejecting an application is not on this list: the by-laws put that decision
 * with the Lending Sub-Committee, whose membership only the service can read.
 */
export const DISBURSE_LOAN_ROLES: Role[] = [
  ROLES.TREASURER,
  ROLES.DEPUTY_TREASURER,
  ROLES.CCD,
  ROLES.CHAIRPERSON,
];

export const RECORD_REPAYMENT_ROLES: Role[] = [
  ROLES.TREASURER,
  ROLES.DEPUTY_TREASURER,
  ROLES.CCD,
];
```

and add after `export function canPostMinutes`:

```ts
export function canDisburseLoan(role: Role | string): boolean {
  return DISBURSE_LOAN_ROLES.includes(role as Role);
}

export function canRecordLoanRepayment(role: Role | string): boolean {
  return RECORD_REPAYMENT_ROLES.includes(role as Role);
}

/**
 * The five levels a document can be shared at. Matches the zod enum in
 * src/app/api/documents/route.ts and the AccessLevel enum in the schema.
 */
export type DocumentAccessLevel = 'PUBLIC' | 'MEMBER' | 'OFFICER' | 'EXECUTIVE' | 'RESTRICTED';

/**
 * Who may see a document at a given access level.
 *
 * Before this existed the documents page filtered only when role === 'MEMBER',
 * so every sub-committee and support role saw officer, executive and
 * restricted files.
 */
export function canViewDocument(
  role: Role | string,
  isAdmin: boolean,
  level: DocumentAccessLevel,
): boolean {
  if (isAdmin) return true;
  if (level === 'PUBLIC' || level === 'MEMBER') return true;
  if (level === 'RESTRICTED') return role === ROLES.CHAIRPERSON;
  return isOfficer(role);
}
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `pnpm test tests/unit/permissions.test.ts`
Expected: PASS, all suites green.

- [ ] **Step 5: Commit**

```
git add src/lib/permissions.ts tests/unit/permissions.test.ts
git commit -m 'fix(security): add document visibility and loan role helpers'
```

---

### Task 2: Pure loan-actor rules

**Files:**
- Create: `src/lib/soft-loan-auth.ts`
- Test: `tests/unit/soft-loan-auth.test.ts`

**Interfaces:**
- Consumes: `canDisburseLoan`, `canRecordLoanRepayment`, `ROLES` from Task 1.
- Produces:
  - `interface LoanActor { id: string; role: string; isAdmin: boolean }`
  - `interface ActiveLendingCommittee { chairId: string; member1Id: string; member2Id: string }`
  - `type LoanAuthResult = { ok: true } | { ok: false; reason: string }`
  - `canActorRejectLoan(actor, committee: ActiveLendingCommittee | null, applicantId: string): LoanAuthResult`
  - `canActorDisburseLoan(actor): LoanAuthResult`
  - `canActorRecordRepayment(actor): LoanAuthResult`

- [ ] **Step 1: Write the failing test**

Create `tests/unit/soft-loan-auth.test.ts`:

```ts
import { describe, it, expect } from 'vitest';
import {
  canActorRejectLoan,
  canActorDisburseLoan,
  canActorRecordRepayment,
  type ActiveLendingCommittee,
  type LoanActor,
} from '../../src/lib/soft-loan-auth';

const committee: ActiveLendingCommittee = {
  chairId: 'u-chair',
  member1Id: 'u-one',
  member2Id: 'u-two',
};

const member: LoanActor = { id: 'u-member', role: 'MEMBER', isAdmin: false };
const chair: LoanActor = { id: 'u-boss', role: 'CHAIRPERSON', isAdmin: false };
const treasurer: LoanActor = { id: 'u-treas', role: 'TREASURER', isAdmin: false };
const admin: LoanActor = { id: 'u-admin', role: 'MEMBER', isAdmin: true };

describe('canActorRejectLoan', () => {
  it('lets a member of the active Lending Sub-Committee reject', () => {
    expect(canActorRejectLoan({ id: 'u-one', role: 'MEMBER', isAdmin: false }, committee, 'u-applicant')).toEqual({ ok: true });
    expect(canActorRejectLoan({ id: 'u-chair', role: 'MEMBER', isAdmin: false }, committee, 'u-applicant')).toEqual({ ok: true });
  });

  it('lets the Chairperson and an admin reject', () => {
    expect(canActorRejectLoan(chair, null, 'u-applicant')).toEqual({ ok: true });
    expect(canActorRejectLoan(admin, null, 'u-applicant')).toEqual({ ok: true });
  });

  it('refuses anyone who is not on the committee', () => {
    const result = canActorRejectLoan(member, committee, 'u-applicant');
    expect(result.ok).toBe(false);
  });

  it('refuses when there is no active committee', () => {
    const result = canActorRejectLoan(treasurer, null, 'u-applicant');
    expect(result.ok).toBe(false);
  });

  it('refuses the applicant, even one on the committee', () => {
    const result = canActorRejectLoan({ id: 'u-one', role: 'MEMBER', isAdmin: false }, committee, 'u-one');
    expect(result).toEqual({ ok: false, reason: 'You cannot reject your own loan application.' });
  });
});

describe('canActorDisburseLoan', () => {
  it('allows the Treasurer, Deputy Treasurer, CCD, Chairperson and admins', () => {
    expect(canActorDisburseLoan(treasurer).ok).toBe(true);
    expect(canActorDisburseLoan({ id: 'u', role: 'DEPUTY_TREASURER', isAdmin: false }).ok).toBe(true);
    expect(canActorDisburseLoan({ id: 'u', role: 'CCD', isAdmin: false }).ok).toBe(true);
    expect(canActorDisburseLoan(chair).ok).toBe(true);
    expect(canActorDisburseLoan(admin).ok).toBe(true);
  });

  it('refuses a plain member', () => {
    expect(canActorDisburseLoan(member).ok).toBe(false);
  });
});

describe('canActorRecordRepayment', () => {
  it('allows the Treasurer, Deputy Treasurer, CCD and admins', () => {
    expect(canActorRecordRepayment(treasurer).ok).toBe(true);
    expect(canActorRecordRepayment({ id: 'u', role: 'DEPUTY_TREASURER', isAdmin: false }).ok).toBe(true);
    expect(canActorRecordRepayment({ id: 'u', role: 'CCD', isAdmin: false }).ok).toBe(true);
    expect(canActorRecordRepayment(admin).ok).toBe(true);
  });

  it('refuses the Chairperson and a plain member', () => {
    expect(canActorRecordRepayment(chair).ok).toBe(false);
    expect(canActorRecordRepayment(member).ok).toBe(false);
  });
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `pnpm test tests/unit/soft-loan-auth.test.ts`
Expected: FAIL, "Failed to resolve import ../../src/lib/soft-loan-auth".

- [ ] **Step 3: Write the module**

Create `src/lib/soft-loan-auth.ts`:

```ts
/**
 * Who may act on a soft loan, as pure functions.
 * ----------------------------------------------------------------------------
 * WHY THIS EXISTS
 *
 * rejectLoanAction, disburseLoanAction and recordRepaymentAction used to call
 * requireUser() and nothing else, so any signed-in member could reject any
 * pending loan, disburse any approved loan (debiting the Soft Loans fund) or
 * mark a repayment paid. The service functions did not check the actor either.
 *
 * The rules live here, free of Prisma and Next.js imports, so they can be unit
 * tested. The service loads the actor and the active committee from the
 * database and calls them before it writes anything.
 */

import { canDisburseLoan, canRecordLoanRepayment, ROLES } from '@/lib/permissions';

export interface LoanActor {
  id: string;
  role: string;
  isAdmin: boolean;
}

export interface ActiveLendingCommittee {
  chairId: string;
  member1Id: string;
  member2Id: string;
}

export type LoanAuthResult = { ok: true } | { ok: false; reason: string };

/**
 * Rejecting is the Lending Sub-Committee's decision (by-laws Art. 6.8). The
 * Chairperson and the platform admin may also reject. Nobody rejects their own
 * application.
 */
export function canActorRejectLoan(
  actor: LoanActor,
  committee: ActiveLendingCommittee | null,
  applicantId: string,
): LoanAuthResult {
  if (actor.id === applicantId) {
    return { ok: false, reason: 'You cannot reject your own loan application.' };
  }
  if (actor.isAdmin || actor.role === ROLES.CHAIRPERSON) return { ok: true };
  if (
    committee &&
    (committee.chairId === actor.id ||
      committee.member1Id === actor.id ||
      committee.member2Id === actor.id)
  ) {
    return { ok: true };
  }
  return {
    ok: false,
    reason: 'Only the Lending Sub-Committee or the Chairperson may reject an application.',
  };
}

export function canActorDisburseLoan(actor: LoanActor): LoanAuthResult {
  if (actor.isAdmin || canDisburseLoan(actor.role)) return { ok: true };
  return {
    ok: false,
    reason: 'Only the Treasurer, Deputy Treasurer, CCD or Chairperson may disburse a loan.',
  };
}

export function canActorRecordRepayment(actor: LoanActor): LoanAuthResult {
  if (actor.isAdmin || canRecordLoanRepayment(actor.role)) return { ok: true };
  return {
    ok: false,
    reason: 'Only the Treasurer, Deputy Treasurer or CCD may record a repayment.',
  };
}
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `pnpm test tests/unit/soft-loan-auth.test.ts`
Expected: PASS.

- [ ] **Step 5: Commit**

```
git add src/lib/soft-loan-auth.ts tests/unit/soft-loan-auth.test.ts
git commit -m 'fix(security): add pure loan-actor authorisation rules'
```

---

### Task 3: Wire the loan gates into the actions and the service

**Files:**
- Modify: `src/server/actions/soft-loans.ts`
- Modify: `src/server/services/soft-loan-service.ts`

**Interfaces:**
- Consumes: `canActAs`, `canDisburseLoan`, `canRecordLoanRepayment` (Task 1); `canActorRejectLoan`, `canActorDisburseLoan`, `canActorRecordRepayment` (Task 2).
- Produces: `rejectLoan`, `disburseLoan` and `recordRepayment` now throw when the actor is not allowed. No signature changes.

No new test: the rules are covered by Task 2 and this task is wiring. Verification is the typecheck, the existing suite, and re-reading the three functions to confirm the check runs before any write.

- [ ] **Step 1: Gate the two actions**

In `src/server/actions/soft-loans.ts`, change the permissions import:

```ts
import { hasAdminAccess } from '@/lib/permissions';
```

to:

```ts
import {
  hasAdminAccess,
  canActAs,
  canDisburseLoan,
  canRecordLoanRepayment,
} from '@/lib/permissions';
```

In `disburseLoanAction`, immediately after `const user = await requireUser();`, add:

```ts
  if (!canActAs(user, canDisburseLoan)) {
    return { error: 'Only the Treasurer, Deputy Treasurer, CCD or Chairperson may disburse a loan.' };
  }
```

In `recordRepaymentAction`, immediately after `const user = await requireUser();`, add:

```ts
  if (!canActAs(user, canRecordLoanRepayment)) {
    return { error: 'Only the Treasurer, Deputy Treasurer or CCD may record a repayment.' };
  }
```

Leave `rejectLoanAction` without a role list: the service decides, because it can read the committee.

- [ ] **Step 2: Re-check the actor inside the service**

In `src/server/services/soft-loan-service.ts`, add the import after `import { computeLoanSchedule } from '@/lib/soft-loan-math';`:

```ts
import {
  canActorRejectLoan,
  canActorDisburseLoan,
  canActorRecordRepayment,
} from '@/lib/soft-loan-auth';
```

In `rejectLoan`, after the loan load (`if (!loan) throw new Error('Loan not found.');`) and before the `loan.status !== 'PENDING'` check, add:

```ts
  const actor = await prisma.user.findUnique({
    where: { id: rejecterId },
    select: { id: true, role: true, isAdmin: true },
  });
  if (!actor) throw new Error('Rejecter not found.');
  const committee = await prisma.lendingSubCommittee.findFirst({
    where: { isActive: true },
    select: { chairId: true, member1Id: true, member2Id: true },
  });
  const auth = canActorRejectLoan(actor, committee, loan.applicantId);
  if (!auth.ok) throw new Error(auth.reason);
```

Placement updated by the owner's ruling, 31 December 2026: the actor check runs before the loan status is read, so an unauthorised caller cannot learn the loan's status.

In `disburseLoan`, after the `loan.status !== 'APPROVED'` check and before the bucket lookup, add:

```ts
  const actor = await prisma.user.findUnique({
    where: { id: disburserId },
    select: { id: true, role: true, isAdmin: true },
  });
  if (!actor) throw new Error('Disburser not found.');
  const auth = canActorDisburseLoan(actor);
  if (!auth.ok) throw new Error(auth.reason);
```

In `recordRepayment`, after the loan-status check and before `const bucket = await prisma.bucket.findUnique(`, add:

```ts
  const actor = await prisma.user.findUnique({
    where: { id: input.recordedById },
    select: { id: true, role: true, isAdmin: true },
  });
  if (!actor) throw new Error('Recorder not found.');
  const auth = canActorRecordRepayment(actor);
  if (!auth.ok) throw new Error(auth.reason);
```

- [ ] **Step 3: Typecheck and run the suite**

Run: `pnpm typecheck`
Expected: no output, exit code 0.

Run: `pnpm test`
Expected: PASS, 21 test files.

- [ ] **Step 4: Re-read the three service functions**

Open `src/server/services/soft-loan-service.ts` and confirm that in `rejectLoan`, `disburseLoan` and `recordRepayment` the actor check sits above every `prisma.*.update`, `prisma.*.create` and `prisma.$transaction` call in that function.

- [ ] **Step 5: Commit**

```
git add src/server/actions/soft-loans.ts src/server/services/soft-loan-service.ts
git commit -m 'fix(security): authorise soft-loan reject, disburse and repayment'
```

---

### Task 4: Move the notification helpers out of the server-action file

**Files:**
- Create: `src/server/notifications.ts`
- Modify: `src/server/actions/notifications.ts`
- Modify: `src/server/actions/soft-loans.ts`, `src/server/actions/members.ts`, `src/server/actions/learn.ts`, `src/server/actions/contributions.ts`
- Modify: `src/app/api/meetings/route.ts`, `src/app/api/documents/route.ts`
- Test: `tests/unit/server-actions-auth.test.ts`

**Interfaces:**
- Consumes: nothing from earlier tasks.
- Produces: `src/server/notifications.ts` exporting `markAllRead(userId: string): Promise<void>`, `createNotification(input): Promise<void>`, `notifyAllMembers(input): Promise<number>`, `notifyAdmins(input): Promise<number>` with the same signatures as today, and the same bodies except `notifyAdmins`, which reads `OFFICER_ROLES` instead of a hard-coded role list (chairman's ruling, 30 December 2026).

- [ ] **Step 1: Write the guard test**

Create `tests/unit/server-actions-auth.test.ts`:

```ts
/**
 * Every exported function in a 'use server' file is a public HTTP endpoint:
 * Next.js gives each one an action id and accepts a POST for it. A helper that
 * was never meant to be called by a browser (createNotification,
 * getMonthlyContributionStats) therefore became one, with no auth check.
 *
 * This test fails the build when an export in src/server/actions has no auth
 * call, so a helper cannot be added to a server-action file by accident again.
 */

import { describe, it, expect } from 'vitest';
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

const ACTIONS_DIR = join(process.cwd(), 'src', 'server', 'actions');

/** Public by design: they run before a member is signed in, or read the session directly. */
const PUBLIC_BY_DESIGN = new Set([
  'signInAction',
  'signOutAction',
  'requestPasswordResetAction',
  'acceptTermsAction',
]);

const AUTH_CALLS = ['requireUser(', 'requireUserOrError(', 'requireLearningEditor('];

function exportedActions(source: string): { name: string; body: string }[] {
  const starts: { name: string; index: number }[] = [];
  const re = /export async function (\w+)\s*\(/g;
  let match: RegExpExecArray | null;
  while ((match = re.exec(source))) {
    starts.push({ name: match[1], index: match.index });
  }
  return starts.map((start, i) => ({
    name: start.name,
    body: source.slice(start.index, i + 1 < starts.length ? starts[i + 1].index : source.length),
  }));
}

describe('server actions check their caller', () => {
  const files = readdirSync(ACTIONS_DIR).filter((f) => f.endsWith('.ts'));

  it('finds the action files', () => {
    expect(files.length).toBeGreaterThan(10);
  });

  for (const file of files) {
    const source = readFileSync(join(ACTIONS_DIR, file), 'utf8');
    for (const action of exportedActions(source)) {
      if (PUBLIC_BY_DESIGN.has(action.name)) continue;
      it(`${file}: ${action.name} authenticates`, () => {
        expect(AUTH_CALLS.some((call) => action.body.includes(call))).toBe(true);
      });
    }
  }
});
```

- [ ] **Step 2: Run the guard test to verify it fails**

Run: `pnpm test tests/unit/server-actions-auth.test.ts`
Expected: FAIL for `contributions.ts: getMonthlyContributionStats`, `notifications.ts: markAllRead`, `notifications.ts: createNotification`, `notifications.ts: notifyAllMembers`, `notifications.ts: notifyAdmins`, `soft-loans.ts: previewLoanScheduleAction`.

- [ ] **Step 3: Create the plain notifications module**

Create `src/server/notifications.ts`:

```ts
/**
 * Notification helpers.
 * ----------------------------------------------------------------------------
 * NOT a 'use server' file. Every export of a 'use server' file becomes a
 * callable server action, and these four are called by server code on behalf
 * of a member; a browser must never be able to invoke them directly.
 */

import { prisma } from '@/lib/db';
import { OFFICER_ROLES } from '@/lib/permissions';

/** Mark all notifications for a user as read. */
export async function markAllRead(userId: string): Promise<void> {
  await prisma.notification.updateMany({
    where: { userId, read: false },
    data: { read: true },
  });
}

/** Create a notification for one user. */
export async function createNotification(input: {
  userId: string;
  type: string;
  title: string;
  body: string;
  link?: string;
}): Promise<void> {
  await prisma.notification.create({
    data: {
      userId: input.userId,
      type: input.type,
      title: input.title,
      body: input.body,
      link: input.link,
    },
  });
}

/** Broadcast a notification to every active member. */
export async function notifyAllMembers(input: {
  type: string;
  title: string;
  body: string;
  link?: string;
  excludeUserId?: string;
}): Promise<number> {
  const members = await prisma.user.findMany({
    where: {
      isActive: true,
      ...(input.excludeUserId ? { id: { not: input.excludeUserId } } : {}),
    },
    select: { id: true },
  });
  if (members.length === 0) return 0;
  await prisma.notification.createMany({
    data: members.map((m) => ({
      userId: m.id,
      type: input.type,
      title: input.title,
      body: input.body,
      link: input.link,
    })),
  });
  return members.length;
}

/**
 * Broadcast a notification to "the people who need to know": everyone with
 * isAdmin = true plus the core officer roles.
 */
export async function notifyAdmins(input: {
  type: string;
  title: string;
  body: string;
  link?: string;
  excludeUserId?: string;
}): Promise<number> {
  const admins = await prisma.user.findMany({
    where: {
      isActive: true,
      OR: [{ isAdmin: true }, { role: { in: OFFICER_ROLES } }],
      ...(input.excludeUserId ? { id: { not: input.excludeUserId } } : {}),
    },
    select: { id: true },
  });
  if (admins.length === 0) return 0;
  await prisma.notification.createMany({
    data: admins.map((a) => ({
      userId: a.id,
      type: input.type,
      title: input.title,
      body: input.body,
      link: input.link,
    })),
  });
  return admins.length;
}
```

- [ ] **Step 4: Reduce the action file to its two actions**

Replace the whole of `src/server/actions/notifications.ts` with:

```ts
'use server';

/**
 * Member-facing notification actions. The helpers that create and broadcast
 * notifications live in src/server/notifications.ts, which is not a server
 * action file.
 */

import { revalidatePath } from 'next/cache';
import { z } from 'zod';
import { prisma } from '@/lib/db';
import { requireUser } from '@/lib/auth/require-user';
import { markAllRead } from '@/server/notifications';

const idSchema = z.object({ id: z.string().uuid() });

/** Mark a single notification as read. The user can only mark their own. */
export async function markNotificationReadAction(formData: FormData) {
  const user = await requireUser();
  const parsed = idSchema.safeParse({ id: formData.get('id') });
  if (!parsed.success) return { error: 'Invalid id' };
  await prisma.notification.updateMany({
    where: { id: parsed.data.id, userId: user.id },
    data: { read: true },
  });
  revalidatePath('/notifications');
  return { success: true };
}

/** Mark all of the current user's notifications as read. */
export async function markAllNotificationsReadAction() {
  const user = await requireUser();
  await markAllRead(user.id);
  revalidatePath('/notifications');
  return { success: true };
}
```

- [ ] **Step 5: Point every importer at the plain module**

In each file, change the import path from `@/server/actions/notifications` to `@/server/notifications`, keeping the imported names:

- `src/server/actions/soft-loans.ts:16` — `createNotification, notifyAdmins`
- `src/server/actions/members.ts:29` — `notifyAdmins`
- `src/server/actions/learn.ts:15` — `createNotification`
- `src/server/actions/contributions.ts:24` — `createNotification, notifyAllMembers`
- `src/app/api/meetings/route.ts:7` — `notifyAllMembers`
- `src/app/api/documents/route.ts:8` — `notifyAllMembers, notifyAdmins`

- [ ] **Step 6: Delete the two exposed actions**

In `src/server/actions/contributions.ts`, delete the whole block from `export type MonthlyContributionStats = {` through the closing brace of `getMonthlyContributionStats`, which ends immediately before the comment block that starts `// Moving a payment to a different month`.

In `src/server/actions/soft-loans.ts`, delete `previewLoanScheduleAction` (the function that returns `computeLoanSchedule(principal, termMonths)`) and the now-unused import `import { computeLoanSchedule } from '@/lib/soft-loan-math';`.

- [ ] **Step 7: Run the guard test, the suite and the typecheck**

Run: `pnpm test tests/unit/server-actions-auth.test.ts`
Expected: PASS.

Run: `pnpm test`
Expected: PASS, 22 test files.

Run: `pnpm typecheck`
Expected: no output, exit code 0. If it fails on an unused import, delete that import and run it again.

- [ ] **Step 8: Commit**

```
git add src/server/notifications.ts src/server/actions src/app/api tests/unit/server-actions-auth.test.ts
git commit -m 'fix(security): keep notification helpers out of the server-action surface'
```

---

### Task 5: Sign out deactivated members

**Files:**
- Create: `src/lib/auth/auth-user.ts`
- Modify: `src/lib/auth/require-user.ts`
- Test: `tests/unit/auth-user.test.ts`

**Interfaces:**
- Consumes: nothing from earlier tasks.
- Produces: `interface AuthUserRow`, `interface AuthUser`, `toAuthUser(row: AuthUserRow | null, authEmail?: string | null): AuthUser | null`. `require-user.ts` re-exports `AuthUser` so existing imports keep working.

- [ ] **Step 1: Write the failing test**

Create `tests/unit/auth-user.test.ts`:

```ts
import { describe, it, expect } from 'vitest';
import { toAuthUser, type AuthUserRow } from '../../src/lib/auth/auth-user';

const row: AuthUserRow = {
  id: 'u1',
  serviceNumber: '106759',
  role: 'CCD',
  email: null,
  fullName: 'Richard Tembo',
  isAdmin: true,
  lastPasswordChangedAt: null,
  isActive: true,
};

describe('toAuthUser', () => {
  it('returns null when there is no row', () => {
    expect(toAuthUser(null)).toBeNull();
  });

  it('returns null for a deactivated member', () => {
    expect(toAuthUser({ ...row, isActive: false })).toBeNull();
  });

  it('maps an active row', () => {
    expect(toAuthUser(row)).toEqual({
      id: 'u1',
      serviceNumber: '106759',
      role: 'CCD',
      email: '',
      fullName: 'Richard Tembo',
      isAdmin: true,
      lastPasswordChangedAt: null,
    });
  });

  it('falls back to the auth email when the row has none', () => {
    expect(toAuthUser(row, 'null+106759@biswic.invalid')?.email).toBe('null+106759@biswic.invalid');
  });

  it('prefers the row email', () => {
    expect(toAuthUser({ ...row, email: 'row@biswic.coop' }, 'auth@biswic.coop')?.email).toBe('row@biswic.coop');
  });
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `pnpm test tests/unit/auth-user.test.ts`
Expected: FAIL, "Failed to resolve import ../../src/lib/auth/auth-user".

- [ ] **Step 3: Create the pure module**

Create `src/lib/auth/auth-user.ts`:

```ts
/**
 * The shape of the signed-in user the app passes around, and the mapping from
 * a public."User" row to it.
 * ----------------------------------------------------------------------------
 * Kept free of Next.js, Supabase and Prisma imports so it can be unit tested.
 *
 * isActive is part of the row because a deactivated member used to keep a
 * working session: it was only checked at sign-in, and getUser() never read it.
 */

export interface AuthUserRow {
  id: string;
  serviceNumber: string;
  role: string;
  email: string | null;
  fullName: string;
  isAdmin: boolean;
  lastPasswordChangedAt: Date | null;
  isActive: boolean;
}

export interface AuthUser {
  id: string;
  serviceNumber: string;
  role: string;
  email: string;
  fullName: string;
  isAdmin: boolean;
  lastPasswordChangedAt: Date | null;
}

export function toAuthUser(row: AuthUserRow | null, authEmail?: string | null): AuthUser | null {
  if (!row || !row.isActive) return null;
  return {
    id: row.id,
    serviceNumber: row.serviceNumber,
    role: row.role,
    email: row.email ?? authEmail ?? '',
    fullName: row.fullName,
    isAdmin: row.isAdmin,
    lastPasswordChangedAt: row.lastPasswordChangedAt,
  };
}
```

- [ ] **Step 4: Use it from require-user**

In `src/lib/auth/require-user.ts`:

1. Delete the local `export type AuthUser = { ... };` block.
2. Add the imports and re-export:

```ts
import { toAuthUser, type AuthUser } from '@/lib/auth/auth-user';

export type { AuthUser };
```

3. Replace the body of `getUser()` after the `if (!authUser) return null;` line with:

```ts
  const dbUser = await prisma.user.findUnique({
    where: { id: authUser.id },
    select: {
      id: true,
      serviceNumber: true,
      role: true,
      email: true,
      fullName: true,
      isAdmin: true,
      lastPasswordChangedAt: true,
      isActive: true,
    },
  });

  return toAuthUser(dbUser, authUser.email);
```

- [ ] **Step 5: Run the test, the suite and the typecheck**

Run: `pnpm test tests/unit/auth-user.test.ts`
Expected: PASS.

Run: `pnpm test`
Expected: PASS.

Run: `pnpm typecheck`
Expected: no output, exit code 0.

- [ ] **Step 6: Commit**

```
git add src/lib/auth/auth-user.ts src/lib/auth/require-user.ts tests/unit/auth-user.test.ts
git commit -m 'fix(security): end the session of a deactivated member'
```

---

### Task 6: Document visibility and short-lived download links

**Files:**
- Modify: `src/app/(authed)/documents/page.tsx`
- Create: `src/app/api/documents/[id]/url/route.ts`
- Modify: `src/lib/supabase/storage.ts`

**Interfaces:**
- Consumes: `canViewDocument`, `DocumentAccessLevel` (Task 1); `getUser` from `src/lib/auth/require-user.ts`; `getSignedDocumentUrl(path, expiresIn)` from `src/lib/supabase/storage.ts`.
- Produces: `GET /api/documents/[id]/url` → 401 signed out, 404 unknown, 403 not allowed, 302 to a 60-second signed URL otherwise.

- [ ] **Step 1: Filter the list and drop the embedded signed URLs**

In `src/app/(authed)/documents/page.tsx`:

1. Delete `import { getSignedDocumentUrl } from '@/lib/supabase/storage';`.
2. Change the permissions import to:

```ts
import {
  canManageDocuments,
  canActAs,
  canViewDocument,
  type DocumentAccessLevel,
} from '@/lib/permissions';
```

3. Replace the `findMany` call and the `linked` mapping with:

```ts
  const docs = await prisma.document.findMany({ orderBy: { createdAt: 'desc' } });

  // Files live in a private bucket. The page no longer signs a URL: the link
  // goes to /api/documents/[id]/url, which checks the access level again and
  // mints a 60-second signed URL when the member clicks.
  const linked = docs
    .filter((d) => canViewDocument(role, user.isAdmin, d.accessLevel as DocumentAccessLevel))
    .map((d) => ({ ...d, href: `/api/documents/${d.id}/url` }));
```

- [ ] **Step 2: Create the URL route**

Create `src/app/api/documents/[id]/url/route.ts`:

```ts
import { NextResponse } from 'next/server';
import { getUser } from '@/lib/auth/require-user';
import { prisma } from '@/lib/db';
import { canViewDocument, type DocumentAccessLevel } from '@/lib/permissions';
import { getSignedDocumentUrl } from '@/lib/supabase/storage';

export const dynamic = 'force-dynamic';

/**
 * Mint a short-lived signed URL for one document and redirect to it.
 *
 * The documents page used to embed an hour-long signed URL in its HTML, so
 * any copy of the page source kept working for an hour. The permission is
 * checked here, on the click, and the URL lives for a minute.
 */
export async function GET(
  _request: Request,
  { params }: { params: { id: string } },
) {
  const user = await getUser();
  if (!user) return NextResponse.json({ error: 'unauthorized' }, { status: 401 });

  const doc = await prisma.document.findUnique({
    where: { id: params.id },
    select: { id: true, fileUrl: true, accessLevel: true },
  });
  if (!doc) return NextResponse.json({ error: 'not found' }, { status: 404 });

  if (!canViewDocument(user.role, user.isAdmin, doc.accessLevel as DocumentAccessLevel)) {
    return NextResponse.json({ error: 'forbidden' }, { status: 403 });
  }

  try {
    const url = await getSignedDocumentUrl(doc.fileUrl, 60);
    return NextResponse.redirect(url, {
      status: 302,
      headers: { 'Cache-Control': 'no-store' },
    });
  } catch {
    return NextResponse.json({ error: 'file unavailable' }, { status: 404 });
  }
}
```

- [ ] **Step 3: Shorten the default expiry**

In `src/lib/supabase/storage.ts`, change:

```ts
const DEFAULT_EXPIRY_SECONDS = 60 * 60; // 1 hour
```

to:

```ts
const DEFAULT_EXPIRY_SECONDS = 60; // 1 minute
```

- [ ] **Step 4: Typecheck and run the suite**

Run: `pnpm typecheck`
Expected: no output, exit code 0.

Run: `pnpm test`
Expected: PASS.

- [ ] **Step 5: Commit**

```
git add src/app/(authed)/documents/page.tsx src/app/api/documents src/lib/supabase/storage.ts
git commit -m 'fix(security): gate documents by access level and shorten download links'
```

---

### Task 7: Stop the service worker caching member data

**Files:**
- Modify: `public/sw.js`

**Interfaces:**
- Consumes: nothing.
- Produces: a fetch handler that caches only `/_next/static` and files whose path ends in a static extension.

- [ ] **Step 1: Replace the fetch handler**

In `public/sw.js`, replace the whole `self.addEventListener('fetch', ...)` block (from `self.addEventListener('fetch', (event) => {` to its closing `});` just above the `push` listener) with:

```js
const STATIC_EXTENSIONS = /\.(?:css|js|mjs|woff2?|png|svg|jpg|jpeg|gif|webp|ico|json|webmanifest)$/i;

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;

  const url = new URL(req.url);
  if (url.origin !== self.location.origin) return;

  // Only build output and static files are cached. HTML pages and Next.js
  // client-navigation (RSC) requests are never cached: they carry a signed-in
  // member's data, and the old catch-all branch stored them on the device,
  // where the next person to use the browser could be served them.
  const isBuildAsset = url.pathname.startsWith('/_next/static');
  const isStaticFile = STATIC_EXTENSIONS.test(url.pathname);
  if (!isBuildAsset && !isStaticFile) return;

  event.respondWith(
    caches.match(req).then((cached) => cached || fetch(req).then((res) => {
      if (!res.ok) return res;
      const copy = res.clone();
      caches.open(CACHE_NAME).then((c) => c.put(req, copy));
      return res;
    })),
  );
});
```

- [ ] **Step 2: Read the file back**

Open `public/sw.js` and confirm there is exactly one `fetch` listener, that the `push` and `notificationclick` listeners are untouched, and that the comment at the top no longer promises "Network-first for API routes".

- [ ] **Step 3: Update the header comment**

Replace the bullet list at the top of the file with:

```js
 * - Caches the app shell for offline launch
 * - Caches only build output and static files (hashed filenames = safe)
 * - Everything else, including HTML and client navigation, is network-only:
 *   those responses carry a signed-in member's data
```

- [ ] **Step 4: Commit**

```
git add public/sw.js
git commit -m 'fix(security): stop the service worker caching member page data'
```

---

### Task 8: Delete the bootstrap route and fix the hygiene items

**Files:**
- Delete: `src/app/api/admin/bootstrap/route.ts`
- Modify: `CODEBASE_ANALYSIS.md`
- Modify: `scripts/check-secrets.mjs`
- Modify: `prisma/seed.ts`

**Interfaces:**
- Consumes: nothing.
- Produces: no new exports. `prisma/seed.ts` now requires `SEED_OFFICER_PASSWORD` and `SEED_MEMBER_PASSWORD` in every environment.

- [ ] **Step 1: Delete the bootstrap route**

```
git rm src/app/api/admin/bootstrap/route.ts
```

- [ ] **Step 2: Remove the references to it**

In `CODEBASE_ANALYSIS.md`:

1. Delete the bullet that starts `- **Bootstrap route**: ` (around line 193).
2. In the sentence ending `(acknowledged at \`prisma/seed.ts:539\` and \`src/app/api/admin/bootstrap/route.ts:240\`)`, delete ` and \`src/app/api/admin/bootstrap/route.ts:240\``.
3. Delete the numbered item `5. The \`BOOTSTRAP_TOKEN\` env var must be set in Vercel before running \`/api/admin/bootstrap\`.` and renumber the items that follow it.
4. In the sentence `...and the API route at \`src/app/api/admin/bootstrap/route.ts:60-62\` default to \`ChangeMe123!\`.`, delete ` and the API route at \`src/app/api/admin/bootstrap/route.ts:60-62\``.
5. Delete the line in the env block that starts with `BOOTSTRAP_TOKEN=`.
6. Delete the paragraph `Or, in Vercel, hit \`GET /api/admin/bootstrap\` once with the \`BOOTSTRAP_TOKEN\` header (or \`?token=\` query). The endpoint is idempotent.`
7. In the step that starts `2. **(Today) Reset the in-app seed account passwords.**`, replace `Re-run the bootstrap (\`/api/admin/bootstrap\`) after credential rotation.` with `Re-run \`pnpm prisma:seed\` after credential rotation.`

Run: `git grep -n "api/admin/bootstrap\|BOOTSTRAP_TOKEN" -- CODEBASE_ANALYSIS.md src prisma scripts`
Expected: no matches. A plain `git grep -n bootstrap` still matches the design spec, `prisma/schema.prisma:54` and the `# --- Seed / bootstrap ---` header in `CODEBASE_ANALYSIS.md`; the chairman ruled that only references to the deleted route must go.

- [ ] **Step 3: Fix the secrets check**

In `scripts/check-secrets.mjs`, change:

```js
const SEARCH_PATTERNS = [
  /SUPABASE_SERVICE_ROLE_KEY/g,
  /process\.env\.SUPABASE_SERVICE_ROLE_KEY/g,
];
```

to:

```js
// No `g` flag: RegExp.prototype.test on a global regex advances lastIndex, so
// a match in one file could make the next file's test return false and be
// skipped. That is how a real reference slipped past this check.
const SEARCH_PATTERNS = [
  /SUPABASE_SERVICE_ROLE_KEY/,
  /process\.env\.SUPABASE_SERVICE_ROLE_KEY/,
];
```

- [ ] **Step 4: Prove the secrets check now catches a reference**

Create `src/components/__secret-probe.ts` containing one line:

```ts
export const probe = process.env.SUPABASE_SERVICE_ROLE_KEY;
```

Run: `node scripts/check-secrets.mjs`
Expected: exit code 1, and `src/components/__secret-probe.ts` listed under `[check:secrets] FAIL`.

Delete the probe file:

```
Remove-Item src/components/__secret-probe.ts
```

Run: `node scripts/check-secrets.mjs`
Expected: `[check:secrets] OK`.

- [ ] **Step 5: Make the seed require passwords and send the phone**

In `prisma/seed.ts`, replace the `seedPassword` function with:

```ts
// The seed has no default password any more. A default is how a production
// database ends up with accounts nobody chose a password for.
function seedPassword(envVar: string): string {
  const value = process.env[envVar];
  if (!value) {
    throw new Error(envVar + ' must be set before seeding.');
  }
  return value;
}
```

In `ensureUser`, change the `user_metadata` object to include the phone, which the 0003 trigger requires and the seed was not sending:

```ts
      user_metadata: {
        service_number: input.serviceNumber,
        full_name: input.fullName,
        role: input.role,
        phone: input.phone,
      },
```

Delete these two lines from the end of `main()`:

```ts
  console.log(`Officers: service number [106147 / 105152 / 106759 / 104879 / 106302 / 105716] + password: ${OFFICER_PASSWORD}`);
  console.log(`Members:  service number [from the roll in prisma/founding-members.ts] + password: ${MEMBER_PASSWORD}`);
```

- [ ] **Step 6: Typecheck**

Run: `pnpm typecheck`
Expected: no output, exit code 0. (`SeedUserInput` already has `phone: string`.)

- [ ] **Step 7: Commit**

```
git add CODEBASE_ANALYSIS.md scripts/check-secrets.mjs prisma/seed.ts
git commit -m 'chore(security): remove the bootstrap route, fix the secrets check, harden the seed'
```

---

### Task 9: Write migration 0015

**Files:**
- Create: `supabase/migrations/0015_rls_loans_learning_and_user_update.sql`

**Interfaces:**
- Consumes: nothing from earlier tasks. The app does not depend on this file.
- Produces: `public.is_committee_officer()`, `public.can_read_learning_module(uuid)`, RLS and read policies on twelve tables, and the `User` write revoke. Applying it is a manual step for the chairman.

- [x] **Step 1: Create the migration file**

Create `supabase/migrations/0015_rls_loans_learning_and_user_update.sql` with exactly this content:

```sql
-- 0015 - Row-level security for the soft-loan and learning tables, and the User update hole
-- Apply in the Supabase SQL Editor (project ecazhcauszvmcttmpalu), after 0014.
--
-- The app reads every table through Prisma as the table owner, so these policies do not
-- change what the app can do. They close the Supabase API (PostgREST) to the public anon key
-- and to signed-in members acting outside the app.
-- =============================================================================

-- 1) Helpers ----------------------------------------------------------------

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

- [x] **Step 2: Check the two function bodies for semicolons**

Open the file and confirm that between each `as $$` and its closing `$$` there is no `;` character. The SQL Editor splits on semicolons, and a body containing one is reported as an unterminated dollar-quoted string.

- [x] **Step 3: Confirm it matches the spec**

Open `docs/superpowers/specs/2026-12-30-security-hardening-design.md`, section 4, and confirm the SQL is identical to the file you just wrote.

- [ ] **Step 4: Commit**

```
git add supabase/migrations/0015_rls_loans_learning_and_user_update.sql
git commit -m 'fix(security): add migration 0015 for loan and learning RLS'
```

- [ ] **Step 5: Hand the manual step to the chairman**

The migration is applied by hand, not by this plan. Tell the chairman to paste the file into the Supabase SQL Editor, run it, and then run the four verification queries in section 10 of the spec. The expected results are: every table shows `relrowsecurity = true`; `user_update`, `loan_insert` and `answer_key` are all `false`; and the admin list contains only the intended people.

---

### Task 10: Full verification

**Files:**
- None changed. This task proves the nine tasks above hold together.

**Interfaces:**
- Consumes: everything above.
- Produces: a green build and a short report for the chairman.

- [ ] **Step 1: Run the full build**

Run: `pnpm build`
Expected: `check:secrets` OK, `prisma generate` succeeds, `tsc --noEmit` clean, all Vitest files pass, and `next build` completes. The build needs no database.

- [ ] **Step 2: Confirm the guard test is doing its job**

Temporarily add to the end of `src/server/actions/notifications.ts`:

```ts
export async function probeAction() {
  return { ok: true };
}
```

Run: `pnpm test tests/unit/server-actions-auth.test.ts`
Expected: FAIL on `notifications.ts: probeAction authenticates`.

Delete the probe, then run it again.
Expected: PASS.

- [ ] **Step 3: Check the working tree is clean and the history reads well**

Run: `git status --short`
Expected: no output.

Run: `git log --oneline -9`
Expected: nine commits, one per task, each with a conventional prefix.

- [ ] **Step 4: Write the hand-off note**

Report to the chairman:

1. What changed, in one line per task.
2. The two things only he can do: paste migration 0015 into the Supabase SQL Editor and run the verification queries; set the sign-in rate limit (and optionally CAPTCHA) under Supabase Dashboard → Authentication → Rate Limits.
3. What members will notice: a deactivated account is signed out, some roles see fewer documents, and a document link expires after a minute.
4. What was deliberately not done: the money-correctness bugs, the dormant governance tables, the migration ledger, CI, and the stale handover documents.