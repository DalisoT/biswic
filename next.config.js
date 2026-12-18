/** @type {import('next').NextConfig} */
const nextConfig = {
  reactStrictMode: true,
  poweredByHeader: false,
  experimental: {
    serverActions: {
      bodySizeLimit: '10mb',
    },
  },
  // The welfare claims feature was removed on 2026-11-02 (both funder
  // buckets were closed by the GM of 2026-10-12). Members who bookmarked
  // /claims or installed the old PWA shortcut land on their dashboard
  // instead of a 404.
  async redirects() {
    return [
      { source: '/claims/:path*', destination: '/dashboard', permanent: true },
    ];
  },
  async headers() {
    const headers = [
      { key: 'X-Frame-Options', value: 'DENY' },
      { key: 'X-Content-Type-Options', value: 'nosniff' },
      { key: 'Referrer-Policy', value: 'strict-origin-when-cross-origin' },
      { key: 'Permissions-Policy', value: 'camera=(self), microphone=(self), geolocation=(self)' },
      { key: 'X-DNS-Prefetch-Control', value: 'off' },
    ];

    if (process.env.NODE_ENV === 'production') {
      // CSP and HSTS only in production: the dev server relies on eval and
      // plain http://localhost, which these two headers would block or
      // upgrade out from under it.
      headers.push({
        key: 'Content-Security-Policy',
        value: [
          "default-src 'self'",
          "script-src 'self' 'unsafe-inline'",
          "style-src 'self' 'unsafe-inline'",
          "img-src 'self' data: blob:",
          "font-src 'self' data:",
          "connect-src 'self' https://*.supabase.co wss://*.supabase.co",
          "worker-src 'self'",
          "manifest-src 'self'",
          "frame-ancestors 'none'",
          "base-uri 'self'",
          "form-action 'self'",
          "object-src 'none'",
          "upgrade-insecure-requests",
        ].join('; '),
      });
      headers.push({
        key: 'Strict-Transport-Security',
        value: 'max-age=63072000; includeSubDomains; preload',
      });
    }

    return [{ source: '/(.*)', headers }];
  },
};

module.exports = nextConfig;
