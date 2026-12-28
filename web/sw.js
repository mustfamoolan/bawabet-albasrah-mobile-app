// Bawabet Al-Basrah Mobile PWA — Versioned Cache-First Service Worker
// Provides 0ms local-storage startup for JS, CanvasKit WASM, fonts & assets,
// while guaranteeing instant cache eviction on every new server deployment.

const BUILD_ID = '__BAWABET_BUILD_ID__';
const CACHE_NAME = 'bawabet-mobile-' + BUILD_ID;

const PRECACHE_URLS = [
  './',
  'index.html',
  'pdf_viewer.html',
  'manifest.json',
  'favicon.png',
  'icons/splash-logo.svg',
  'icons/apple-touch-icon.png',
  'icons/Icon-192.png',
  'icons/Icon-512.png',
  'flutter_bootstrap.js?v=' + BUILD_ID,
  'main.dart.js?v=' + BUILD_ID,
];

self.addEventListener('install', (event) => {
  self.skipWaiting();
  event.waitUntil(
    caches.open(CACHE_NAME).then((cache) => {
      return Promise.all(
        PRECACHE_URLS.map((u) =>
          cache.add(new Request(u, { cache: 'reload' })).catch(() => {})
        )
      );
    })
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches
      .keys()
      .then((keys) =>
        Promise.all(
          keys
            .filter((k) => k !== CACHE_NAME)
            .map((k) => caches.delete(k))
        )
      )
      .then(() => self.clients.claim())
  );
});

self.addEventListener('message', (event) => {
  if (event.data === 'SKIP_WAITING') {
    self.skipWaiting();
  } else if (event.data === 'PURGE_ALL_CACHES') {
    event.waitUntil(
      caches.keys().then((keys) => Promise.all(keys.map((k) => caches.delete(k))))
    );
  }
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;

  const url = new URL(req.url);
  if (url.origin !== self.location.origin) return;

  // Never cache API calls, SSE stream, version probe, or the SW script itself
  if (
    url.pathname.startsWith('/api/') ||
    url.pathname.endsWith('/version.json') ||
    url.pathname.endsWith('/sw.js')
  ) {
    return;
  }

  // Only cache assets inside /m/ scope
  if (!url.pathname.startsWith('/m/')) return;

  // Cache-First for instant 0ms startup on mobile PWA
  event.respondWith(
    caches.open(CACHE_NAME).then((cache) =>
      cache.match(req).then((cached) => {
        if (cached) return cached;
        return fetch(req).then((networkRes) => {
          if (networkRes && networkRes.ok && networkRes.status === 200) {
            cache.put(req, networkRes.clone()).catch(() => {});
          }
          return networkRes;
        });
      })
    )
  );
});
