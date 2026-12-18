import Link from 'next/link';
import { redirect, notFound } from 'next/navigation';
import { requireUser } from '@/lib/auth/require-user';
import { prisma } from '@/lib/db';
import { canManageDocuments, canActAs } from '@/lib/permissions';
import { DocumentEditForm } from '@/components/documents/document-edit-form';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { ArrowLeft } from 'lucide-react';

export const dynamic = 'force-dynamic';

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export default async function EditDocumentPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const user = await requireUser();

  if (!canActAs(user, canManageDocuments)) {
    redirect('/documents');
  }

  const { id } = await params;
  if (!UUID_RE.test(id)) notFound();

  const doc = await prisma.document.findUnique({
    where: { id },
    select: {
      id: true,
      title: true,
      description: true,
      category: true,
      accessLevel: true,
      fileSize: true,
    },
  });
  if (!doc) notFound();

  return (
    <div className="max-w-2xl mx-auto space-y-4">
      <Link
        href="/documents"
        className="inline-flex items-center gap-1 text-sm text-navy-700 hover:underline"
      >
        <ArrowLeft className="h-4 w-4" />
        Back to documents
      </Link>

      <div>
        <h1 className="text-2xl font-bold font-heading">Edit document</h1>
        <p className="text-sm text-muted-foreground mt-1">
          {doc.category} · {doc.accessLevel} · {(doc.fileSize / 1024).toFixed(0)} KB
        </p>
      </div>

      <Card>
        <CardHeader>
          <CardTitle className="text-base">Title and description</CardTitle>
          <CardDescription>
            The uploaded file is not changed. To replace the file, upload a new document.
          </CardDescription>
        </CardHeader>
        <CardContent>
          <DocumentEditForm
            document={{ id: doc.id, title: doc.title, description: doc.description }}
          />
        </CardContent>
      </Card>
    </div>
  );
}
