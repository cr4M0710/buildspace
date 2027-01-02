/* Service Worker – buildspace (Marc Stroh)
   Strategie: immer nachsehen, aber nur bei Änderungen laden. Zu jeder Datei
   im Cache fragt der Service Worker kurz beim Server nach (ETag). Ist sie
   unverändert, kommt sie sofort aus dem Cache statt noch einmal übers Netz.
   Antwortet der Server im schwachen Schul-WLAN nicht rasch, erscheint die
   gespeicherte Fassung und die neue wird im Hintergrund geholt. Bilder und
   Schriften kommen immer zuerst aus dem Cache. Offline läuft alles weiter.
   Die Tool-Seiten werden in Ruhe vorab geladen, wenn die Startseite fertig
   ist (Nachricht "vorladen" aus app.js), damit nichts beim Spielen bremst. */
const CACHE = 'buildspace-v66';
/* Bibliotheken von Fremd-Servern (three.js, PeerJS, QR, Schriften) landen in
   einem eigenen Cache, der Versions-Wechsel überlebt — sie sind fest
   versioniert und ändern sich nicht. */
const CDN_CACHE = 'buildspace-cdn-v1';
const CDN_HOSTS = ['cdnjs.cloudflare.com', 'cdn.jsdelivr.net', 'unpkg.com'];

/* Alle Tool-Seiten aus posts-data.js werden im Hintergrund mitgecacht — so sind auch neu eingestellte Tools ohne
   Internet nutzbar, ohne dass hier etwas von Hand ergänzt werden muss. */
try { importScripts('posts-data.js'); } catch (e) { /* ohne Liste nur Shell + Laufzeit-Cache */ }
function postFiles() {
  try {
    const seen = new Set();
    return posts
      .map((p) => String(p.url || '').split('?')[0])
      .filter((u) => u && !/^https?:/i.test(u) && !seen.has(u) && (seen.add(u), true));
  } catch (e) { return []; }
}
const SHELL = [
  './',
  'index.html',
  'style.css',
  'programme-daten.js',
  'app.js',
  'liquid-nav.js',
  'glas-linse.js',
  'posts-data.js',
  'protect.js',
  'cursor.js',
  'tour.js',
  'knopf.js',
  'lobby.js',
  'jolt-welt.js',
  'flott.js',
  'szene.js',
  'stil.js',
  'koerper.js',
  'verwandt.js',
  'hero-draw.js',
  'space.js',
  'stars.js',
  'micro.js',
  'orbi.js',
  'orbi-figur.js',
  '404.html',
  'impressum.html',
  'datenschutz.html',
  'qrcode-generator.js',
  'buildspace-v3.webmanifest',
  'assets/favicon.svg',
  'assets/icon-v3-180.png',
  'assets/icon-v3-192.png',
  'assets/icon-v3-512.png',
  'assets/bg-nacht.jpg',
  /* Die neun Vertretungsstunden-Werkzeuge (Tag "vertretung" in
     posts-data.js, siehe auch VERTRETUNG_FILES in protect.js) werden
     hier mit vorab gecacht, damit "kein Internet nötig" auch beim
     allerersten Öffnen stimmt — nicht erst, nachdem jedes Tool einmal
     online besucht wurde. */
  'minigolf-winkel.html',
  'zahlen-werkstatt.html',
  'bruch-quiz-fussball.html',
  'prozent-rennen.html',
  'gleichungs-duell.html',
  'flaechen-fuchs.html',
  'zahlen-detektiv.html',
  'kopfrechen-quiz.html',
  'mathe-fussball.html',
  'vertretung/index.html'
];

/* Seiten liegen ohne ?…-Zusatz im Cache (?embed=1, Freigaben …): Die Datei ist
   dieselbe, sie muss also nur einmal geladen werden. */
function schluessel(url) {
  const u = new URL(url, self.location.href);
  return u.origin + u.pathname;
}

/* Holt eine Datei vom Server; ist sie unverändert (304), wird die Fassung aus
   dem Cache weiterverwendet. */
const geprueft = new Map();   // Adresse → Zeitpunkt der letzten Prüfung
const laufend = new Map();    // gleichzeitige Anfragen auf dieselbe Datei teilen sich eine Übertragung
function holen(url, modus) {
  const key = schluessel(url);
  if (laufend.has(key)) return laufend.get(key).then((r) => r.clone());
  const p = (async () => {
    const cache = await caches.open(CACHE);
    const alt = await cache.match(key);
    const etag = alt && alt.headers.get('ETag');
    const net = await fetch(key, {
      cache: 'no-store',
      redirect: modus === 'navigate' ? 'manual' : 'follow',
      headers: etag ? { 'If-None-Match': etag } : {}
    });
    if (net.status === 304 && alt) { geprueft.set(key, Date.now()); return alt; }
    if (net.ok && net.status === 200 && !net.redirected) {
      await cache.put(key, net.clone());
      geprueft.set(key, Date.now());
    }
    return net;
  })();
  laufend.set(key, p);
  const fertig = () => laufend.delete(key);
  p.then(fertig, fertig);
  return p.then((r) => r.clone());
}

/* Fassung aus einem früheren Cache übernehmen: Nach einem Update muss so nicht
   die ganze Webseite neu geladen werden. */
async function uebernehmen() {
  const neu = await caches.open(CACHE);
  for (const name of await caches.keys()) {
    if (name === CACHE || !/^buildspace-v\d+$/.test(name)) continue;
    const alt = await caches.open(name);
    for (const req of await alt.keys()) {
      try {
        const u = new URL(req.url);
        if (u.origin !== self.location.origin) continue;
        const key = schluessel(req.url);
        if (await neu.match(key)) continue;
        const res = await alt.match(req);
        if (res && res.status === 200 && !res.redirected) await neu.put(key, res);
      } catch (err) { /* einzelne Datei überspringen */ }
    }
  }
}

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    await uebernehmen().catch(() => {});
    /* Jede Datei einzeln, nicht cache.addAll(): Schlägt bei schwachem WLAN eine
       fehl, bleiben alle anderen trotzdem gespeichert. Fehlendes holt der
       nächste Online-Besuch nach. */
    await Promise.allSettled(SHELL.map((path) => holen(path)));
    self.skipWaiting();
  })());
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    /* Nur eigene alte Fassungen löschen – die Caches der Handball-Apps gehören nicht hierher. */
    await Promise.all(keys.filter((k) => /^buildspace-v\d+$/.test(k) && k !== CACHE).map((k) => caches.delete(k)));
    await self.clients.claim();
  })());
});

/* Bibliothek vom CDN: möglichst mit CORS, dann ist die Antwort prüfbar und passt
   auch zu <script crossorigin>. */
async function holeBibliothek(url) {
  try {
    const r = await fetch(url, { mode: 'cors', credentials: 'omit' });
    if (r.ok) return r;
  } catch (e) { /* unten ohne CORS versuchen */ }
  return fetch(url, { mode: 'no-cors' });
}

/* Tool-Seiten und ihre CDN-Bibliotheken nacheinander vorab laden. Vorhandene
   Seiten werden höchstens einmal am Tag auf Änderungen geprüft. */
const MERKER = 'vorgeladen-am';
let laedtVor = null;
function vorladen() {
  if (!laedtVor) laedtVor = precachePosts().catch(() => {}).then(() => { laedtVor = null; });
  return laedtVor;
}
async function precachePosts() {
  const cache = await caches.open(CACHE);
  const cdn = await caches.open(CDN_CACHE);
  const m = await cache.match(MERKER);
  const pruefen = !m || Date.now() - Number(await m.text()) > 24 * 3600 * 1000;
  const libs = new Set();
  let fehler = 0;
  for (const f of postFiles().filter((x) => !SHELL.includes(x))) {
    try {
      let res = await cache.match(schluessel(f));
      const neu = !res;
      if (neu || pruefen) res = await holen(f);
      if ((neu || pruefen) && res && res.ok) {
        const html = await res.text();
        const re = /<(?:script|link)[^>]+(?:src|href)=["'](https:\/\/[^"']+)["']/gi;
        /* Bibliotheken aus assets/ (z. B. mathjs) gleich mitnehmen, damit das Tool offline rechnet */
        for (const l of html.matchAll(/<script[^>]+src=["'](assets\/[^"']+\.js)["']/gi)) if (!(await cache.match(schluessel(l[1])))) await holen(l[1]);
        let t;
        while ((t = re.exec(html))) {
          try { if (CDN_HOSTS.includes(new URL(t[1]).hostname)) libs.add(t[1]); } catch (e) {}
        }
      }
    } catch (err) { if (++fehler > 5) return; /* kein Netz: später weiter */ }
  }
  for (const url of libs) {
    try { if (!(await cdn.match(url))) await cdn.put(url, await holeBibliothek(url)); } catch (err) { /* ignorieren */ }
  }
  if (!fehler) await cache.put(MERKER, new Response(String(Date.now())));
}
self.addEventListener('message', (event) => {
  if (event.data === 'vorladen') event.waitUntil(vorladen());
});

const warte = (ms) => new Promise((r) => setTimeout(r, ms));
const FEST = /\.(?:png|jpe?g|webp|gif|svg|ico|woff2?|ttf|mp3|m4a|ogg|wav)$/i;

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.origin !== location.origin) {
    // Bibliotheken haben eine feste Version: einmal laden, dann immer aus dem Cache.
    if (CDN_HOSTS.includes(url.hostname)) {
      event.respondWith((async () => {
        const cache = await caches.open(CDN_CACHE);
        const hit = await cache.match(req.url);
        if (hit && hit.type !== 'opaque') return hit;
        const netz = holeBibliothek(req.url).then(async (res) => {
          if (res.ok || (res.type === 'opaque' && !hit)) await cache.put(req.url, res.clone());
          return res;
        });
        if (hit && req.mode === 'no-cors') { event.waitUntil(netz.catch(() => {})); return hit; }
        return netz;
      })());
    }
    return; // alles andere: direkt ins Netz
  }

  // Videos (z. B. Orbi) und Teilstücke (Range-Anfragen) laufen am Service Worker vorbei.
  if (/\.mp4$/i.test(url.pathname) || req.headers.has('range')) return;
  // Ausdrücklich frische Daten (z. B. Spielstände als JSON) nie aus dem Cache vorziehen.
  const live = /\.json$/i.test(url.pathname) || req.cache === 'no-store' || req.cache === 'reload';
  const key = schluessel(req.url);

  event.respondWith((async () => {
    const cache = await caches.open(CACHE);
    const da = await cache.match(key);
    if (da && !live && Date.now() - (geprueft.get(key) || 0) < 10000) return da;   // gerade erst geprüft (Vorausladen beim Antippen)
    const netz = holen(req.url, req.mode);
    if (da && !live) {
      event.waitUntil(netz.then(() => {}, () => {}));
      if (FEST.test(url.pathname)) return da;
      const erster = await Promise.race([netz.catch(() => da), warte(req.mode === 'navigate' ? 900 : 700).then(() => da)]);
      return erster.status >= 500 ? da : erster;
    }
    try {
      return await netz;
    } catch (err) {
      if (da) return da;
      if (req.mode === 'navigate') {
        const shell = (await cache.match(schluessel('index.html'))) || (await cache.match(schluessel('./')));
        if (shell) return shell;
      }
      throw err;
    }
  })());
});
