import Link from 'next/link';
import { redirect } from 'next/navigation';
import { requireUser } from '@/lib/auth/require-user';
import { canManageDocuments, canActAs } from '@/lib/permissions';
import { DocumentUploadForm } from '@/components/documents/document-upload-form';

export const dynamic = 'force-dynamic';

export default async function UploadDocumentPage() {
  const user = await requireUser();

  if (!canActAs(user, canManageDocuments)) {
    redirect('/documents');
  }

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold font-heading">Upload a document</h1>
        <p className="mt-1 text-sm text-muted-foreground">
          The file is stored privately and members open it through a short-lived link.
        </p>
      </div>

      <DocumentUploadForm />

      <Link href="/documents" className="text-sm text-navy-700 hover:underline">
        Back to documents
      </Link>
    </div>
  );
}
