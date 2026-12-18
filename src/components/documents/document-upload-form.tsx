'use client';

import { useState } from 'react';
import { useRouter } from 'next/navigation';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { FileUp, AlertCircle } from 'lucide-react';

const CATEGORIES = [
  { value: 'CONSTITUTION', label: 'Constitution / By-laws' },
  { value: 'MEETING_MINUTES', label: 'Meeting Minutes' },
  { value: 'AUDIT_REPORT', label: 'Audit Report' },
  { value: 'LAND_DEED', label: 'Land Deed' },
  { value: 'BUSINESS_CONTRACT', label: 'Business Contract' },
  { value: 'ANNUAL_REPORT', label: 'Annual Report' },
  { value: 'POLICY', label: 'Policy' },
  { value: 'OTHER', label: 'Other' },
];

const ACCESS = [
  { value: 'PUBLIC', label: 'Public - anyone with the link' },
  { value: 'MEMBER', label: 'Members only' },
  { value: 'OFFICER', label: 'Officers' },
  { value: 'EXECUTIVE', label: 'Executive' },
  { value: 'RESTRICTED', label: 'Restricted - Chair only' },
];

export function DocumentUploadForm() {
  const router = useRouter();
  const [title, setTitle] = useState('');
  const [description, setDescription] = useState('');
  const [category, setCategory] = useState('POLICY');
  const [accessLevel, setAccessLevel] = useState('MEMBER');
  const [file, setFile] = useState<File | null>(null);
  const [pending, setPending] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const onSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);

    if (!title.trim()) {
      setError('Give the document a title.');
      return;
    }
    if (!file) {
      setError('Choose a file to upload.');
      return;
    }

    setPending(true);

    const fd = new FormData();
    fd.set('title', title.trim());
    if (description.trim()) fd.set('description', description.trim());
    fd.set('category', category);
    fd.set('accessLevel', accessLevel);
    fd.set('file', file);

    try {
      const res = await fetch('/api/documents', { method: 'POST', body: fd });
      const data = await res.json().catch(() => ({}));

      if (!res.ok) {
        setError(typeof data.error === 'string' ? data.error : 'Upload failed.');
        setPending(false);
        return;
      }

      router.push('/documents');
      router.refresh();
    } catch {
      setError('Upload failed. Check your connection and try again.');
      setPending(false);
    }
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle>Upload a document</CardTitle>
        <CardDescription>PDF, Word or an image, up to 10 MB.</CardDescription>
      </CardHeader>
      <CardContent>
        <form onSubmit={onSubmit} className="space-y-4">
          <div className="space-y-2">
            <Label htmlFor="title">Title</Label>
            <Input
              id="title"
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              required
              disabled={pending}
            />
          </div>

          <div className="space-y-2">
            <Label htmlFor="description">Description (optional)</Label>
            <Input
              id="description"
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              disabled={pending}
            />
          </div>

          <div className="grid gap-4 sm:grid-cols-2">
            <div className="space-y-2">
              <Label htmlFor="category">Category</Label>
              <select
                id="category"
                value={category}
                onChange={(e) => setCategory(e.target.value)}
                disabled={pending}
                className="h-10 w-full rounded-md border border-input bg-background px-3 text-sm"
              >
                {CATEGORIES.map((c) => (
                  <option key={c.value} value={c.value}>
                    {c.label}
                  </option>
                ))}
              </select>
            </div>

            <div className="space-y-2">
              <Label htmlFor="accessLevel">Who can see it</Label>
              <select
                id="accessLevel"
                value={accessLevel}
                onChange={(e) => setAccessLevel(e.target.value)}
                disabled={pending}
                className="h-10 w-full rounded-md border border-input bg-background px-3 text-sm"
              >
                {ACCESS.map((a) => (
                  <option key={a.value} value={a.value}>
                    {a.label}
                  </option>
                ))}
              </select>
            </div>
          </div>

          <div className="space-y-2">
            <Label htmlFor="file">File</Label>
            <input
              id="file"
              type="file"
              onChange={(e) => setFile(e.target.files?.[0] ?? null)}
              disabled={pending}
              className="block w-full text-sm"
            />
            {file && (
              <p className="text-xs text-muted-foreground">
                {file.name} - {(file.size / 1024).toFixed(0)} KB
              </p>
            )}
          </div>

          {error && (
            <div className="flex items-start gap-2 rounded-md bg-destructive/10 p-3 text-sm text-destructive">
              <AlertCircle className="mt-0.5 h-4 w-4 shrink-0" />
              <span>{error}</span>
            </div>
          )}

          <div className="flex gap-2">
            <Button type="submit" disabled={pending}>
              <FileUp className="mr-2 h-4 w-4" />
              {pending ? 'Uploading' : 'Upload'}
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
      </CardContent>
    </Card>
  );
}
