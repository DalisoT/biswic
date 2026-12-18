'use client';

import { useState, useTransition } from 'react';
import { useRouter } from 'next/navigation';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { AlertCircle, CheckCircle2, Save } from 'lucide-react';
import { updateDocumentAction } from '@/server/actions/documents';

interface Props {
  document: { id: string; title: string; description: string | null };
}

export function DocumentEditForm({ document }: Props) {
  const router = useRouter();
  const [title, setTitle] = useState(document.title);
  const [description, setDescription] = useState(document.description ?? '');
  const [pending, startTransition] = useTransition();
  const [msg, setMsg] = useState<{ ok: boolean; text: string } | null>(null);

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setMsg(null);

    const fd = new FormData();
    fd.set('documentId', document.id);
    fd.set('title', title);
    fd.set('description', description);

    startTransition(async () => {
      const res = await updateDocumentAction(fd);
      if (res?.error) {
        setMsg({ ok: false, text: res.error });
        return;
      }
      setMsg({ ok: true, text: 'Document updated.' });
      router.refresh();
    });
  };

  return (
    <form onSubmit={handleSubmit} className="space-y-4">
      <div className="space-y-2">
        <Label htmlFor="title">Title</Label>
        <Input
          id="title"
          value={title}
          onChange={(e) => setTitle(e.target.value)}
          required
          maxLength={200}
          disabled={pending}
        />
      </div>

      <div className="space-y-2">
        <Label htmlFor="description">Description (optional)</Label>
        <Textarea
          id="description"
          value={description}
          onChange={(e) => setDescription(e.target.value)}
          maxLength={2000}
          rows={4}
          disabled={pending}
        />
      </div>

      {msg && (
        <div
          className={
            msg.ok
              ? 'flex items-start gap-2 rounded-md bg-emerald-50 p-3 text-sm text-emerald-800'
              : 'flex items-start gap-2 rounded-md bg-destructive/10 p-3 text-sm text-destructive'
          }
        >
          {msg.ok ? (
            <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0" />
          ) : (
            <AlertCircle className="mt-0.5 h-4 w-4 shrink-0" />
          )}
          <span>{msg.text}</span>
        </div>
      )}

      <div className="flex gap-2">
        <Button type="submit" disabled={pending}>
          <Save className="mr-2 h-4 w-4" />
          {pending ? 'Saving' : 'Save changes'}
        </Button>
        <Button
          type="button"
          variant="outline"
          onClick={() => router.push('/documents')}
          disabled={pending}
        >
          Cancel
        </Button>
      </div>
    </form>
  );
}
