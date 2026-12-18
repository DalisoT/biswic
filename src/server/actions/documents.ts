'use server';

/**
 * Document management server actions.
 * ----------------------------------------------------------------------------
 * Corrects the descriptive metadata (title and description) of a document that
 * has already been uploaded. The file itself is not touched: its storage path
 * (fileUrl), file type and file size stay as uploaded.
 */

import { revalidatePath } from 'next/cache';
import { z } from 'zod';
import { requireUser } from '@/lib/auth/require-user';
import { prisma } from '@/lib/db';
import { canManageDocuments, canActAs } from '@/lib/permissions';
import { logAudit, AUDIT_ACTIONS } from '@/lib/audit';

const updateSchema = z.object({
  documentId: z.string().min(1, 'A document is required.'),
  title: z.string().trim().min(1, 'A title is required.').max(200, 'The title is too long.'),
  description: z.string().trim().max(2000, 'The description is too long.').optional(),
});

export type UpdateDocumentResult = { error?: string; success?: boolean };

export async function updateDocumentAction(
  formData: FormData
): Promise<UpdateDocumentResult> {
  const user = await requireUser();

  if (!canActAs(user, canManageDocuments)) {
    return { error: 'Only the Chairperson, Secretary or CCD may edit documents.' };
  }

  const parsed = updateSchema.safeParse({
    documentId: formData.get('documentId'),
    title: formData.get('title'),
    description: formData.get('description') ?? '',
  });
  if (!parsed.success) {
    return { error: parsed.error.issues[0]?.message ?? 'Invalid input.' };
  }
  const data = parsed.data;

  const before = await prisma.document.findUnique({
    where: { id: data.documentId },
    select: { id: true, title: true, description: true },
  });
  if (!before) {
    return { error: 'Document not found.' };
  }

  const description = data.description ? data.description : null;

  await prisma.document.update({
    where: { id: before.id },
    data: { title: data.title, description },
  });

  await logAudit({
    userId: user.id,
    action: AUDIT_ACTIONS.DOCUMENT_UPDATED,
    entity: 'Document',
    entityId: before.id,
    beforeValue: { title: before.title, description: before.description },
    afterValue: { title: data.title, description },
  });

  revalidatePath('/documents');
  revalidatePath('/documents/' + before.id + '/edit');

  return { success: true };
}
