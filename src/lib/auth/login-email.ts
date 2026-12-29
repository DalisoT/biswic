/**
 * Login email resolution and auth-account drift detection.
 * ----------------------------------------------------------------------------
 * Sign-in resolves a service number to the public."User" row and then hands
 * Supabase Auth one address: the member's email, or -- when that is null -- the
 * RFC-2606 sentinel that scripts/clear-placeholder-emails.ts writes to
 * auth.users. If the address on the auth account is not the same, Supabase
 * rejects the sign-in before the password is compared.
 *
 * These helpers are pure so the rule lives in one place and can be unit tested.
 */

/** Domain of the undeliverable sentinel address used for members with no email. */
export const SENTINEL_DOMAIN = 'biswic.invalid';

/** Domains used for seeded or placeholder addresses. None of them can receive mail. */
export const PLACEHOLDER_DOMAINS = ['biswic.coop', 'biswic.local', 'biswic.invalid'];

function normalise(email: string | null | undefined): string {
  return (email ?? '').trim().toLowerCase();
}

export function sentinelEmailFor(serviceNumber: string): string {
  return 'null+' + serviceNumber.trim().toLowerCase() + '@' + SENTINEL_DOMAIN;
}

export function isSentinelEmail(email: string | null | undefined): boolean {
  return normalise(email).endsWith('@' + SENTINEL_DOMAIN);
}

export function isPlaceholderEmail(email: string | null | undefined): boolean {
  const e = normalise(email);
  if (!e) return false;
  return PLACEHOLDER_DOMAINS.some((d) => e.endsWith('@' + d));
}

export function isRealEmail(email: string | null | undefined): boolean {
  return normalise(email).length > 0 && !isPlaceholderEmail(email);
}

/** The address the app sends to Supabase Auth for this member. */
export function loginEmailFor(
  userEmail: string | null | undefined,
  serviceNumber: string
): string {
  const e = normalise(userEmail);
  return e.length > 0 ? e : sentinelEmailFor(serviceNumber);
}

export type AuthDrift = 'ok' | 'missing' | 'mismatch';

/**
 * 'missing'  -- no auth account for the member row at all
 * 'mismatch' -- the auth account exists but carries a different address
 * 'ok'       -- the address the app sends is the address Supabase knows
 */
export function classifyAuthDrift(params: {
  userEmail: string | null | undefined;
  authEmail: string | null | undefined;
  serviceNumber: string;
}): AuthDrift {
  if (normalise(params.authEmail).length === 0) return 'missing';
  return normalise(params.authEmail) === loginEmailFor(params.userEmail, params.serviceNumber)
    ? 'ok'
    : 'mismatch';
}
