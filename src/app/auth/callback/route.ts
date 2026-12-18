/**
 * Supabase auth link handler.
 * ----------------------------------------------------------------------------
 * Two kinds of links land here:
 *
 *   1. `?token_hash=...&type=recovery|signup|invite|magiclink|email_change|email`
 *      - the Supabase email templates point here (see
 *      supabase/email-templates/reset-password.html). We verify the token
 *      hash on the server with verifyOtp(), which writes the session cookies,
 *      so the link works in any browser or on any device.
 *
 *   2. `?code=...` - the PKCE authorization code exchange used by flows that
 *      call supabase.auth with the cookie-aware client.
 *
 * Both forms then redirect to `next` (default /dashboard). The redirect is
 * restricted to same-site paths.
 *
 * Failures redirect to /login?error=link_expired, where the login page
 * shows a friendly message.
 *
 * This route must be in the Supabase dashboard's Redirect URLs allowlist
 * (Authentication -> URL Configuration).
 */

import { NextRequest, NextResponse } from 'next/server';
import { createClient } from '@/lib/supabase/server';

const OTP_TYPES = ['signup', 'invite', 'magiclink', 'recovery', 'email_change', 'email'] as const;
type OtpType = (typeof OTP_TYPES)[number];

function isOtpType(value: string | null): value is OtpType {
  return value !== null && (OTP_TYPES as readonly string[]).includes(value);
}

/** Only allow same-site paths after sign-in (no //evil.example or /\evil.example). */
function safeNext(next: string | null): string {
  if (!next) return '/dashboard';
  if (!next.startsWith('/') || next.startsWith('//') || next.includes('\\')) {
    return '/dashboard';
  }
  return next;
}

function fail(origin: string) {
  return NextResponse.redirect(`${origin}/login?error=link_expired`);
}

export async function GET(request: NextRequest) {
  const { searchParams, origin } = new URL(request.url);
  const next = safeNext(searchParams.get('next'));
  const supabase = createClient();

  // 1. token_hash links (the reset-password and invite templates use this form)
  const tokenHash = searchParams.get('token_hash');
  const type = searchParams.get('type');
  if (tokenHash && isOtpType(type)) {
    const { error } = await supabase.auth.verifyOtp({ type, token_hash: tokenHash });
    if (!error) {
      return NextResponse.redirect(`${origin}${next}`);
    }
    console.error('verifyOtp failed:', error.message);
    return fail(origin);
  }

  // 2. PKCE code exchange
  const code = searchParams.get('code');
  if (code) {
    const { error } = await supabase.auth.exchangeCodeForSession(code);
    if (!error) {
      return NextResponse.redirect(`${origin}${next}`);
    }
    console.error('exchangeCodeForSession failed:', error.message);
    return fail(origin);
  }

  return fail(origin);
}
