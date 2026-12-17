import { requireUser } from '@/lib/auth/require-user';
import { redirect } from 'next/navigation';
import { hasAcceptedCurrentTerms } from '@/lib/consent';
import { Sidebar } from '@/components/layout/sidebar';
import { MobileNav } from '@/components/layout/mobile-nav';
import { TopBar } from '@/components/layout/topbar';
import { MobileGestures } from '@/components/layout/mobile-gestures';
import { prisma } from '@/lib/db';

export default async function AuthedLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  const user = await requireUser();

  // Terms acceptance gate. A member who has not accepted the current version is
  // sent to /accept-terms before any page renders.
  if (!(await hasAcceptedCurrentTerms(user.id))) {
    redirect('/accept-terms');
  }

  const unreadCount = await prisma.notification.count({
    where: { userId: user.id, read: false },
  });

  return (
    <div className="min-h-screen bg-background">
      <Sidebar role={user.role} fullName={user.fullName} isAdmin={user.isAdmin} />
      <main className="md:pl-64 pb-20 md:pb-0">
        <TopBar
          userId={user.id}
          role={user.role}
          fullName={user.fullName}
          serviceNumber={user.serviceNumber}
          unreadCount={unreadCount}
          isAdmin={user.isAdmin}
        />
        <div className="px-4 md:px-8 py-4 md:py-6 max-w-7xl mx-auto">
          {children}
        </div>
      </main>
      <MobileNav role={user.role} unreadCount={unreadCount} isAdmin={user.isAdmin} />
      <MobileGestures />
    </div>
  );
}
