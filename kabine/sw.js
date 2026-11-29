/* Service Worker – Kabine HSG Wettenberg
   Strategie: network-first für gleiche Herkunft (immer aktuell online, offline aus Cache).
   Fremd-Herkunft (z. B. Firebase) wird nicht angefasst. */
const CACHE = 'kabine-v2';

self.addEventListener('install', () => { self.skipWaiting(); });

self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter(k => k !== CACHE).map(k => caches.delete(k)));
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', event => {
  const req = event.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.origin !== location.origin) return; // Firebase & Co. -> direkt ins Netz

  event.respondWith((async () => {
    try {
      const net = await fetch(req, req.mode === 'navigate' ? undefined : { cache: 'no-cache' });
      const cache = await caches.open(CACHE);
      cache.put(req, net.clone());
      return net;
    } catch (err) {
      const cached = await caches.match(req);
      if (cached) return cached;
      if (req.mode === 'navigate') {
        const seite = await caches.match('index.html') || await caches.match('./');
        if (seite) return seite;
      }
      throw err;
    }
  })());
});

// ---------- Push-Benachrichtigungen (Firebase Cloud Messaging, versendet von tools/kabine-push.mjs) ----------
self.addEventListener('push', event => {
  let d = {};
  try { d = event.data ? event.data.json() : {}; } catch (e) { d = { data: { text: event.data ? event.data.text() : '' } }; }
  const daten = d.data || {}, n = d.notification || {};
  const titel = daten.titel || n.title || 'Kabine';
  const opt = { body: daten.text || n.body || '', icon: 'icon-192.png', badge: 'icon-192.png', data: { url: daten.url || './' } };
  if (daten.tag) opt.tag = daten.tag;
  event.waitUntil(self.registration.showNotification(titel, opt));
});

self.addEventListener('notificationclick', event => {
  event.notification.close();
  const basis = new URL('./', self.location.href).href;
  const ziel = new URL((event.notification.data && event.notification.data.url) || './', self.location.href).href;
  event.waitUntil((async () => {
    const fenster = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
    for (const c of fenster) {
      if (c.url.startsWith(basis) && 'focus' in c) { await c.focus(); if ('navigate' in c) { try { await c.navigate(ziel); } catch (e) {} } return; }
    }
    await self.clients.openWindow(ziel);
  })());
});
