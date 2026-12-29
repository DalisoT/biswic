'use server';

/**
 * Officer action: bring a member's Supabase Auth account into line with the
 * member row so they can sign in.
 * ----------------------------------------------------------------------------
 * Backs /admin/login-health. Three cases, in order of preference:
 *   1. the member row has a real email   -> put it on the auth account;
 *   2. the auth account has a real email -> copy it onto the member row;
 *   3. neither side has a real email    -> standardise on the sentinel.
 *
 * It never creates an auth account: the admin API cannot be given the member
 * row's id, so the handle_new_auth_user trigger would try to insert a second
 * public."User" row with the same service number. Missing accounts are created
 * by scripts/repair-member-login.sql, which can.
 */

import { revalidatePath } from 'next/cache';
import { prisma } from '@/lib/db';
import { createAdminClient } from '@/lib/supabase/admin';
import { requireUser } from '@/lib/auth/require-user';
import { logAudit, AUDIT_ACTIONS } from '@/lib/audit';
import { isRealEmail, sentinelEmailFor } from '@/lib/auth/login-email';

const ALLOWED = [
  'CHAIRPERSON',
  'VICE_CHAIRPERSON',
  'SECRETARY',
  'TREASURER',
  'DEPUTY_TREASURER',
  'CCD',
];

export type SyncAuthEmailResult = { error?: string; success?: boolean; message?: string };

export async function syncAuthEmailAction(
  formData: FormData
): Promise<SyncAuthEmailResult> {
  const user = await requireUser();
  if (!user.isAdmin && !ALLOWED.includes(user.role)) {
    return { error: 'Only officers may sync login accounts.' };
  }

  const memberId = String(formData.get('memberId') ?? '');
  if (!memberId) return { error: 'Missing memberId.' };

  const target = await prisma.user.findUnique({
    where: { id: memberId },
    select: { id: true, serviceNumber: true, fullName: true, email: true },
  });
  if (!target) return { error: 'Member not found.' };

  const admin = createAdminClient();
  const { data, error: lookupError } = await admin.auth.admin.getUserById(target.id);
  if (lookupError || !data?.user) {
    return {
      error: 'No Supabase auth account for this member. Create it with scripts/repair-member-login.sql.',
    };
  }

  const authEmail = data.user.email?.trim().toLowerCase() ?? '';
  const memberEmail = target.email?.trim().toLowerCase() ?? '';
  let note: string;

  if (isRealEmail(memberEmail)) {
    if (authEmail === memberEmail) return { success: true, message: 'Already in sync.' };
    const { error } = await admin.auth.admin.updateUserById(target.id, {
      email: memberEmail,
      email_confirm: true,
    });
    if (error) return { error: 'Could not update the auth account: ' + error.message };
    note = 'auth account email set to the member email ' + memberEmail;
  } else if (isRealEmail(authEmail)) {
    await prisma.user.update({ where: { id: target.id }, data: { email: authEmail } });
    note = 'member email set to the auth account email ' + authEmail;
  } else {
    const sentinel = sentinelEmailFor(target.serviceNumber);
    if (authEmail !== sentinel) {
      const { error } = await admin.auth.admin.updateUserById(target.id, {
        email: sentinel,
        email_confirm: true,
      });
      if (error) return { error: 'Could not update the auth account: ' + error.message };
    }
    await prisma.user.update({ where: { id: target.id }, data: { email: null } });
    note = 'standardised on the sentinel address';
  }

  await logAudit({
    userId: user.id,
    action: AUDIT_ACTIONS.MEMBER_EDITED,
    entity: 'User',
    entityId: target.id,
    notes: 'Login account synced for ' + target.serviceNumber + ': ' + note,
  });

  revalidatePath('/admin/login-health');
  return { success: true, message: target.serviceNumber + ' is in sync.' };
}
