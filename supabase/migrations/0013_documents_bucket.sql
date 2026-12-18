-- =============================================================================
-- 0013 - Documents storage bucket
-- =============================================================================
-- Creates the private `documents` bucket that holds the by-laws, minutes, terms
-- and other documents listed on /documents.
--
--   public = false         Files are never served without a short-lived signed URL.
--   file_size_limit 10 MB  Matches MAX_FILE_BYTES in src/app/api/documents/route.ts.
--   allowed_mime_types     PDF, Word and images (the types the upload form names).
--
-- No storage.objects policies are added on purpose. The app uploads and signs
-- URLs through the server-only service-role client (src/lib/supabase/storage.ts)
-- after checking canManageDocuments / the document accessLevel. The service
-- role bypasses RLS. With zero policies, the anon key cannot read the bucket.
-- =============================================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'documents',
  'documents',
  false,
  10485760,
  array[
    'application/pdf',
    'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'image/png',
    'image/jpeg',
    'image/webp'
  ]
)
on conflict (id) do update
  set public = false,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- Verify after running (expected: public = false):
--   select id, name, public, file_size_limit, allowed_mime_types
--     from storage.buckets where id = 'documents';
