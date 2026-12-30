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
