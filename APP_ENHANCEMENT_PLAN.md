# BISWIC App — Enhancement Plan

**Date:** 12 October 2026
**Author:** Mavis (for svc 106759, Richard Tembo)
**Status:** Plan ready for review

---

## 1. Current State of the App

### Tech Stack
- **Frontend:** Next.js 14 (App Router), React 18, Tailwind CSS, Radix UI primitives, Recharts, React Hook Form + Zod
- **Backend:** tRPC 11 (server + client), Prisma 5.22 ORM, Supabase Postgres
- **Auth:** Supabase Auth (SSR cookies)
- **Realtime:** Supabase Realtime (postgres_changes)
- **State:** TanStack Query (via tRPC), Zustand (light client state)
- **PWA:** Hand-rolled service worker (`/src/components/pwa`)
- **Deploy:** Vercel
- **Testing:** Vitest

### Existing Modules (authed area)
| Module | Route | Notes |
| --- | --- | --- |
| Dashboard | `/dashboard` | KPI cards + recent activity |
| Members | `/members` | List, profile, edit, register |
| Contributions | `/contributions` | Per-month tracking, allocations |
| Finance | `/finance`, `/finance/soft-loan-applications` | Loan register, defaults |
| Welfare Claims | `/claims` | Three-sig approval flow |
| Soft Loans | `/soft-loans` | Application + repayment schedule |
| Land | `/land` | Opportunities, plots, purchases |
| Businesses | `/businesses` | Business Seed Fund tracking |
| Meetings | `/meetings` | Scheduling + minutes |
| Events | `/events` | RSVPs |
| Documents | `/documents` | Storage-backed, signed URLs |
| Notifications | `/notifications` | Bell + dropdown + page |
| Audit | `/audit` | Append-only log |
| Settings | `/settings` | Personal prefs, password change |
| Group | `/group` | Member directory |
| Admin | `/admin/lockouts` | Failed-login management |

### Existing Notifications Model
```prisma
model Notification {
  id, userId, type, title, body, link, read, createdAt
}
```
Types already in UI: CONTRIBUTION, CLAIM, MEETING, EVENT, LOAN, MEMBER, WELCOME, INFO

---

## 2. Live Notifications — Already Partly Built, Need to Expand

**Status:** Realtime subscription exists in `NotificationBell`. The plumbing is correct, but the **server actions rarely call `createNotification`** for the events that matter. So users don't get notified unless someone manually inserts a row.

### Where to wire triggers (high-impact, low-effort)

| Event | Server Action | Notification |
| --- | --- | --- |
| Contribution recorded | `recordContributionAction` | ✅ to member: "💰 Contribution of K100 recorded for Oct 2026" |
| Claim approved | `approveWelfareClaimAction` | ✅ to claimant: "🩺 Your claim K500 was approved" |
| Claim denied | `rejectWelfareClaimAction` | ✅ to claimant: "🩺 Your claim was denied" |
| Soft loan disbursed | `disburseSoftLoanAction` | ✅ to applicant: "🤝 Loan K3,000 disbursed" |
| Soft loan payment due | (cron / daily) | ✅ to borrower: "🤝 Loan payment of K550 due in 3 days" |
| Soft loan default | `detectDefaults` | ✅ to borrower + admin: "🤝 Loan defaulted — written off" |
| New member registered | `registerMemberAction` | ✅ to admins: "👤 New member: Kunda G" |
| Meeting scheduled | `createMeetingAction` | ✅ to all members: "📅 AGM scheduled Nov 15" |
| Event created | `createEventAction` | ✅ to all members: "🎉 Year-end party Dec 20" |
| Document uploaded | `uploadDocumentAction` | ✅ to eligible roles: "📄 Constitution v2 uploaded" |
| Land plot allocated | `allocatePlotAction` | ✅ to member: "🏡 Plot #14 allocated to you" |
| Bucket balance low | (admin alert) | ✅ to admins: "⚠️ MEDICAL bucket at K300" |

### Implementation Pattern
Create a `lib/notifications/create.ts` helper:
```ts
await createNotification({
  userId: targetUserId,
  type: 'CONTRIBUTION',
  title: '💰 Contribution recorded',
  body: 'Your K100 contribution for October 2026 has been recorded.',
  link: '/contributions'
});
```
Wrap in try/catch — never fail the parent action because of a notification error.

### Realtime Optimization
The current `NotificationBell` already subscribes via `postgres_changes` INSERT filter on `userId=eq.${userId}`. This is the right approach. No further infra work needed.

---

## 3. Financial Literacy Section (NEW)

### Concept
A self-paced learning hub for cooperative members. Topics:
- **Saving & budgeting** — 50/30/20 rule, emergency funds
- **Cooperative governance** — your role as a member, voting, AGM
- **Welfare planning** — when to claim, how to budget
- **Land & business investment** — long-term thinking
- **Soft loans 101** — interest, repayment, what happens if you default

### Implementation

**Database (Prisma):**
```prisma
model LearningModule {
  id          String  @id
  slug        String  @unique
  title       String
  summary     String
  content     String  // markdown
  audience    Role[]
  isPublished Boolean @default false)
  createdAt   DateTime @default(now())
  lessons     LearningLesson[]
  quiz        Quiz?
}

model LearningLesson {
  id          String  @id
  moduleId    String
  order       Int
  title       String
  content     String
  estimatedMin Int
  module      LearningModule @relation(fields: [moduleId], references: [id])
}

model LessonProgress {
  id        String   @id
  userId    String
  lessonId  String
  completedAt DateTime @default(now())
  user      User    @relation
  lesson    LearningLesson @relation
  @@unique([userId, lessonId])
}
```

**Routes:**
- `/learn` — public-facing landing with module cards
- `/learn/[slug]` — module detail with lessons list
- `/learn/[slug]/[lessonId]` — single lesson reader
- `/learn/me` — personal progress dashboard (authed)

**Components:**
- `ModuleCard.tsx` — title, summary, progress %, "Start" / "Continue" button
- `LessonReader.tsx` — markdown renderer with prev/next nav, "Mark complete"
- `ProgressBar.tsx` — simple visual progress

**Authoring:**
Use the existing admin write path. Add a server action `publishLearningModule` for admins.

### Seed Content (5 starter modules)
1. **"Why we save together"** — cooperative basics, solidarity
2. **"Reading your statement"** — how to interpret /statement page
3. **"Soft loans 101"** — interest math, repayment schedule, default consequences
4. **"Welfare claims — what's eligible"** — pulled from `lib/claim-rules.ts`
5. **"Preparing for AGM"** — voting, motions, minutes

---

## 4. Quiz Section (NEW)

### Concept
Each learning module ends with a 5-10 question quiz to verify understanding. Supports:
- Multiple choice (single answer)
- True / false
- Multi-select (multiple correct answers)

### Database (Prisma)
```prisma
model Quiz {
  id            String  @id
  moduleId      String  @unique
  title         String
  passingScore  Int     @default 70)  // percent
  module        LearningModule @relation(fields: [moduleId], references: [id])
  questions     QuizQuestion[]
}

model QuizQuestion {
  id        String  @id
  quizId    String
  order     Int
  prompt    String
  type      QuizQuestionType  // MULTIPLE_CHOICE | TRUE_FALSE | MULTI_SELECT
  explanation String?  // shown after answer
  quiz      Quiz @relation
  options   QuizOption[]
}

model QuizOption {
  id         String  @id
  questionId String
  text       String
  isCorrect  Boolean
  order      Int
  question   QuizQuestion @relation
}

model QuizAttempt {
  id          String   @id
  userId      String
  quizId      String
  score       Int      // percent
  passed      Boolean
  startedAt   DateTime @default(now())
  completedAt DateTime?
  user        User @relation
  quiz        Quiz @relation
  answers     QuizAnswer[]
}

model QuizAnswer {
  id           String @id
  attemptId    String
  questionId   String
  selectedOptionIds String[]  // multi-select
  isCorrect    Boolean
  attempt      QuizAttempt @relation
}
```

### Routes
- `/learn/[slug]/quiz` — start or resume a quiz attempt
- `/learn/[slug]/quiz/result` — show score, review answers
- `/learn/me` — already lists progress + shows which quizzes passed

### Components
- `QuizRunner.tsx` — paginated, shows one question at a time, "Next" disabled until answered
- `QuizResult.tsx` — score, pass/fail, per-question review with correct answers and explanations
- `QuizCard.tsx` — small badge on module card showing "Quiz: passed (92%)" or "Quiz: not taken"

### Grading Logic (server action)
- Compute score = (correct answers / total questions) × 100
- Pass if score >= quiz.passingScore (default 70%)
- Re-attempt allowed (creates new QuizAttempt row, history kept)

### Notifications on Completion
- ✅ to user: "🎉 You passed the Soft Loans 101 quiz with 85%"
- If first-time pass for a module: "🏆 You earned a 'Soft Loans Literate' badge!"

---

## 5. App-Wide Improvement Suggestions (Other Areas)

These are enhancements beyond the three you asked for. Ranked by impact.

### A. Member-Facing Improvements (high impact)

1. **Mobile-first redesign of /dashboard** — most members will use this on their phone. Currently likely desktop-first.
2. **Personal annual statement** — `/statement/[year]` shows yearly contributions, claims, loans, dividend-style bucket share.
3. **SMS / WhatsApp digests** — for members without smartphones, send monthly contribution reminders and AGM notices via Twilio or WhatsApp Cloud API.
4. **Member self-service password reset** — already exists at `/reset-password`, but make sure the email flow is enabled and tested.
5. **Profile photo upload** — add `avatarUrl` to User, integrate with Supabase Storage.
6. **Multi-language support** — Zambia is multilingual. Add Chichewa, Bemba, Tonga alongside English.

### B. Officer-Facing Improvements (medium impact)

7. **Bulk contribution recording** — paste a CSV of (service_number, amount) for the month and bulk-insert.
8. **Default detection cron** — daily job that flags loans with 2+ missed payments per Constitution 5.5(f).
9. **AGM workflow** — formal agenda, motions, voting, minutes draft generation.
10. **Loan calculator widget** — built into the soft-loan-apply form, shows monthly payment + total interest.
11. **Export to PDF / Excel** — buttons on reports, statements, audits.
12. **Mobile data-collection mode** — for officers in the field without internet (sync later).

### C. Admin / Platform Improvements (lower priority, high effort)

13. **Multi-tenant** — let other cooperatives (Zambia-wide) deploy their own instance.
14. **Audit log viewer with filters** — by action, by user, by date range, with export.
15. **Two-factor authentication (2FA)** — `User.twoFactorEnabled` is in the schema but no enforcement yet.
16. **Backup / restore workflow** — nightly Supabase dump, monthly drill, in-app restore from a chosen snapshot.
17. **Performance: pagination everywhere** — current `/members` and `/audit` may be loading all rows.
18. **Rate limiting on auth endpoints** — protect against brute-force.

### D. Data Quality & Trust (always-on)

19. **Reconciliation dashboard** — show bucket balance vs contribution sum, highlight drift.
20. **Member self-attestation** — annual form where each member confirms their contact info is current.

---

## 6. Recommended Roadmap (4 weeks, solo)

| Week | Focus | Deliverable |
| --- | --- | --- |
| **1** | Live notifications expansion | Wire `createNotification` into 8 key server actions. Test realtime delivery. |
| **1** | Quiz + Literacy schema | Prisma migrations for `LearningModule`, `Quiz`, `QuizAttempt`, etc. |
| **2** | Literacy: 5 modules seeded | `/learn` route, 5 modules, basic reader, progress tracking |
| **2** | Quiz: per-module quizzes | Quiz runner, grading, results page |
| **3** | Polish + notifications | Toast, badge on member card, dashboard "Continue learning" |
| **3** | Officer bulk-contribution | Paste CSV, validate, insert |
| **4** | Mobile-first dashboard | Responsive redesign, profile photo upload |
| **4** | Documentation | Runbook update, member onboarding guide |

---

## 7. Open Questions for You

1. **Priority order** — do all three (notifications + literacy + quiz) in sequence, or pick one to ship first?
2. **Authoring workflow** — for literacy content, do you want a simple in-app editor, or write markdown files that the seed script ingests?
3. **Quiz pass threshold** — 70% (default) or higher (e.g. 80%)?
4. **Languages** — which of Bemba / Chichewa / Tonga first?
5. **Mobile data collection** — is this for officers who can't use the laptop, or for members themselves?
6. **Multi-tenant** — is this on the 6-month roadmap or further out?

---

*End of plan. Pick what to start with and I'll build it.*
