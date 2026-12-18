import { NextRequest, NextResponse } from 'next/server';
import { requireUser } from '@/lib/auth/require-user';
import { prisma } from '@/lib/db';
import { canManageDocuments, canActAs } from '@/lib/permissions';
import { logAudit, AUDIT_ACTIONS } from '@/lib/audit';
import { uploadDocument } from '@/lib/supabase/storage';
import { z } from 'zod';
import { notifyAllMembers, notifyAdmins } from '@/server/actions/notifications';

const MAX_FILE_BYTES = 10 * 1024 * 1024;

const metaSchema = z.object({
  title: z.string().min(1, 'A title is required.'),
  description: z.string().optional(),
  category: z.enum(['CONSTITUTION', 'MEETING_MINUTES', 'AUDIT_REPORT', 'LAND_DEED', 'BUSINESS_CONTRACT', 'ANNUAL_REPORT', 'POLICY', 'OTHER']),
  accessLevel: z.enum(['PUBLIC', 'MEMBER', 'OFFICER', 'EXECUTIVE', 'RESTRICTED']).default('MEMBER'),
});

const linkSchema = z.object({
  fileUrl: z.string().min(1),
  fileType: z.string().min(1),
  fileSize: z.coerce.number().int().positive(),
});

export async function POST(req: NextRequest) {
  const user = await requireUser();

  if (!canActAs(user, canManageDocuments)) {
    return NextResponse.json({ error: 'Forbidden' }, { status: 403 });
  }

  const formData = await req.formData();
  const raw = Object.fromEntries(formData);

  const meta = metaSchema.safeParse(raw);
  if (!meta.success) {
    return NextResponse.json({ error: meta.error.issues.map((i) => i.message).join(', ') }, { status: 400 });
  }

  // Two ways in: a file to store, or a pointer to something already stored.
  const entry = formData.get('file');
  let fileUrl: string;
  let fileType: string;
  let fileSize: number;

  if (entry && typeof entry !== 'string') {
    const file = entry as File;

    if (file.size <= 0) {
      return NextResponse.json({ error: 'The file is empty.' }, { status: 400 });
    }
    if (file.size > MAX_FILE_BYTES) {
      return NextResponse.json({ error: 'The file is larger than 10 MB.' }, { status: 400 });
    }

    const safeName =
      file.name.replace(/[^a-zA-Z0-9._-]+/g, '-').replace(/^-+/, '').slice(-120) || 'document';
    const path = Date.now() + '-' + safeName;

    try {
      await uploadDocument(path, file, file.type || 'application/octet-stream');
    } catch (err) {
      console.error('[documents] upload failed:', err);
      return NextResponse.json({ error: 'The file could not be stored.' }, { status: 500 });
    }

    fileUrl = path;
    fileType = file.type || 'application/octet-stream';
    fileSize = file.size;
  } else {
    const link = linkSchema.safeParse(raw);
    if (!link.success) {
      return NextResponse.json({ error: 'Provide a file to upload.' }, { status: 400 });
    }
    fileUrl = link.data.fileUrl;
    fileType = link.data.fileType;
    fileSize = link.data.fileSize;
  }

  const doc = await prisma.document.create({
    data: {
      title: meta.data.title,
      description: meta.data.description || null,
      category: meta.data.category,
      accessLevel: meta.data.accessLevel,
      fileUrl,
      fileType,
      fileSize,
      uploadedById: user.id,
    },
  });

  await logAudit({
    userId: user.id,
    action: AUDIT_ACTIONS.DOCUMENT_UPLOADED,
    entity: 'Document',
    entityId: doc.id,
    afterValue: { title: doc.title, category: doc.category },
  });

  // Notify recipients based on access level. We use the accessLevel to decide
  // who "needs to know" — PUBLIC/MEMBER go to everyone, OFFICER/EXECUTIVE go
  // to the officer pool, RESTRICTED goes only to the Chair.
  const link = '/documents';
  const title = `New document: ${doc.title}`;
  const body = `${doc.category.replace(/_/g, ' ').toLowerCase()} uploaded (${doc.accessLevel.toLowerCase()} access).`;

  let recipientCount = 0;
  try {
    if (doc.accessLevel === 'RESTRICTED') {
      const chairs = await prisma.user.findMany({
        where: { isActive: true, OR: [{ isAdmin: true }, { role: 'CHAIRPERSON' }] },
        select: { id: true },
      });
      if (chairs.length > 0) {
        await prisma.notification.createMany({
          data: chairs.map((u) => ({
            userId: u.id,
            type: 'DOCUMENT_UPLOADED',
            title: `Restricted: ${doc.title}`,
            body,
            link,
          })),
        });
        recipientCount = chairs.length;
      }
    } else if (doc.accessLevel === 'OFFICER' || doc.accessLevel === 'EXECUTIVE') {
      recipientCount = await notifyAdmins({
        type: 'DOCUMENT_UPLOADED',
        title,
        body,
        link,
        excludeUserId: user.id,
      });
    } else {
      // PUBLIC or MEMBER — broadcast, skip the uploader
      recipientCount = await notifyAllMembers({
        type: 'DOCUMENT_UPLOADED',
        title,
        body,
        link,
        excludeUserId: user.id,
      });
    }
  } catch (err) {
    console.error('[notify] document-uploaded failed:', err);
  }

  return NextResponse.json({ success: true, doc, recipientCount });
}
