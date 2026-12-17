/**
 * Terms acceptance state.
 * ----------------------------------------------------------------------------
 * Acceptance is stored as an append-only AuditLog row (action TERMS_ACCEPTED)
 * with the accepted version in afterValue. There is no dedicated column and no
 * migration: AuditLog.action is a plain text column and is already indexed on
 * (action, createdAt) and (userId, createdAt).
 *
 * Data Protection Act, No. 3 of 2021 s.15(4) requires a data controller to be
 * able to DEMONSTRATE that the data subject consented. This row is that record.
 */

import { prisma } from '@/lib/db';
import { TERMS_VERSION } from '@/lib/legal';

export const TERMS_ACTION = 'TERMS_ACCEPTED';

export type TermsAcceptance = {
  version: string | null;
  acceptedAt: Date;
};

export async function getLatestTermsAcceptance(
  userId: string
): Promise<TermsAcceptance | null> {
  const row = await prisma.auditLog.findFirst({
    where: { userId, action: TERMS_ACTION },
    orderBy: { createdAt: 'desc' },
    select: { createdAt: true, afterValue: true },
  });
  if (!row) return null;

  const after = row.afterValue as { version?: unknown } | null;
  const version = typeof after?.version === 'string' ? after.version : null;
  return { version, acceptedAt: row.createdAt };
}

export async function hasAcceptedCurrentTerms(userId: string): Promise<boolean> {
  const latest = await getLatestTermsAcceptance(userId);
  return latest !== null && latest.version === TERMS_VERSION;
}
