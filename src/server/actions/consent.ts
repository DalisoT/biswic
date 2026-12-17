'use server';

/**
 * Record a member's acceptance of the current Terms and Conditions.
 * Used by /accept-terms for a member who is signed in but has not accepted the
 * current version (a new version was published, or the member signed in before
 * the gate existed).
 */

import { redirect } from 'next/navigation';
import { headers } from 'next/headers';
import { revalidatePath } from 'next/cache';
import { createClient } from '@/lib/supabase/server';
import { logAudit } from '@/lib/audit';
import { TERMS_VERSION, TERMS_TITLE } from '@/lib/legal';
import { TERMS_ACTION } from '@/lib/consent';

export async function acceptTermsAction(): Promise<void> {
  const supabase = createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) redirect('/login');

  const hdrs = headers();
  const ipAddress = hdrs.get('x-forwarded-for') ?? 'unknown';
  const userAgent = hdrs.get('user-agent') ?? 'unknown';

  await logAudit({
    userId: user.id,
    action: TERMS_ACTION,
    entity: 'User',
    entityId: user.id,
    afterValue: { document: 'terms-and-conditions', version: TERMS_VERSION },
    ipAddress,
    userAgent,
    notes: 'Accepted ' + TERMS_TITLE + ' version ' + TERMS_VERSION,
  });

  revalidatePath('/dashboard');
  redirect('/dashboard');
}
