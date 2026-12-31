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
