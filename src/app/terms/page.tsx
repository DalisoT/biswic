import Link from 'next/link';
import { renderMarkdown } from '@/lib/utils-markdown';
import { TERMS_MARKDOWN, TERMS_VERSION, TERMS_EFFECTIVE_DATE } from '@/lib/legal';
import { config } from '@/lib/config';

export const metadata = {
  title: 'Terms and Conditions | ' + config.cooperativeShortName,
  description:
    'Terms and Conditions, Privacy Notice and Disclaimers for the BISWIC member platform.',
};

export default function TermsPage() {
  const html = renderMarkdown(TERMS_MARKDOWN);

  return (
    <div className="min-h-screen bg-background">
      <header className="border-b">
        <div className="mx-auto flex max-w-3xl items-center justify-between px-4 py-4">
          <Link href="/" className="text-sm font-semibold text-navy-700">
            {config.cooperativeShortName}
          </Link>
          <span className="text-xs text-muted-foreground">
            Version {TERMS_VERSION} - {TERMS_EFFECTIVE_DATE}
          </span>
        </div>
      </header>

      <main className="mx-auto max-w-3xl px-4 py-8">
        <article
          className="lesson-content"
          dangerouslySetInnerHTML={{ __html: html }}
        />
      </main>
    </div>
  );
}
