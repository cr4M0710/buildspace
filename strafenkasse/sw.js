/* Service Worker – Strafenkasse HSG Wettenberg (alle Mannschaften)
   Strategie: network-first für gleiche Herkunft (immer aktuell online, offline aus Cache).
   Fremd-Herkunft (z. B. Supabase-API) wird nicht angefasst. */
const CACHE = 'strafenkasse-v17';

self.addEventListener('install', () => { self.skipWaiting(); });

self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter(k => k.startsWith('strafenkasse-v') && k !== CACHE).map(k => caches.delete(k)));
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', event => {
  const req = event.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.origin !== location.origin) return; // Supabase & Co. -> direkt ins Netz

  event.respondWith((async () => {
    try {
      // Seiten immer frisch vom Server holen (sonst liefert der Browser-Cache bis zu 10 Min. die alte Version)
      const net = await (req.mode === 'navigate' ? fetch(req.url, { cache: 'no-cache', credentials: 'same-origin' }) : fetch(req, { cache: 'no-cache' }));
      const cache = await caches.open(CACHE);
      cache.put(req, net.clone());
      return net;
    } catch (err) {
      const cached = await caches.match(req);
      if (cached) return cached;
      if (req.mode === 'navigate') {
        const seite = await caches.match('index.html') || await caches.match('strafenkasse.html') || await caches.match('./');
        if (seite) return seite;
      }
      throw err;
    }
  })());
});

// ---------- Push-Benachrichtigungen (Firebase Cloud Messaging, versendet von tools/push-senden.mjs) ----------
// Gleich in Kabine, Hallendienst und Strafenkasse: eingebettete Apps nutzen den Service Worker der äußeren App.
self.addEventListener('push', event => {
  let d = {};
  try { d = event.data ? event.data.json() : {}; } catch (e) { d = { data: { text: event.data ? event.data.text() : '' } }; }
  const daten = d.data || {}, n = d.notification || {};
  const titel = daten.titel || n.title || 'HSG Wettenberg';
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
    const c = fenster.find(f => f.url.startsWith(basis)) || fenster[0];
    if (c && 'focus' in c) { await c.focus(); if (!('navigate' in c)) return; try { await c.navigate(ziel); return; } catch (e) {} }
    await self.clients.openWindow(ziel);
  })());
});
