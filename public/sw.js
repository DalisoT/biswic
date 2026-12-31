/* BISWIC Service Worker
 * ----------------------------------------------------------------------------
 * - Caches the app shell for offline launch
 * - Caches only build output and static files (hashed filenames = safe)
 * - Everything else, including HTML and client navigation, is network-only:
 *   those responses carry a signed-in member's data
 *
 * Bump CACHE_NAME on every deploy so old caches get invalidated on activate.
 */

const CACHE_NAME = 'biswic-v2';
const APP_SHELL = [
  '/manifest.json',
  '/icons/icon-192.png',
  '/icons/icon-512.png',
  '/favicon.ico',
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME).then((cache) => cache.addAll(APP_SHELL)).then(() => self.skipWaiting()),
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys().then((keys) =>
      Promise.all(keys.filter((k) => k !== CACHE_NAME).map((k) => caches.delete(k))),
    ).then(() => self.clients.claim()),
  );
});

const STATIC_EXTENSIONS = /\.(?:css|js|mjs|woff2?|png|svg|jpg|jpeg|gif|webp|ico|json|webmanifest)$/i;

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;

  const url = new URL(req.url);
  if (url.origin !== self.location.origin) return;

  // Only build output and static files are cached. HTML pages and Next.js
  // client-navigation (RSC) requests are never cached: they carry a signed-in
  // member's data, and the old catch-all branch stored them on the device,
  // where the next person to use the browser could be served them.
  const isBuildAsset = url.pathname.startsWith('/_next/static');
  const isStaticFile = STATIC_EXTENSIONS.test(url.pathname);
  if (!isBuildAsset && !isStaticFile) return;

  event.respondWith(
    caches.match(req).then((cached) => cached || fetch(req).then((res) => {
      if (!res.ok) return res;
      const copy = res.clone();
      caches.open(CACHE_NAME).then((c) => c.put(req, copy));
      return res;
    })),
  );
});

self.addEventListener('push', (event) => {
  if (!event.data) return;
  let payload;
  try {
    payload = event.data.json();
  } catch {
    payload = { title: 'BISWIC', body: event.data.text() };
  }
  event.waitUntil(
    self.registration.showNotification(payload.title || 'BISWIC', {
      body: payload.body,
      icon: '/icons/icon-192.png',
      badge: '/icons/favicon-32.png',
      data: { url: payload.url || '/dashboard' },
    }),
  );
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const url = event.notification.data?.url || '/dashboard';
  event.waitUntil(self.clients.openWindow(url));
});
