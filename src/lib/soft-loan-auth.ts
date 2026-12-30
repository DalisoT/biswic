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
