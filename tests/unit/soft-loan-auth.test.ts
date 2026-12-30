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
