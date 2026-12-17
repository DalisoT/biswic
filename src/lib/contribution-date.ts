/**
 * Correcting the date a payment was received
 * ----------------------------------------------------------------------------
 * The date received says when the money actually landed. It is what the
 * receipt says and what the member was told. A payment typed into the ledger
 * weeks after the money arrived, or one whose date was captured off the wrong
 * field of the form, gets the wrong date, and once it is on the ledger there
 * was no way to put it right.
 *
 * The rules live here, in pure form, so they can be tested without a
 * database and so the server action, the screen and the audit trail all agree
 * on what a date correction may do.
 *
 * THE RULES
 *
 *   1. The date must be a real calendar date. A hand-edited value such as
 *      2026-02-30 is not a date anybody was paid on.
 *   2. The date must not be in the future. A payment cannot have been
 *      received tomorrow.
 *   3. The date must not be before the cooperative was founded on
 *      22 July 2026. Nothing was received before the cooperative existed.
 *   4. The date must actually be different, or there is nothing to correct.
 *
 * WHAT A DATE EDIT DOES NOT TOUCH
 *
 * The date received is display and audit only. The arrears engine reads the
 * month and the year, so moving a date never changes what anybody owes, what
 * the kitty holds, or how a bucket is split. The amount, the period, the
 * payment method and the receipt number are all left alone.
 */

import { config } from './config';

/**
 * The date the cooperative was founded, as YYYY-MM-DD.
 *
 * The founding register was signed on 22 July 2026 and the first money in
 * the ledger is July 2026, so no payment can have been received before then.
 */
export const COOPERATIVE_START_KEY = '2026-07-22';

/**
 * A calendar date in the cooperative's own timezone, as YYYY-MM-DD.
 *
 * The date is computed in config.timezone (Africa/Lusaka), not the server's,
 * so a payment made at ten past nine in the evening in Lusaka is dated on
 * the day it was made and not on the next one.
 */
export function cooperativeDateKey(date: Date = new Date()): string {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: config.timezone,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).formatToParts(date);
  const part = (type: string): string => {
    const found = parts.find((p) => p.type === type);
    return found ? found.value : '';
  };
  return part('year') + '-' + part('month') + '-' + part('day');
}

/**
 * True for a real YYYY-MM-DD date. 2026-02-30 and 2026-13-01 are refused:
 * they are not dates anyone was paid on.
 */
export function isRealDateKey(value: string): boolean {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const parts = value.split('-').map(Number);
  const asDate = new Date(Date.UTC(parts[0], parts[1] - 1, parts[2]));
  return (
    asDate.getUTCFullYear() === parts[0] &&
    asDate.getUTCMonth() === parts[1] - 1 &&
    asDate.getUTCDate() === parts[2]
  );
}

export interface ContributionDateEditInput {
  /** The date the payment is recorded as received today. */
  current: string;
  /** The date the payment should be recorded as received. */
  target: string;
  /** Today, in the cooperative's timezone. */
  today: string;
}

export type ContributionDateEditCheck =
  | { ok: true }
  | { ok: false; error: string };

/**
 * Decide whether a payment's date received may be corrected.
 *
 * Returns the reason a correction is refused, so the treasurer is told
 * exactly what is wrong instead of the form failing silently.
 */
export function checkContributionDateEdit(
  input: ContributionDateEditInput,
): ContributionDateEditCheck {
  const { current, target, today } = input;

  if (!isRealDateKey(target)) {
    return {
      ok: false,
      error: 'That is not a real date. Pick the date from the calendar.',
    };
  }

  if (target > today) {
    return {
      ok: false,
      error:
        'A payment cannot have been received in the future. The latest date ' +
        'you can use is ' + today + '.',
    };
  }

  if (target < COOPERATIVE_START_KEY) {
    return {
      ok: false,
      error:
        'The cooperative was founded on 22 July 2026, so no payment can be ' +
        'recorded as received before that date.',
    };
  }

  if (target === current) {
    return {
      ok: false,
      error: 'That is already the date this payment is recorded as received.',
    };
  }

  return { ok: true };
}
