'use server';

/**
 * Member-facing notification actions. The helpers that create and broadcast
 * notifications live in src/server/notifications.ts, which is not a server
 * action file.
 */

import { revalidatePath } from 'next/cache';
import { z } from 'zod';
import { prisma } from '@/lib/db';
import { requireUser } from '@/lib/auth/require-user';
import { markAllRead } from '@/server/notifications';

const idSchema = z.object({ id: z.string().uuid() });

/** Mark a single notification as read. The user can only mark their own. */
export async function markNotificationReadAction(formData: FormData) {
  const user = await requireUser();
  const parsed = idSchema.safeParse({ id: formData.get('id') });
  if (!parsed.success) return { error: 'Invalid id' };
  await prisma.notification.updateMany({
    where: { id: parsed.data.id, userId: user.id },
    data: { read: true },
  });
  revalidatePath('/notifications');
  return { success: true };
}

/** Mark all of the current user's notifications as read. */
export async function markAllNotificationsReadAction() {
  const user = await requireUser();
  await markAllRead(user.id);
  revalidatePath('/notifications');
  return { success: true };
}
