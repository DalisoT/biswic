import { describe, it, expect } from 'vitest';
import {
  COOPERATIVE_START_KEY,
  checkContributionDateEdit,
  cooperativeDateKey,
  isRealDateKey,
} from '../../src/lib/contribution-date';

describe('cooperativeDateKey', () => {
  it('dates a moment by the day it was in Lusaka, not by the server day', () => {
    // 21:59 UTC is 23:59 in Lusaka, so still the 16th.
    expect(cooperativeDateKey(new Date('2026-12-16T21:59:00Z'))).toBe('2026-12-16');
  });

  it('rolls over to the next day at midnight in Lusaka', () => {
    // 22:01 UTC is 00:01 on the 17th in Lusaka.
    expect(cooperativeDateKey(new Date('2026-12-16T22:01:00Z'))).toBe('2026-12-17');
  });

  it('dates the founding instant on the day the register was signed', () => {
    expect(cooperativeDateKey(new Date('2026-07-22T12:00:00Z'))).toBe(
      COOPERATIVE_START_KEY,
    );
  });
});

describe('isRealDateKey', () => {
  it('accepts a real date', () => {
    expect(isRealDateKey('2026-11-30')).toBe(true);
  });

  it('refuses the thirtieth of February', () => {
    expect(isRealDateKey('2026-02-30')).toBe(false);
  });

  it('refuses a malformed key', () => {
    expect(isRealDateKey('30-11-2026')).toBe(false);
    expect(isRealDateKey('2026-11')).toBe(false);
  });
});

describe('checkContributionDateEdit', () => {
  const today = '2026-12-17';

  it('accepts a real date in the past', () => {
    const check = checkContributionDateEdit({
      current: '2026-12-17',
      target: '2026-11-30',
      today,
    });
    expect(check.ok).toBe(true);
  });

  it('accepts today', () => {
    const check = checkContributionDateEdit({
      current: '2026-12-16',
      target: today,
      today,
    });
    expect(check.ok).toBe(true);
  });

  it('accepts the founding date itself', () => {
    const check = checkContributionDateEdit({
      current: '2026-12-17',
      target: COOPERATIVE_START_KEY,
      today,
    });
    expect(check.ok).toBe(true);
  });

  it('refuses a date in the future', () => {
    const check = checkContributionDateEdit({
      current: '2026-12-17',
      target: '2026-12-18',
      today,
    });
    expect(check.ok).toBe(false);
    if (!check.ok) expect(check.error).toContain('future');
  });

  it('refuses a date that is not a real date', () => {
    const check = checkContributionDateEdit({
      current: '2026-12-17',
      target: '2026-02-30',
      today,
    });
    expect(check.ok).toBe(false);
  });

  it('refuses a date before the cooperative was founded', () => {
    const check = checkContributionDateEdit({
      current: '2026-12-17',
      target: '2026-07-21',
      today,
    });
    expect(check.ok).toBe(false);
    if (!check.ok) expect(check.error).toContain('founded');
  });

  it('refuses a date that is not a change', () => {
    const check = checkContributionDateEdit({
      current: '2026-12-17',
      target: '2026-12-17',
      today,
    });
    expect(check.ok).toBe(false);
  });
});
