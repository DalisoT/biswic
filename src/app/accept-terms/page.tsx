import Link from 'next/link';
import { redirect } from 'next/navigation';
import { getUser } from '@/lib/auth/require-user';
import { acceptTermsAction } from '@/server/actions/consent';
import { TERMS_VERSION, TERMS_TITLE } from '@/lib/legal';
import { Button } from '@/components/ui/button';
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from '@/components/ui/card';

export const dynamic = 'force-dynamic';

export default async function AcceptTermsPage() {
  const user = await getUser();
  if (!user) redirect('/login');

  return (
    <div className="min-h-screen bg-gradient-to-br from-navy-700 via-navy-800 to-navy-900 flex items-center justify-center p-4">
      <div className="w-full max-w-lg">
        <Card>
          <CardHeader>
            <CardTitle>{TERMS_TITLE}</CardTitle>
            <CardDescription>
              Version {TERMS_VERSION} - {user.fullName}
            </CardDescription>
          </CardHeader>
          <CardContent className="space-y-4">
            <p className="text-sm text-muted-foreground">
              Before you can use the platform again, you must read and accept the{' '}
              <Link href="/terms" className="underline text-navy-700">
                {TERMS_TITLE}
              </Link>
              .
            </p>

            <ul className="list-disc space-y-1 pl-5 text-xs text-muted-foreground">
              <li>The Cooperative is not a bank. Contributions are not deposits and are not insured.</li>
              <li>No land plot, business return, soft loan or payout is guaranteed.</li>
              <li>You may withdraw your acceptance at any time by writing to the Secretary.</li>
            </ul>

            <form action={acceptTermsAction}>
              <Button type="submit" className="w-full">
                I accept
              </Button>
            </form>
          </CardContent>
        </Card>
      </div>
    </div>
  );
}
