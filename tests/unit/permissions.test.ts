/**
 * Unit tests for the role/permission helpers.
 *
 * The important behaviour here is the global admin override: `isAdmin` is
 * documented as bypassing every role check while leaving the visible role
 * label untouched. Before `canActAs` existed, some server actions applied
 * that override and others silently ignored it, which locked the platform
 * owner out of exactly the financial screens they need most.
 */

import { describe, it, expect } from 'vitest';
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

describe('hasAdminAccess', () => {
  it('is true for a user object with isAdmin true', () => {
    expect(hasAdminAccess({ isAdmin: true })).toBe(true);
  });

  it('is false for a user object with isAdmin false or missing', () => {
    expect(hasAdminAccess({ isAdmin: false })).toBe(false);
    expect(hasAdminAccess({})).toBe(false);
  });

  it('is false for a plain role string', () => {
    expect(hasAdminAccess('CHAIRPERSON')).toBe(false);
  });
});

describe('canActAs', () => {
  it('allows a user whose role passes the check', () => {
    expect(canActAs({ role: 'TREASURER', isAdmin: false }, canRecordContributions)).toBe(true);
  });

  it('allows an admin whose role does NOT pass the check', () => {
    // The Chairman is not in RECORD_CONTRIBUTION_ROLES, but isAdmin lets
    // the platform owner record contributions.
    expect(canActAs({ role: 'CHAIRPERSON', isAdmin: true }, canRecordContributions)).toBe(true);
    expect(canActAs({ role: 'CCD', isAdmin: true }, canRecordContributions)).toBe(true);
    expect(canActAs({ role: 'MEMBER', isAdmin: true }, canViewAllMembers)).toBe(true);
    expect(canActAs({ role: 'MEMBER', isAdmin: true }, canManageMembers)).toBe(true);
  });

  it('denies a non-admin whose role does not pass the check', () => {
    expect(canActAs({ role: 'CHAIRPERSON', isAdmin: false }, canRecordContributions)).toBe(false);
    expect(canActAs({ role: 'MEMBER', isAdmin: false }, canManageMembers)).toBe(false);
    expect(canActAs({ role: 'MEMBER', isAdmin: false }, canViewAllMembers)).toBe(false);
  });

  it('treats a missing isAdmin flag as not an admin', () => {
    expect(canActAs({ role: 'CHAIRPERSON' }, canRecordContributions)).toBe(false);
  });
});

describe('role sets', () => {
  it('excludes the Chairman and the Internal Auditor from recording by role alone', () => {
    // Worth pinning: the Chairman relies on the admin override, not on the
    // role list. If someone later adds CHAIRPERSON to this list, this test
    // tells them the override is no longer the thing doing the work.
    //
    // The Internal Auditor is excluded deliberately. By-laws Art. 6.1(b)(d)
    // bars it from recording, correcting or voiding a contribution, because
    // it is the role that audits the contribution register. If this ever
    // flips to true, the internal check has become self-review.
    expect(canRecordContributions('CHAIRPERSON')).toBe(false);
    expect(canRecordContributions('INTERNAL_AUDITOR')).toBe(false);
  });

  it('allows the Treasurer, Deputy Treasurer and CCD to record contributions', () => {
    expect(canRecordContributions('TREASURER')).toBe(true);
    expect(canRecordContributions('DEPUTY_TREASURER')).toBe(true);
    expect(canRecordContributions('CCD')).toBe(true);
  });

  it('denies the retired Finance Warrant role', () => {
    // FW was replaced by INTERNAL_AUDITOR. The enum value still exists in
    // Postgres and cannot be dropped, but no user should hold it once
    // scripts/role-fw-to-internal-auditor.sql has run.
    expect(canRecordContributions('FW')).toBe(false);
    expect(canViewReconciliation('FW')).toBe(false);
  });

  it('allows the Chairman to view all members', () => {
    expect(canViewAllMembers('CHAIRPERSON')).toBe(true);
    expect(canViewAllMembers('MEMBER')).toBe(false);
  });
});

describe('canViewReconciliation', () => {
  it('allows every officer', () => {
    for (const role of [
      'CHAIRPERSON',
      'VICE_CHAIRPERSON',
      'CCD',
      'INTERNAL_AUDITOR',
      'SECRETARY',
      'TREASURER',
      'DEPUTY_TREASURER',
      'TRUSTEE',
    ]) {
      expect(canViewReconciliation(role)).toBe(true);
    }
  });

  it('allows the internal auditor', () => {
    expect(canViewReconciliation('INTERNAL_AUDITOR')).toBe(true);
  });

  it('denies a plain member', () => {
    expect(canViewReconciliation('MEMBER')).toBe(false);
  });

  it('denies the plain-member sub-committee roles', () => {
    expect(canViewReconciliation('LSC_MEMBER')).toBe(false);
    expect(canViewReconciliation('BUSINESS_MEMBER')).toBe(false);
    expect(canViewReconciliation('FINANCE_MEMBER')).toBe(false);
  });

  it('lets the admin override reach it', () => {
    expect(canActAs({ role: 'MEMBER', isAdmin: true }, canViewReconciliation)).toBe(true);
    expect(canActAs({ role: 'MEMBER', isAdmin: false }, canViewReconciliation)).toBe(false);
    expect(canActAs({ role: 'MEMBER' }, canViewReconciliation)).toBe(false);
  });
});

describe('ADJUST_BUCKET_ROLES', () => {
  it('excludes the Internal Auditor, who would otherwise audit its own entries', () => {
    expect(ADJUST_BUCKET_ROLES).not.toContain('INTERNAL_AUDITOR');
    expect(ADJUST_BUCKET_ROLES).toContain('TREASURER');
    expect(ADJUST_BUCKET_ROLES).toContain('CCD');
  });
});

describe('canActAsAnyRole', () => {
  const LAND_ROLES = ['CCD', 'LSC_MEMBER', 'CHAIRPERSON', 'FW'];

  it('allows a user whose role is in the list', () => {
    expect(canActAsAnyRole({ role: 'CCD', isAdmin: false }, LAND_ROLES)).toBe(true);
    expect(canActAsAnyRole({ role: 'FW', isAdmin: false }, LAND_ROLES)).toBe(true);
  });

  it('denies a user whose role is not in the list', () => {
    expect(canActAsAnyRole({ role: 'MEMBER', isAdmin: false }, LAND_ROLES)).toBe(false);
    expect(canActAsAnyRole({ role: 'TREASURER', isAdmin: false }, LAND_ROLES)).toBe(false);
  });

  it('allows an admin whose role is not in the list', () => {
    // The land, businesses and reports pages gate on an inline role array
    // rather than one of the named helpers, so they need this separately.
    expect(canActAsAnyRole({ role: 'MEMBER', isAdmin: true }, LAND_ROLES)).toBe(true);
    expect(canActAsAnyRole({ role: 'CCD', isAdmin: true }, ['FW', 'CHAIRPERSON'])).toBe(true);
  });

  it('treats a missing isAdmin flag as not an admin', () => {
    expect(canActAsAnyRole({ role: 'MEMBER' }, LAND_ROLES)).toBe(false);
  });
});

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

