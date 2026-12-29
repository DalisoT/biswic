/**
 * Audit Log Service (S6)
 * ----------------------------------------------------------------------------
 * Every state-changing action MUST go through this service.
 * The audit log is append-only at the application layer.
 * (Production should also add a Postgres trigger to enforce at DB layer.)
 */

import { prisma } from './db';

export interface AuditLogInput {
  userId?: string | null;
  action: string;
  entity: string;
  entityId?: string | null;
  beforeValue?: unknown;
  afterValue?: unknown;
  ipAddress?: string | null;
  userAgent?: string | null;
  notes?: string | null;
}

export async function logAudit(input: AuditLogInput): Promise<void> {
  try {
    await prisma.auditLog.create({
      data: {
        userId: input.userId ?? null,
        action: input.action,
        entity: input.entity,
        entityId: input.entityId ?? null,
        // Prisma's Json? field accepts InputJsonValue directly - it serializes for us.
        beforeValue: (input.beforeValue as any) ?? null,
        afterValue: (input.afterValue as any) ?? null,
        ipAddress: input.ipAddress ?? null,
        userAgent: input.userAgent ?? null,
        notes: input.notes ?? null,
      },
    });
  } catch (err) {
    // Audit log failures must NOT crash the application, but should be visible.
    console.error('AUDIT LOG FAILURE:', err, input);
  }
}

/**
 * Common action constants
 */
export const AUDIT_ACTIONS = {
  LOGIN: 'LOGIN',
  LOGOUT: 'LOGOUT',
  FAILED_LOGIN: 'FAILED_LOGIN',
  LOGIN_BLOCKED: 'LOGIN_BLOCKED',
  PASSWORD_RESET_REQUESTED: 'PASSWORD_RESET_REQUESTED',
  LOCKOUT: 'LOCKOUT',
  LOCKOUT_CLEARED: 'LOCKOUT_CLEARED',
  TERMS_ACCEPTED: 'TERMS_ACCEPTED',
  CREATE: 'CREATE',
  UPDATE: 'UPDATE',
  DELETE: 'DELETE',
  CONTRIBUTION_RECORDED: 'CONTRIBUTION_RECORDED',
  CONTRIBUTION_MOVED: 'CONTRIBUTION_MOVED',
  CONTRIBUTION_SPLIT: 'CONTRIBUTION_SPLIT',
  CONTRIBUTION_VOIDED: 'CONTRIBUTION_VOIDED',
  CONTRIBUTION_DATE_EDITED: 'CONTRIBUTION_DATE_EDITED',
  CONTRIBUTION_RESTORED: 'CONTRIBUTION_RESTORED',
  MEETING_SCHEDULED: 'MEETING_SCHEDULED',
  MEETING_MINUTES_POSTED: 'MEETING_MINUTES_POSTED',
  DOCUMENT_UPLOADED: 'DOCUMENT_UPLOADED',
  DOCUMENT_UPDATED: 'DOCUMENT_UPDATED',
  MEMBER_ADDED: 'MEMBER_ADDED',
  MEMBER_EDITED: 'MEMBER_EDITED',
  MEMBER_REMOVED: 'MEMBER_REMOVED',
  BUCKET_TRANSFER: 'BUCKET_TRANSFER',
  BUCKET_ADJUSTED: 'BUCKET_ADJUSTED',
  ADMIN_EXPENSE_RECORDED: 'ADMIN_EXPENSE_RECORDED',
  ADMIN_EXPENSE_VOIDED: 'ADMIN_EXPENSE_VOIDED',
  CAP_OVERRIDE: 'CAP_OVERRIDE',
  QUIZ_ATTEMPT: 'QUIZ_ATTEMPT',
  LESSON_COMPLETED: 'LESSON_COMPLETED',
} as const;
