'use server';

/**
 * Soft Loans server actions (Constitution Art. 6.8)
 * ----------------------------------------------------------------------------
 * Member actions: apply, view my loans, view outstanding.
 * Officer actions: approve, reject, disburse, record repayment.
 * (UI for the officer flow is built in commit 4; this commit ships the
 * service-layer primitives so the UI has something to call.)
 */

import { revalidatePath } from 'next/cache';
import { z } from 'zod';
import { prisma } from '@/lib/db';
import { requireUser } from '@/lib/auth/require-user';
import { createNotification, notifyAdmins } from '@/server/actions/notifications';
import { config } from '@/lib/config';
import {
  applyForLoan,
  approveLoan,
  checkLoanEligibility,
  detectDefaults,
  disburseLoan,
  getOutstandingLoan,
  recordRepayment,
  rejectLoan,
  type LendingApproverRole,
} from '@/server/services/soft-loan-service';
import { computeLoanSchedule } from '@/lib/soft-loan-math';
import {
  hasAdminAccess,
  canActAs,
  canDisburseLoan,
  canRecordLoanRepayment,
} from '@/lib/permissions';

const applySchema = z.object({
  principal: z.coerce.number().positive(),
  termMonths: z.coerce.number().int().min(1).max(6),
  purpose: z.string().min(10, 'Please provide a detailed purpose (min 10 chars).'),
  conflictDeclared: z.coerce.boolean().optional().default(false),
});

export type ApplyForLoanResult = { error?: string; success?: boolean; loanId?: string };

export async function applyForLoanAction(formData: FormData): Promise<ApplyForLoanResult> {
  const user = await requireUser();

  const parsed = applySchema.safeParse(Object.fromEntries(formData));
  if (!parsed.success) {
    return { error: parsed.error.issues[0]?.message ?? 'Invalid input.' };
  }

  try {
    const { loan } = await applyForLoan({
      applicantId: user.id,
      principal: parsed.data.principal,
      termMonths: parsed.data.termMonths,
      purpose: parsed.data.purpose,
      conflictDeclared: parsed.data.conflictDeclared,
    });

    // Live notification: tell admins a new loan application is awaiting review
    await notifyAdmins({
      type: 'LOAN',
      title: 'New loan application',
      body: `${user.fullName} applied for a soft loan of ${config.currency}${parsed.data.principal} over ${parsed.data.termMonths} months.`,
      link: '/finance/soft-loan-applications',
    }).catch((err) => console.error('[notify] loan-applied failed:', err));

    revalidatePath('/soft-loans');
    return { success: true, loanId: loan.id };
  } catch (err: any) {
    return { error: err.message ?? 'Failed to submit loan application.' };
  }
}

export async function checkEligibilityAction(): Promise<{ eligible: boolean; reasons: string[] }> {
  const user = await requireUser();
  return checkLoanEligibility(user.id);
}

export async function getOutstandingLoanAction() {
  const user = await requireUser();
  return getOutstandingLoan(user.id);
}

export async function previewLoanScheduleAction(
  principal: number,
  termMonths: number,
) {
  return computeLoanSchedule(principal, termMonths);
}

// ---------------------------------------------------------------------------
// Officer actions (Lending Sub-Committee, Treasurer)
// ---------------------------------------------------------------------------

const approveSchema = z.object({
  loanId: z.string().min(1),
  approverRole: z.enum(['CHAIR', 'MEMBER1', 'MEMBER2']),
});

export async function approveLoanAction(formData: FormData) {
  const user = await requireUser();
  const parsed = approveSchema.safeParse(Object.fromEntries(formData));
  if (!parsed.success) {
    return { error: parsed.error.issues[0]?.message ?? 'Invalid input.' };
  }
  try {
    await approveLoan({
      loanId: parsed.data.loanId,
      approverId: user.id,
      approverRole: parsed.data.approverRole as LendingApproverRole,
    });

    // Live notification: tell the applicant their loan was approved
    const loan = await prisma.softLoan.findUnique({
      where: { id: parsed.data.loanId },
      select: { applicantId: true, principal: true, status: true },
    });
    if (loan) {
      const isFinalApproval = loan.status === 'APPROVED';
      await createNotification({
        userId: loan.applicantId,
        type: 'LOAN',
        title: isFinalApproval ? 'Loan fully approved' : 'Loan approval recorded',
        body: isFinalApproval
          ? `Your soft loan of ${config.currency}${loan.principal} is fully approved and queued for disbursement.`
          : `Your soft loan of ${config.currency}${loan.principal} has one more approval to go.`,
        link: '/soft-loans',
      }).catch((err) => console.error('[notify] loan-approved failed:', err));
    }

    revalidatePath('/finance/soft-loan-applications');
    return { success: true };
  } catch (err: any) {
    return { error: err.message ?? 'Failed to approve loan.' };
  }
}

const rejectSchema = z.object({
  loanId: z.string().min(1),
  reason: z.string().min(5, 'Rejection reason required (min 5 chars).'),
});

export async function rejectLoanAction(formData: FormData) {
  const user = await requireUser();
  const parsed = rejectSchema.safeParse(Object.fromEntries(formData));
  if (!parsed.success) {
    return { error: parsed.error.issues[0]?.message ?? 'Invalid input.' };
  }
  try {
    await rejectLoan(parsed.data.loanId, user.id, parsed.data.reason);

    // Live notification: tell the applicant their loan was rejected
    const loan = await prisma.softLoan.findUnique({
      where: { id: parsed.data.loanId },
      select: { applicantId: true, principal: true },
    });
    if (loan) {
      await createNotification({
        userId: loan.applicantId,
        type: 'LOAN',
        title: 'Loan application rejected',
        body: `Your soft loan application for ${config.currency}${loan.principal} was rejected. Reason: ${parsed.data.reason.slice(0, 120)}`,
        link: '/soft-loans',
      }).catch((err) => console.error('[notify] loan-rejected failed:', err));
    }

    revalidatePath('/finance/soft-loan-applications');
    return { success: true };
  } catch (err: any) {
    return { error: err.message ?? 'Failed to reject loan.' };
  }
}

export async function disburseLoanAction(formData: FormData) {
  const user = await requireUser();
  if (!canActAs(user, canDisburseLoan)) {
    return { error: 'Only the Treasurer, Deputy Treasurer, CCD or Chairperson may disburse a loan.' };
  }
  const loanId = formData.get('loanId')?.toString();
  if (!loanId) return { error: 'Missing loanId.' };
  try {
    const result = await disburseLoan(loanId, user.id);

    // Live notification: tell the borrower their loan was disbursed
    const loan = await prisma.softLoan.findUnique({
      where: { id: loanId },
      select: { applicantId: true, principal: true },
    });
    if (loan) {
      await createNotification({
        userId: loan.applicantId,
        type: 'LOAN',
        title: 'Loan disbursed',
        body: `Your soft loan of ${config.currency}${loan.principal} has been disbursed.`,
        link: '/soft-loans',
      }).catch((err) => console.error('[notify] loan-disbursed failed:', err));
    }

    revalidatePath('/finance/soft-loan-applications');
    revalidatePath('/soft-loans');
    return { success: true, ...result };
  } catch (err: any) {
    return { error: err.message ?? 'Failed to disburse loan.' };
  }
}

const repaymentSchema = z.object({
  repaymentId: z.string().min(1),
  paidPrincipal: z.coerce.number().min(0),
  paidInterest: z.coerce.number().min(0),
});

export async function recordRepaymentAction(formData: FormData) {
  const user = await requireUser();
  if (!canActAs(user, canRecordLoanRepayment)) {
    return { error: 'Only the Treasurer, Deputy Treasurer or CCD may record a repayment.' };
  }
  const parsed = repaymentSchema.safeParse(Object.fromEntries(formData));
  if (!parsed.success) {
    return { error: parsed.error.issues[0]?.message ?? 'Invalid input.' };
  }
  try {
    await recordRepayment({
      repaymentId: parsed.data.repaymentId,
      paidPrincipal: parsed.data.paidPrincipal,
      paidInterest: parsed.data.paidInterest,
      recordedById: user.id,
    });

    // Live notification: tell the borrower their payment was recorded
    const repayment = await prisma.softLoanRepayment.findUnique({
      where: { id: parsed.data.repaymentId },
      include: { loan: { select: { applicantId: true } } },
    });
    if (repayment) {
      const total = parsed.data.paidPrincipal + parsed.data.paidInterest;
      await createNotification({
        userId: repayment.loan.applicantId,
        type: 'LOAN',
        title: 'Loan payment recorded',
        body: `Your loan payment of ${config.currency}${total.toFixed(2)} has been recorded.`,
        link: '/soft-loans',
      }).catch((err) => console.error('[notify] loan-payment failed:', err));
    }

    revalidatePath('/soft-loans');
    return { success: true };
  } catch (err: any) {
    return { error: err.message ?? 'Failed to record repayment.' };
  }
}

/**
 * Run the monthly default-detection pass manually. The Deputy Treasurer runs
 * this on the 6th of each month (when the salary-deducted repayments have
 * cleared). The Internal Auditor may not run it (by-laws Art. 6.1(b)(d)). Once a Supabase cron is wired up, this can be replaced by
 * a scheduled call to detectDefaults().
 */
export async function detectDefaultsAction() {
  const user = await requireUser();
  if (
    !hasAdminAccess(user) &&
    user.role !== 'TREASURER' &&
    user.role !== 'DEPUTY_TREASURER' &&
    user.role !== 'CHAIRPERSON'
  ) {
    return { error: 'Only the Treasurer, Deputy Treasurer or Chairperson may run this.' };
  }
  try {
    const result = await detectDefaults(new Date(), user.id);
    revalidatePath('/finance/soft-loan-defaults');
    revalidatePath('/governance/disputes');
    return { success: true, ...result };
  } catch (err: any) {
    return { error: err.message ?? 'Failed to run default detection.' };
  }
}

