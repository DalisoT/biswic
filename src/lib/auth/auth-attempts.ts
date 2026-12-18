/**
 * App-layer login lockout (S6 hardening).
 * ----------------------------------------------------------------------------
 * Uses the existing User.failedLoginAttempts + User.lockedUntil columns
 * (declared in prisma/schema.prisma). Per the runbook, we deliberately
 * do NOT create a separate AuthAttempt table -- the User fields are
 * sufficient for the 5-attempts / 30-minute rule and avoid extra schema.
 *
 * Every transition writes an AuditLog row so the S6 "audit log everything"
 * rule is satisfied even when the lockout is at the application layer.
 */

import { prisma } from '@/lib/db';
import { config } from '@/lib/config';
import { logAudit, AUDIT_ACTIONS } from '@/lib/audit';

const MAX_ATTEMPTS = config.loginMaxAttempts; // 10 (was 5 pre-rollout)
const LOCKOUT_MINUTES = config.loginLockoutMinutes; // 15 (was 30 pre-rollout)

export type LockoutState = {
  locked: boolean;
  until?: Date;
};

/**
 * Check whether the user behind a service number is currently locked out.
 * Used at the top of signInAction BEFORE attempting to verify the password.
 */
export async function checkLockout(serviceNumber: string): Promise<LockoutState> {
  const user = await prisma.user.findUnique({
    where: { serviceNumber },
    select: { id: true, lockedUntil: true },
  });
  if (!user?.lockedUntil) return { locked: false };
  if (user.lockedUntil > new Date()) {
    return { locked: true, until: user.lockedUntil };
  }
  return { locked: false };
}

/**
 * Increment failedLoginAttempts. If the threshold is reached, set
 * lockedUntil to now + LOCKOUT_MINUTES. Logs to AuditLog either way.
 *
 * Returns the post-update lockout state so the caller can decide whether
 * to throw.
 */
export async function recordFailedLogin(opts: {
  userId: string;
  serviceNumber: string;
  ipAddress: string;
  userAgent: string;
}): Promise<{ locked: boolean; attempts: number; until?: Date }> {
  const user = await prisma.user.findUnique({
    where: { id: opts.userId },
    select: { failedLoginAttempts: true },
  });
  const previous = user?.failedLoginAttempts ?? 0;
  const next = previous + 1;
  const shouldLock = next >= MAX_ATTEMPTS;
  const until = shouldLock
    ? new Date(Date.now() + LOCKOUT_MINUTES * 60 * 1000)
    : null;

  await prisma.user.update({
    where: { id: opts.userId },
    data: {
      failedLoginAttempts: next,
      lockedUntil: until,
    },
  });

  await logAudit({
    userId: opts.userId,
    action: AUDIT_ACTIONS.FAILED_LOGIN,
    entity: 'User',
    entityId: opts.userId,
    ipAddress: opts.ipAddress,
    userAgent: opts.userAgent,
    notes: shouldLock
      ? `Locked for ${LOCKOUT_MINUTES} minutes after ${next} failed attempts (service ${opts.serviceNumber})`
      : `Wrong password (attempt ${next}/${MAX_ATTEMPTS}, service ${opts.serviceNumber})`,
  });

  if (shouldLock) {
    await logAudit({
      userId: opts.userId,
      action: AUDIT_ACTIONS.LOCKOUT,
      entity: 'User',
      entityId: opts.userId,
      ipAddress: opts.ipAddress,
      userAgent: opts.userAgent,
      notes: `Account locked for ${LOCKOUT_MINUTES} minutes`,
    });
  }

  return { locked: shouldLock, attempts: next, until: until ?? undefined };
}

/**
 * IP-based throttle, alongside the per-account lockout above.
 * ----------------------------------------------------------------------------
 * The per-account lockout can be turned against a member: anyone who knows a
 * service number can fail ten sign-ins and lock them out. To slow that down,
 * and to stop one host trying many service numbers, count recent FAILED_LOGIN
 * rows from the same address (already written to the AuditLog with ipAddress)
 * and refuse further attempts once the window is full.
 *
 * No new table: AuditLog is indexed on (action, createdAt) and every failed
 * attempt is already recorded there.
 */
const IP_WINDOW_MINUTES = 15;
const IP_FAILED_LOGIN_LIMIT = 25;

export async function isIpThrottled(ipAddress: string): Promise<boolean> {
  if (!ipAddress || ipAddress === 'unknown') return false;
  const since = new Date(Date.now() - IP_WINDOW_MINUTES * 60 * 1000);
  const recentFailures = await prisma.auditLog.count({
    where: {
      action: AUDIT_ACTIONS.FAILED_LOGIN,
      ipAddress,
      createdAt: { gte: since },
    },
  });
  return recentFailures >= IP_FAILED_LOGIN_LIMIT;
}

/**
 * Password-reset request throttle. Counts PASSWORD_RESET_REQUESTED rows from
 * the same address in the same window; when the allowance is spent the caller
 * skips sending the email but returns the same message as usual.
 */
const IP_RESET_REQUEST_LIMIT = 10;

export async function allowPasswordResetRequest(
  ipAddress: string,
  userAgent: string,
  serviceNumber: string
): Promise<boolean> {
  if (ipAddress && ipAddress !== 'unknown') {
    const since = new Date(Date.now() - IP_WINDOW_MINUTES * 60 * 1000);
    const recent = await prisma.auditLog.count({
      where: {
        action: AUDIT_ACTIONS.PASSWORD_RESET_REQUESTED,
        ipAddress,
        createdAt: { gte: since },
      },
    });
    if (recent >= IP_RESET_REQUEST_LIMIT) return false;
  }
  await logAudit({
    action: AUDIT_ACTIONS.PASSWORD_RESET_REQUESTED,
    entity: 'User',
    entityId: serviceNumber,
    ipAddress,
    userAgent,
    notes: 'Password reset email requested',
  });
  return true;
}

/**
 * Clear the counters on a successful sign-in.
 */
export async function clearFailedLogins(userId: string): Promise<void> {
  await prisma.user.update({
    where: { id: userId },
    data: { failedLoginAttempts: 0, lockedUntil: null },
  });
}

/**
 * Admin override: clear a member's lockout + counter so they can sign in
 * again immediately. Permission-gated by the caller (see the
 * /admin/lockouts page which checks for an officer role before
 * exposing this action).
 *
 * Logs to AuditLog so the override is traceable.
 */
export async function clearLockoutAsAdmin(opts: {
  actorId: string;
  actorRole: string;
  targetUserId: string;
  ipAddress: string;
  userAgent: string;
}): Promise<{ ok: true } | { ok: false; reason: string }> {
  const ALLOWED = [
    'CHAIRPERSON',
    'VICE_CHAIRPERSON',
    'SECRETARY',
    'TREASURER',
    'DEPUTY_TREASURER',
    'CCD',
  ];
  if (!ALLOWED.includes(opts.actorRole)) {
    return { ok: false, reason: 'Only officers may clear a lockout.' };
  }
  await prisma.user.update({
    where: { id: opts.targetUserId },
    data: { failedLoginAttempts: 0, lockedUntil: null },
  });
  await logAudit({
    userId: opts.actorId,
    action: AUDIT_ACTIONS.LOCKOUT_CLEARED,
    entity: 'User',
    entityId: opts.targetUserId,
    ipAddress: opts.ipAddress,
    userAgent: opts.userAgent,
    notes: `Lockout cleared by officer (role=${opts.actorRole})`,
  });
  return { ok: true };
}
