import { NextResponse } from 'next/server';
import { getUser } from '@/lib/auth/require-user';
import { prisma } from '@/lib/db';
import { canViewDocument, type DocumentAccessLevel } from '@/lib/permissions';
import { getSignedDocumentUrl } from '@/lib/supabase/storage';

export const dynamic = 'force-dynamic';

/**
 * Mint a short-lived signed URL for one document and redirect to it.
 *
 * The documents page used to embed an hour-long signed URL in its HTML, so
 * any copy of the page source kept working for an hour. The permission is
 * checked here, on the click, and the URL lives for a minute.
 */
export async function GET(
  _request: Request,
  { params }: { params: { id: string } },
) {
  const user = await getUser();
  if (!user) return NextResponse.json({ error: 'unauthorized' }, { status: 401 });

  const doc = await prisma.document.findUnique({
    where: { id: params.id },
    select: { id: true, fileUrl: true, accessLevel: true },
  });
  if (!doc) return NextResponse.json({ error: 'not found' }, { status: 404 });

  if (!canViewDocument(user.role, user.isAdmin, doc.accessLevel as DocumentAccessLevel)) {
    return NextResponse.json({ error: 'forbidden' }, { status: 403 });
  }

  try {
    const url = await getSignedDocumentUrl(doc.fileUrl, 60);
    return NextResponse.redirect(url, {
      status: 302,
      headers: { 'Cache-Control': 'no-store' },
    });
  } catch (err) {
    console.error('[documents] sign failed:', err);
    return NextResponse.json({ error: 'file unavailable' }, { status: 404 });
  }
}
