/**
 * Notification helpers.
 * ----------------------------------------------------------------------------
 * NOT a 'use server' file. Every export of a 'use server' file becomes a
 * callable server action, and these four are called by server code on behalf
 * of a member; a browser must never be able to invoke them directly.
 */

import { prisma } from '@/lib/db';
import { OFFICER_ROLES } from '@/lib/permissions';

/** Mark all notifications for a user as read. */
export async function markAllRead(userId: string): Promise<void> {
  await prisma.notification.updateMany({
    where: { userId, read: false },
    data: { read: true },
  });
}

/** Create a notification for one user. */
export async function createNotification(input: {
  userId: string;
  type: string;
  title: string;
  body: string;
  link?: string;
}): Promise<void> {
  await prisma.notification.create({
    data: {
      userId: input.userId,
      type: input.type,
      title: input.title,
      body: input.body,
      link: input.link,
    },
  });
}

/** Broadcast a notification to every active member. */
export async function notifyAllMembers(input: {
  type: string;
  title: string;
  body: string;
  link?: string;
  excludeUserId?: string;
}): Promise<number> {
  const members = await prisma.user.findMany({
    where: {
      isActive: true,
      ...(input.excludeUserId ? { id: { not: input.excludeUserId } } : {}),
    },
    select: { id: true },
  });
  if (members.length === 0) return 0;
  await prisma.notification.createMany({
    data: members.map((m) => ({
      userId: m.id,
      type: input.type,
      title: input.title,
      body: input.body,
      link: input.link,
    })),
  });
  return members.length;
}

/**
 * Broadcast a notification to "the people who need to know": everyone with
 * isAdmin = true plus the core officer roles.
 */
export async function notifyAdmins(input: {
  type: string;
  title: string;
  body: string;
  link?: string;
  excludeUserId?: string;
}): Promise<number> {
  const admins = await prisma.user.findMany({
    where: {
      isActive: true,
      OR: [{ isAdmin: true }, { role: { in: OFFICER_ROLES } }],
      ...(input.excludeUserId ? { id: { not: input.excludeUserId } } : {}),
    },
    select: { id: true },
  });
  if (admins.length === 0) return 0;
  await prisma.notification.createMany({
    data: admins.map((a) => ({
      userId: a.id,
      type: input.type,
      title: input.title,
      body: input.body,
      link: input.link,
    })),
  });
  return admins.length;
}
