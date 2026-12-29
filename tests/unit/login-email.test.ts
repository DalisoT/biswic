import { describe, it, expect } from 'vitest';
import {
  classifyAuthDrift,
  isPlaceholderEmail,
  isRealEmail,
  isSentinelEmail,
  loginEmailFor,
  sentinelEmailFor,
} from '../../src/lib/auth/login-email';

describe('sentinelEmailFor', () => {
  it('is unique per service number and undeliverable', () => {
    expect(sentinelEmailFor('106108')).toBe('null+106108@biswic.invalid');
    expect(sentinelEmailFor(' 106000 ')).toBe('null+106000@biswic.invalid');
  });
});

describe('loginEmailFor', () => {
  it('uses the member email when one is on file', () => {
    expect(loginEmailFor('Member@Example.com', '106108')).toBe('member@example.com');
  });

  it('falls back to the sentinel when the email is null or blank', () => {
    expect(loginEmailFor(null, '106108')).toBe('null+106108@biswic.invalid');
    expect(loginEmailFor('   ', '106108')).toBe('null+106108@biswic.invalid');
  });
});

describe('email classification', () => {
  it('recognises the sentinel and the seeded placeholders', () => {
    expect(isSentinelEmail('null+106108@biswic.invalid')).toBe(true);
    expect(isPlaceholderEmail('106108@biswic.coop')).toBe(true);
    expect(isPlaceholderEmail('chewe.j@biswic.local')).toBe(true);
    expect(isRealEmail('106108@biswic.coop')).toBe(false);
    expect(isRealEmail(null)).toBe(false);
    expect(isRealEmail('member@example.com')).toBe(true);
  });
});

describe('classifyAuthDrift', () => {
  it('reports a missing auth account', () => {
    expect(classifyAuthDrift({ userEmail: null, authEmail: null, serviceNumber: '106108' })).toBe('missing');
  });

  it('reports ok when the member has no email and the auth account holds the sentinel', () => {
    expect(
      classifyAuthDrift({ userEmail: null, authEmail: 'null+106108@biswic.invalid', serviceNumber: '106108' })
    ).toBe('ok');
  });

  it('reports a mismatch when the auth account still holds a seeded placeholder', () => {
    expect(
      classifyAuthDrift({ userEmail: null, authEmail: '106108@biswic.coop', serviceNumber: '106108' })
    ).toBe('mismatch');
  });

  it('reports a mismatch when the member row has a real email the auth account does not', () => {
    expect(
      classifyAuthDrift({ userEmail: 'member@example.com', authEmail: 'null+106108@biswic.invalid', serviceNumber: '106108' })
    ).toBe('mismatch');
  });

  it('ignores case and surrounding spaces', () => {
    expect(
      classifyAuthDrift({ userEmail: ' Member@Example.com ', authEmail: 'member@example.com', serviceNumber: '106108' })
    ).toBe('ok');
  });
});
