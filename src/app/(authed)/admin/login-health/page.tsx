import { redirect } from 'next/navigation';
import { requireUser } from '@/lib/auth/require-user';
import { prisma } from '@/lib/db';
import { createAdminClient } from '@/lib/supabase/admin';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { roleLabel } from '@/lib/permissions';
import { classifyAuthDrift, loginEmailFor } from '@/lib/auth/login-email';
import { SyncAuthEmailButton } from '@/components/admin/sync-auth-email-button';
import { ShieldCheck, AlertTriangle } from 'lucide-react';

export const dynamic = 'force-dynamic';

const OFFICER_ROLES = [
  'CHAIRPERSON',
  'VICE_CHAIRPERSON',
  'SECRETARY',
  'TREASURER',
  'DEPUTY_TREASURER',
  'CCD',
];

export default async function LoginHealthPage() {
  const user = await requireUser();
  if (!user.isAdmin && !OFFICER_ROLES.includes(user.role)) {
    redirect('/dashboard');
  }

  const members = await prisma.user.findMany({
    orderBy: [{ isActive: 'desc' }, { serviceNumber: 'asc' }],
    select: {
      id: true,
      serviceNumber: true,
      fullName: true,
      role: true,
      isActive: true,
      email: true,
      lockedUntil: true,
    },
  });

  // One paged sweep of the auth users instead of a lookup per member.
  const admin = createAdminClient();
  const authEmailById = new Map<string, string>();
  let listError: string | null = null;
  for (let page = 1; page <= 20; page++) {
    const { data, error } = await admin.auth.admin.listUsers({ page, perPage: 200 });
    if (error) {
      listError = error.message;
      break;
    }
    for (const authUser of data.users) {
      authEmailById.set(authUser.id, authUser.email ?? '');
    }
    if (data.users.length < 200) break;
  }

  const now = new Date();
  const rows = members.map((m) => {
    const authEmail = authEmailById.get(m.id) ?? null;
    return {
      ...m,
      authEmail,
      appSends: loginEmailFor(m.email, m.serviceNumber),
      state: listError
        ? 'unknown'
        : classifyAuthDrift({
            userEmail: m.email,
            authEmail,
            serviceNumber: m.serviceNumber,
          }),
      locked: m.lockedUntil !== null && m.lockedUntil > now,
    };
  });

  const problems = rows.filter((r) => r.state !== 'ok' || !r.isActive || r.locked);
  const inSync = rows.length - problems.length;

  return (
    <div className="space-y-6 max-w-4xl">
      <div>
        <h1 className="text-2xl font-bold font-heading">Login health</h1>
        <p className="text-sm text-muted-foreground mt-1">
          Members whose sign-in would fail for a reason other than a wrong password.
        </p>
      </div>

      {listError && (
        <div className="rounded-md border border-destructive/40 bg-destructive/10 p-3 text-sm text-destructive">
          Could not read the Supabase auth users: {listError}
        </div>
      )}

      <Card>
        <CardHeader>
          <CardTitle className="text-base flex items-center gap-2">
            <ShieldCheck className="h-4 w-4 text-emerald-600" />
            In sync ({inSync})
          </CardTitle>
          <CardDescription>
            The address the app signs in with is the address on the auth account for that member.
          </CardDescription>
        </CardHeader>
        <CardContent className="text-sm text-muted-foreground">
          {rows.length} member account{rows.length === 1 ? '' : 's'} checked.
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle className="text-base flex items-center gap-2">
            <AlertTriangle className="h-4 w-4 text-amber-600" />
            Needs attention ({problems.length})
          </CardTitle>
          <CardDescription>
            Sync the email where the two sides differ. A member with no auth account at all has to be
            created with scripts/repair-member-login.sql -- the app cannot create one safely.
          </CardDescription>
        </CardHeader>
        <CardContent>
          {problems.length === 0 ? (
            <p className="text-sm text-muted-foreground">Every member account is in sync.</p>
          ) : (
            <ul className="divide-y">
              {problems.map((r) => (
                <li key={r.id} className="py-3 flex flex-col sm:flex-row sm:items-center gap-3">
                  <div className="min-w-0 flex-1">
                    <div className="font-medium">
                      {r.fullName}
                      <span className="font-mono text-xs text-muted-foreground ml-2">{r.serviceNumber}</span>
                    </div>
                    <div className="text-xs text-muted-foreground mt-0.5 space-y-0.5">
                      <div>
                        App sends: <span className="font-mono break-all">{r.appSends}</span>
                      </div>
                      <div>
                        Auth account: <span className="font-mono break-all">{r.authEmail ?? 'none'}</span>
                      </div>
                    </div>
                    <div className="flex flex-wrap gap-1.5 mt-2">
                      <Badge variant="secondary">{roleLabel(r.role)}</Badge>
                      {r.state === 'missing' && <Badge variant="destructive">No auth account</Badge>}
                      {r.state === 'mismatch' && <Badge variant="destructive">Email mismatch</Badge>}
                      {r.state === 'unknown' && <Badge variant="secondary">Could not read</Badge>}
                      {!r.isActive && <Badge variant="destructive">Inactive</Badge>}
                      {r.locked && <Badge variant="destructive">Locked</Badge>}
                    </div>
                  </div>
                  {r.state === 'mismatch' && (
                    <SyncAuthEmailButton memberId={r.id} serviceNumber={r.serviceNumber} />
                  )}
                  {r.state === 'missing' && (
                    <span className="text-xs text-muted-foreground sm:text-right">Run the repair SQL</span>
                  )}
                </li>
              ))}
            </ul>
          )}
        </CardContent>
      </Card>
    </div>
  );
}
