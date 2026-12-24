/* lobby.js – gemeinsame Lobby für Spiele, bei denen jeder am eigenen Gerät mitspielt
   ------------------------------------------------------------------------------
   Einbinden (nicht defer, vor dem Spielskript):  <script src="lobby.js"></script>
   Seite zusätzlich in MULTIPLAYER_FILES (protect.js) eintragen, damit Eingeladene ohne Login mitspielen.

   const lobby = window.BuildspaceLobby && BuildspaceLobby.neu({
     id: 'minispiele',            // Kennung des Spiels (Teil der Raum-Adresse)
     titel: 'Minispiele',
     max: 8,                      // höchstens so viele Geräte
     stil: { grund, karte, text, leise, akzent, aufAkzent, linie, schrift, titelschrift, rand },
     teams: [{ name, farbe, text }, …],         // optional: Mitspielende wählen ein Team
     einstellungen(box, neu) {},  // nur Host: Auswahl in die Lobby bauen, nach Änderungen neu() rufen
     info() { return 'Text' },    // Kurzfassung der Auswahl für alle Mitspielenden
     start() { return {…} },      // nur Host: Startdaten (JSON, unter 16 KB)
     beginnt(daten, nachzuegler) {}, // alle Geräte: Spiel startet
     stand(id) { return {…} },    // nur Host: Startdaten für jemanden, der ins laufende Spiel kommt
     nachricht(m, von) {},        // Spielnachricht; beim Host mit Absender-ID, sonst 'host'
     spieler() {},                // Liste hat sich geändert
     weg(id) {},                  // nur Host: Mitspieler endgültig weg
     zurueck() {},                // alle: Runde vorbei, zurück in die Lobby
     ende() {}                    // Raum verlassen oder geschlossen
   });

   lobby.oeffnen()            Fenster zeigen (im laufenden Spiel: Raum-Menü)
   lobby.senden(m, an, opt)   Host: an alle bzw. an eine ID; Mitspielende: an den Host. opt.fluechtig = darf bei Stau entfallen
   lobby.weiter(m, von)       Host: Nachricht an alle außer dem Absender weiterreichen
   lobby.ich / .host / .aktiv / .laeuft / .spieler [{id, name, farbe, team, da, host}] / .name(id) / .farbe(id)
   lobby.zurLobby()           Host: alle zurück in die Lobby
   Der Host ist die Zentrale (Stern). Namen immer mit textContent/esc ausgeben. */
(function () {
  'use strict';
  var PEER_SRC = 'https://cdn.jsdelivr.net/npm/peerjs@1.5.4/dist/peerjs.min.js';
  var QR_SRC = 'qrcode-generator.js';
  var ZEICHEN = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  var FARBEN = ['#ffd166', '#4cc9f0', '#ff7a7a', '#7be495', '#c79bff', '#ffa94d', '#ff8fd0', '#9fb4ff', '#d6e35b', '#5fe0c8', '#e0b08a', '#cfd6e6'];
  var HALTEN = 45000, HALTEN_LOBBY = 12000, STILL = 14000, PULS = 4000;

  function laden(src) {
    return new Promise(function (ok, no) {
      var s = document.createElement('script');
      s.src = src; s.onload = ok; s.onerror = function () { s.remove(); no(new Error(src)); };
      document.head.appendChild(s);
    });
  }
  var peerLaden = null;
  function holePeer() {
    if (window.Peer) return Promise.resolve();
    return peerLaden || (peerLaden = laden(PEER_SRC).catch(function (e) { peerLaden = null; throw e; }));
  }
  function zufall(n) {
    var a = new Uint32Array(n), t = '';
    crypto.getRandomValues(a);
    for (var i = 0; i < n; i++) t += ZEICHEN[a[i] % ZEICHEN.length];
    return t;
  }
  function sauber(t, n) { return String(t == null ? '' : t).replace(/[\u0000-\u001f<>]/g, '').replace(/\s+/g, ' ').trim().slice(0, n || 14); }
  function codeSauber(t) { return String(t || '').toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 5); }
  function merke(k, v) { try { if (v === undefined) return localStorage.getItem(k) || ''; localStorage.setItem(k, v); } catch (e) { return ''; } }

  var CSS = '' +
    ':host{all:initial;visibility:inherit}*{box-sizing:border-box;margin:0;-webkit-tap-highlight-color:transparent}' +
    '[hidden]{display:none!important}' +
    '.w{position:fixed;inset:0;z-index:9999;overflow-y:auto;-webkit-overflow-scrolling:touch;overscroll-behavior:contain;background:var(--grund);color:var(--text);font:500 16px/1.45 var(--schrift);' +
      'padding:calc(16px + env(safe-area-inset-top,0px)) calc(16px + env(safe-area-inset-right,0px)) calc(20px + env(safe-area-inset-bottom,0px)) calc(16px + env(safe-area-inset-left,0px));-webkit-user-select:none;user-select:none}' +
    '.i{max-width:860px;min-height:100%;margin:0 auto;display:flex;flex-direction:column;gap:14px}' +
    '.kopf{display:flex;align-items:center;gap:12px}h2{font:700 clamp(24px,6vw,34px)/1.1 var(--titelschrift);flex:1;min-width:0}' +
    'h3{font:700 18px/1.2 var(--titelschrift)}' +
    'button{font:inherit;color:inherit;background:none;border:0;cursor:pointer;touch-action:manipulation}' +
    'button:focus-visible,input:focus-visible,select:focus-visible{outline:3px solid var(--akzent);outline-offset:2px}' +
    '.b{min-height:48px;padding:10px 18px;border-radius:var(--rund);border:var(--rand);background:var(--karte);font-weight:700;transition:transform .15s cubic-bezier(.3,1.7,.5,1)}' +
    '.b:active{transform:scale(.97)}.b.g{background:var(--akzent);color:var(--aufAkzent);font-size:19px;min-height:56px;width:100%}' +
    '.b[aria-disabled=true]{opacity:.55}.b.klein{min-height:44px;padding:8px 14px;font-size:15px}' +
    '.k{background:var(--karte);border:var(--rand);border-radius:calc(var(--rund) + 4px);padding:16px;display:grid;gap:12px;align-content:start;min-width:0}' +
    '.zwei{display:grid;gap:14px;grid-template-columns:repeat(auto-fit,minmax(min(290px,100%),1fr))}' +
    '.leise{color:var(--leise);font-size:15px}' +
    'label.f{display:grid;gap:6px;font-weight:700;font-size:15px}' +
    'input,select{font:700 17px/1.2 var(--schrift);color:var(--text);background:var(--grund);border:2px solid var(--linie);border-radius:12px;min-height:48px;padding:8px 12px;width:100%;min-width:0;-webkit-user-select:text;user-select:text}' +
    'select option{color:#111;background:#fff}' +
    '.code{text-transform:uppercase;letter-spacing:.28em;text-align:center;font-size:24px}' +
    '.fehler{color:var(--fehler);font-weight:700;min-height:1.45em;font-size:15px}' +
    '.raum{display:flex;gap:14px;align-items:center}.qr{width:min(150px,36vw);aspect-ratio:1;background:#fff;border-radius:12px;padding:8px;flex:none}.qr svg{display:block;width:100%;height:100%}' +
    '.gross{font:800 clamp(30px,9vw,46px)/1 var(--titelschrift);letter-spacing:.08em;-webkit-user-select:text;user-select:text}' +
    'ul{list-style:none;padding:0;display:grid;gap:8px}li{display:flex;align-items:center;gap:10px;min-height:44px;padding:6px 10px;border-radius:12px;background:var(--grund)}' +
    'li i{width:16px;height:16px;border-radius:50%;flex:none}li span{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;font-weight:700}li small{color:var(--leise);font-size:14px;flex:none}li.fort{opacity:.5}' +
    'li button{min-width:44px;min-height:44px;margin:-4px -8px -4px 0;font-size:18px;color:var(--leise)}' +
    '.wahl{display:grid;grid-template-columns:repeat(auto-fit,minmax(104px,1fr));gap:8px}.wahl button{min-height:48px;padding:8px;border-radius:12px;border:2px solid var(--linie);background:var(--grund);font-weight:700;font-size:15px}' +
    '.wahl button[aria-pressed=true]{background:var(--akzent);color:var(--aufAkzent);border-color:var(--akzent)}' +
    '.fuss{margin-top:auto;display:grid;gap:8px;position:sticky;bottom:calc(-20px - env(safe-area-inset-bottom,0px));padding:10px 0 calc(20px + env(safe-area-inset-bottom,0px));background:var(--grund)}' +
    '.wackel{animation:wa .4s}@keyframes wa{20%{transform:translateX(-7px)}40%{transform:translateX(6px)}60%{transform:translateX(-4px)}80%{transform:translateX(3px)}}' +
    '.band{position:fixed;left:50%;top:calc(10px + env(safe-area-inset-top,0px));transform:translateX(-50%);z-index:10000;max-width:calc(100vw - 24px);background:var(--akzent);color:var(--aufAkzent);font:700 15px/1.3 var(--schrift);padding:10px 16px;border-radius:99px;box-shadow:0 6px 20px rgba(0,0,0,.35);text-align:center;pointer-events:none}' +
    '.dreh{display:inline-block;width:18px;height:18px;border-radius:50%;border:3px solid currentColor;border-right-color:transparent;vertical-align:-3px;margin-right:8px;animation:dr .8s linear infinite}@keyframes dr{to{transform:rotate(1turn)}}' +
    '@media (prefers-reduced-motion:reduce){.wackel{animation:none}.dreh{animation-duration:2.4s}.b{transition:none}}';

  function neu(opt) {
    var L = { ich: null, host: false, aktiv: false, laeuft: false, code: '', spieler: [] };
    var peer = null, zumHost = null, verb = {}, geheim = {}, zaehler = 0, puls = 0, abgang = false, info = '', generation = 0;
    var letzte = 0, wiederSeit = 0, wiederTimer = 0, sperre = null, wirt = null, W, wurzel, band, bandTimer = 0, offen = false;

    /* ---------- Aufbau ---------- */
    var st = opt.stil || {};
    function el(tag, cls, text) { var e = document.createElement(tag); if (cls) e.className = cls; if (text != null) e.textContent = text; return e; }
    function knopf(text, cls, f) { var b = el('button', 'b ' + (cls || ''), text); b.type = 'button'; b.addEventListener('click', function () { f(b); }); return b; }
    function bauen() {
      if (wurzel) return;
      wirt = el('div'); wirt.id = 'buildspace-lobby'; wirt.setAttribute('data-knopf', 'kein');
      wurzel = wirt.attachShadow({ mode: 'open' });
      var s = el('style'); s.textContent = CSS; wurzel.appendChild(s);
      W = el('div', 'w'); W.hidden = true; W.setAttribute('role', 'dialog'); W.setAttribute('aria-modal', 'true'); W.setAttribute('aria-label', opt.titel + ': gemeinsam spielen');
      band = el('div', 'band'); band.hidden = true; band.setAttribute('role', 'status');
      wurzel.appendChild(W); wurzel.appendChild(band);
      var v = { grund: '#11141b', karte: '#1c212c', text: '#f1f3f8', leise: '#a5adbd', akzent: '#ffd166', aufAkzent: '#191307', linie: '#3a4252', fehler: '#ff8a8a', schrift: 'system-ui,sans-serif', titelschrift: 'inherit', rand: '1px solid rgba(255,255,255,.1)', rund: '14px' };
      Object.keys(st).forEach(function (k) { v[k] = st[k]; });
      [W, band].forEach(function (e) { Object.keys(v).forEach(function (k) { e.style.setProperty('--' + k, v[k]); }); });
      if (v.titelschrift === 'inherit') [W, band].forEach(function (e) { e.style.setProperty('--titelschrift', v.schrift); });
      /* Tasten in der Lobby sollen nicht im Spiel ankommen */
      ['keydown', 'keyup', 'keypress'].forEach(function (t) { wirt.addEventListener(t, function (e) { e.stopPropagation(); }); });
      ['touchmove', 'gesturestart', 'contextmenu'].forEach(function (t) { wirt.addEventListener(t, function (e) { e.stopPropagation(); }, { passive: true }); });
      document.body.appendChild(wirt);
    }
    function zeigen(v) { bauen(); offen = v; W.hidden = !v; if (v) W.scrollTop = 0; if (opt.fenster) opt.fenster(v); }
    function meldung(t, ms) {
      bauen(); clearTimeout(bandTimer); band.hidden = !t; band.textContent = t || '';
      if (t && ms !== 0) bandTimer = setTimeout(function () { band.hidden = true; }, ms || 2600);
    }
    function wackeln(e) { e.classList.remove('wackel'); void e.offsetWidth; e.classList.add('wackel'); }

    /* ---------- Bild 1: Raum öffnen oder beitreten ---------- */
    function bildStart(code, fehler) {
      bauen(); W.textContent = '';
      var i = el('div', 'i'), k = el('div', 'kopf');
      k.appendChild(el('h2', '', 'Gemeinsam spielen'));
      k.appendChild(knopf('Schließen', 'klein', function () { adresse(''); zeigen(false); }));
      i.appendChild(k);
      i.appendChild(el('p', 'leise', 'Alle spielen am eigenen Gerät, im selben Raum. Bis zu ' + opt.max + ' Geräte.'));
      var kn = el('div', 'k'), ln = el('label', 'f', 'Dein Spitzname'), n = el('input');
      n.maxLength = 14; n.autocomplete = 'off'; n.placeholder = 'z. B. Blitz'; n.value = sauber(merke('bs_lobby_name') || (opt.name && opt.name()) || ''); n.id = 'name';
      ln.appendChild(n); kn.appendChild(ln);
      var err = el('div', 'fehler', fehler || ''); err.setAttribute('role', 'alert');
      function name() {
        var t = sauber(n.value);
        if (!t) { err.textContent = 'Gib zuerst einen Spitznamen ein.'; wackeln(n); n.focus(); return ''; }
        merke('bs_lobby_name', t); return t;
      }
      var z = el('div', 'zwei'), kb = el('div', 'k'), ko = el('div', 'k');
      kb.appendChild(el('h3', '', 'Beitreten'));
      var lc = el('label', 'f', 'Raumcode'), c = el('input', 'code');
      c.maxLength = 5; c.autocomplete = 'off'; c.autocapitalize = 'characters'; c.spellcheck = false; c.placeholder = 'ABC23'; c.value = codeSauber(code); c.id = 'code';
      c.addEventListener('input', function () { var v = codeSauber(c.value); if (v !== c.value) c.value = v; });
      lc.appendChild(c); kb.appendChild(lc);
      function beitreten() {
        var t = name(); if (!t) return;
        var v = codeSauber(c.value);
        if (v.length < 5) { err.textContent = 'Der Raumcode hat fünf Zeichen.'; wackeln(c); c.focus(); return; }
        betreten(v, t);
      }
      var bb = knopf('Beitreten', code ? 'g' : '', beitreten); bb.id = 'beitreten'; kb.appendChild(bb);
      [n, c].forEach(function (e) { e.addEventListener('keydown', function (ev) { if (ev.key === 'Enter' && (c.value || e === c)) beitreten(); }); });
      ko.appendChild(el('h3', '', 'Neuen Raum öffnen'));
      ko.appendChild(el('p', 'leise', 'Du bekommst einen Code und einen QR-Code für die anderen und startest das Spiel.'));
      var bo = knopf('Raum öffnen', code ? '' : 'g', function () { var t = name(); if (t) eroeffnen(t); }); bo.id = 'oeffnen'; ko.appendChild(bo);
      if (code) { z.appendChild(kb); z.appendChild(ko); } else { z.appendChild(ko); z.appendChild(kb); }
      i.appendChild(kn); i.appendChild(err); i.appendChild(z);
      i.appendChild(el('p', 'leise', 'Die Geräte verbinden sich direkt miteinander. Nimm bitte einen Spitznamen, nicht deinen echten Namen.'));
      W.appendChild(i); zeigen(true);
    }
    function bildWarten(text) {
      bauen(); W.textContent = '';
      var i = el('div', 'i'), k = el('div', 'k'), p = el('p'); p.setAttribute('role', 'status');
      p.appendChild(el('span', 'dreh')); p.appendChild(document.createTextNode(text)); k.appendChild(p);
      k.appendChild(knopf('Abbrechen', '', function () { raus(); bildStart(L.code); }));
      i.appendChild(k); W.appendChild(i); zeigen(true);
    }

    /* ---------- Bild 2: Lobby ---------- */
    var listeEl = null, startEl = null, infoEl = null, zahlEl = null, teamEl = null, startGrund = null;
    function link() { return location.origin + location.pathname + '?raum=' + L.code; }
    function qr(box) {
      function malen() {
        try {
          var q = window.qrcode(0, 'M'); q.addData(link()); q.make();
          var n = q.getModuleCount(), d = '';
          for (var r = 0; r < n; r++) for (var c = 0; c < n; c++) if (q.isDark(r, c)) d += 'M' + c + ' ' + r + 'h1v1h-1z';
          var ns = 'http://www.w3.org/2000/svg', s = document.createElementNS(ns, 'svg'), p = document.createElementNS(ns, 'path');
          s.setAttribute('viewBox', '0 0 ' + n + ' ' + n); s.setAttribute('shape-rendering', 'crispEdges'); s.setAttribute('role', 'img'); s.setAttribute('aria-label', 'QR-Code zum Beitreten');
          p.setAttribute('d', d); p.setAttribute('fill', '#111'); s.appendChild(p); box.appendChild(s);
        } catch (e) { box.hidden = true; }
      }
      if (window.qrcode) malen(); else laden(QR_SRC).then(malen, function () { box.hidden = true; });
    }
    function bildLobby() {
      bauen(); W.textContent = '';
      var i = el('div', 'i'), k = el('div', 'kopf');
      k.appendChild(el('h2', '', opt.titel)); k.appendChild(knopf('Verlassen', 'klein', verlassen)); i.appendChild(k);
      var z = el('div', 'zwei'), a = el('div', 'k'), r = el('div', 'raum'), q = el('div', 'qr'), t = el('div');
      t.style.minWidth = '0'; t.appendChild(el('div', 'leise', 'Raumcode')); var g = el('div', 'gross', L.code); g.id = 'raumcode'; t.appendChild(g);
      r.appendChild(q); r.appendChild(t); a.appendChild(r); qr(q);
      a.appendChild(el('p', 'leise', 'QR-Code scannen oder auf buildspaceos.de das Spiel öffnen und den Code eingeben.'));
      a.appendChild(knopf('Link teilen', 'klein', function (b) {
        if (navigator.share) { navigator.share({ title: opt.titel, text: 'Spiel mit! Raumcode ' + L.code, url: link() }).catch(function () { }); return; }
        function ok() { b.textContent = '✓ Kopiert'; setTimeout(function () { b.textContent = 'Link teilen'; }, 1600); }
        if (navigator.clipboard) navigator.clipboard.writeText(link()).then(ok, function () { meldung(link(), 6000); }); else meldung(link(), 6000);
      }));
      z.appendChild(a);
      var p = el('div', 'k'); zahlEl = el('h3'); p.appendChild(zahlEl); listeEl = el('ul'); p.appendChild(listeEl);
      teamEl = null;
      if (opt.teams) {
        teamEl = el('div', 'wahl');
        opt.teams.forEach(function (tm, ti) {
          var b = el('button', '', tm.name); b.type = 'button'; b.addEventListener('click', function () {
            if (L.host) { selbst().team = ti; verteilen(); } else roh(zumHost, { _: 'team', t: ti });
          }); teamEl.appendChild(b);
        });
        p.appendChild(el('div', 'leise', 'Dein Team')); p.appendChild(teamEl);
      }
      z.appendChild(p); i.appendChild(z);
      var e = el('div', 'k'); infoEl = el('p', 'leise');
      if (L.host && opt.einstellungen) { var box = el('div'); box.style.cssText = 'display:grid;gap:12px'; opt.einstellungen(box, function () { info = opt.info ? opt.info() : ''; verteilen(); }, { el: el }); e.appendChild(box); infoEl.hidden = true; }
      e.appendChild(infoEl); i.appendChild(e);
      var f = el('div', 'fuss');
      if (L.host) {
        startEl = knopf('Spiel starten', 'g', function () {
          if (startGrund) { meldung(startGrund); wackeln(startEl); return; }
          spielStarten();
        }); startEl.id = 'start'; f.appendChild(startEl);
      } else { startEl = null; var w = el('p', 'leise'); w.id = 'warten'; w.style.textAlign = 'center'; w.appendChild(el('span', 'dreh')); w.appendChild(document.createTextNode(L.name('host') + ' startet das Spiel gleich.')); f.appendChild(w); }
      i.appendChild(f); W.appendChild(i); liste(); zeigen(true);
    }
    function liste() {
      if (!listeEl || !listeEl.isConnected) return;
      listeEl.textContent = ''; zahlEl.textContent = 'Dabei: ' + L.spieler.length + ' von ' + opt.max;
      L.spieler.forEach(function (s) {
        var li = el('li', s.da ? '' : 'fort'), i = el('i'); i.style.background = opt.teams && opt.teams[s.team] ? opt.teams[s.team].farbe : s.farbe; li.appendChild(i);
        li.appendChild(el('span', '', s.name + (s.id === L.ich ? ' (du)' : '')));
        li.appendChild(el('small', '', !s.da ? 'verbindet neu …' : s.host ? 'Host' : ''));
        if (L.host && !s.host) { var x = el('button', '', '✕'); x.type = 'button'; x.setAttribute('aria-label', s.name + ' entfernen'); x.addEventListener('click', function () { entfernen(s.id, 'Der Host hat dich aus dem Raum genommen.'); }); li.appendChild(x); }
        listeEl.appendChild(li);
      });
      if (teamEl) { var me = selbst(); [].forEach.call(teamEl.children, function (b, i) { b.setAttribute('aria-pressed', !!me && me.team === i); }); }
      if (infoEl) infoEl.textContent = info;
      if (startEl) {
        var da = L.spieler.filter(function (s) { return s.da; }).length;
        startGrund = da < (opt.min || 2) ? 'Es fehlt noch jemand: Lass die anderen den QR-Code scannen.' : opt.sperre ? opt.sperre() : null;
        startEl.setAttribute('aria-disabled', !!startGrund); startEl.textContent = startGrund && da < (opt.min || 2) ? 'Warte auf Mitspielende …' : 'Spiel starten';
      }
    }
    /* ---------- Raum-Menü im laufenden Spiel ---------- */
    function bildMenue() {
      bauen(); W.textContent = '';
      var i = el('div', 'i'), k = el('div', 'kopf'); i.style.maxWidth = '460px'; i.style.justifyContent = 'center';
      k.appendChild(el('h2', '', 'Raum ' + L.code)); i.appendChild(k);
      var p = el('div', 'k'); zahlEl = el('h3'); listeEl = el('ul'); p.appendChild(zahlEl); p.appendChild(listeEl); i.appendChild(p); startEl = infoEl = teamEl = null;
      var w = knopf('Weiterspielen', 'g', function () { zeigen(false); }); w.id = 'weiter'; i.appendChild(w);
      (opt.menue ? opt.menue() : []).forEach(function (m) { i.appendChild(knopf(m.text, '', function () { zeigen(false); m.tun(); })); });
      if (L.host) i.appendChild(knopf('Alle zurück in die Lobby', '', function () { L.zurLobby(); }));
      i.appendChild(knopf(L.host ? 'Raum für alle schließen' : 'Raum verlassen', '', verlassen));
      W.appendChild(i); liste(); zeigen(true);
    }

    /* ---------- Verbindung ---------- */
    function roh(c, m, fluechtig) {
      if (!c || !c.open) return false;
      try {
        if (fluechtig && c.dataChannel && c.dataChannel.bufferedAmount > 48000) return false;
        c.send(m); return true;
      } catch (e) { return false; }
    }
    function selbst() { return finde(L.ich); }
    function finde(id) { for (var i = 0; i < L.spieler.length; i++) if (L.spieler[i].id === id) return L.spieler[i]; return null; }
    function verteilen() {
      var m = { _: 'liste', s: L.spieler, info: info, lauf: L.laeuft };
      Object.keys(verb).forEach(function (id) { roh(verb[id], m); });
      liste(); if (opt.spieler) opt.spieler();
    }
    function adresse(code) {
      try {
        var u = new URL(location.href); if (code) u.searchParams.set('raum', code); else u.searchParams.delete('raum');
        history.replaceState(history.state, '', u);
      } catch (e) { }
    }
    function wach(an) {
      try {
        if (!an) { if (sperre) sperre.release(); sperre = null; return; }
        if (navigator.wakeLock && document.visibilityState === 'visible') navigator.wakeLock.request('screen').then(function (s) { sperre = s; }, function () { });
      } catch (e) { }
    }
    function raus() {
      generation++; abgang = true; clearInterval(puls); clearTimeout(wiederTimer);
      var p = peer, vv = verb; peer = null; zumHost = null; verb = {}; geheim = {};
      L.aktiv = L.laeuft = L.host = false; L.spieler = []; L.ich = null; info = ''; wiederSeit = 0; wach(false);
      setTimeout(function () { try { Object.keys(vv).forEach(function (k) { vv[k].close(); }); if (p) p.destroy(); } catch (e) { } }, 150);
    }
    function verlassen() {
      if (L.host) Object.keys(verb).forEach(function (id) { roh(verb[id], { _: 'zu' }); }); else roh(zumHost, { _: 'tschuess' });
      raus(); meldung(''); adresse(''); zeigen(false); if (opt.ende) opt.ende();
    }
    function geschlossen(text) { raus(); meldung(''); adresse(''); if (opt.ende) opt.ende(); bildStart('', text); }
    function fehlertext(e) {
      var t = e && e.type;
      if (t === 'peer-unavailable') return 'Diesen Raum gibt es nicht (mehr). Prüfe den Code.';
      if (t === 'browser-incompatible') return 'Dieser Browser kann sich nicht mit anderen Geräten verbinden.';
      return 'Keine Verbindung. Prüfe das Internet und versuch es noch einmal.';
    }

    /* ---------- Host ---------- */
    function eroeffnen(name, versuch) {
      raus(); abgang = false; var g = generation; bildWarten('Raum wird geöffnet …');
      holePeer().then(function () {
        if (g !== generation) return;
        var code = zufall(5), auf = false, p = peer = new window.Peer('buildspace-' + opt.id + '-' + code.toLowerCase(), { debug: 0 });
        var zeit = setTimeout(function () { if (!auf && g === generation) { raus(); bildStart('', fehlertext()); } }, 15000);
        p.on('open', function () {
          if (g !== generation || auf) return; auf = true; clearTimeout(zeit);
          L.host = L.aktiv = true; L.ich = 'host'; L.code = code; zaehler = 0;
          L.spieler = [{ id: 'host', name: name, farbe: FARBEN[0], team: 0, da: true, host: true }]; info = opt.info ? opt.info() : '';
          adresse(code); wach(true); puls = setInterval(hostPuls, PULS); bildLobby();
        });
        p.on('connection', function (c) { if (g === generation) annehmen(c, g); });
        p.on('disconnected', function () { if (g === generation && !abgang) setTimeout(function () { try { if (g === generation && !p.destroyed && p.disconnected) p.reconnect(); } catch (e) { } }, 1200); });
        p.on('error', function (e) {
          if (g !== generation || auf) return; clearTimeout(zeit);
          if (e.type === 'unavailable-id' && (versuch || 0) < 4) { try { p.destroy(); } catch (x) { } eroeffnen(name, (versuch || 0) + 1); return; }
          raus(); bildStart('', fehlertext(e));
        });
      }, function () { if (g === generation) { raus(); bildStart('', fehlertext()); } });
    }
    function annehmen(c, g) {
      var id = null;
      c.on('data', function (m) {
        if (g !== generation || !m || typeof m !== 'object') return;
        if (id) c.zuletzt = Date.now();
        if (m._ === 'hallo') {
          if (id) return;
          var key = String(m.key || '').slice(0, 40), alt = null;
          Object.keys(geheim).forEach(function (k) { if (geheim[k] === key && finde(k)) alt = k; });
          if (!key || (!alt && L.spieler.length >= opt.max)) { roh(c, { _: 'nein', t: 'Der Raum ist voll.' }); setTimeout(function () { c.close(); }, 400); return; }
          if (alt) { id = alt; var vor = verb[id]; if (vor && vor !== c) { vor.alt = true; roh(vor, { _: 'nein', t: 'Du spielst jetzt in einem anderen Fenster weiter.' }); setTimeout(function () { try { vor.close(); } catch (e) { } }, 300); } var s = finde(id); s.da = true; clearTimeout(s.frist); delete s.frist; }
          else {
            id = 's' + (++zaehler); geheim[id] = key;
            var n = sauber(m.name) || 'Gast', basis = n.slice(0, 12), nr = 2; while (L.spieler.some(function (s) { return s.name.toLowerCase() === n.toLowerCase(); })) n = basis + ' ' + nr++;
            var frei = FARBEN.filter(function (f) { return !L.spieler.some(function (s) { return s.farbe === f; }); });
            var tz = [0, 0]; L.spieler.forEach(function (s) { tz[s.team]++; });
            L.spieler.push({ id: id, name: n, farbe: frei[0] || FARBEN[zaehler % FARBEN.length], team: tz[1] < tz[0] ? 1 : 0, da: true });
            meldung(n + ' ist dabei');
          }
          verb[id] = c; c.zuletzt = Date.now();
          roh(c, { _: 'willkommen', id: id, s: L.spieler, info: info, lauf: L.laeuft }); verteilen();
          if (L.laeuft && opt.stand) roh(c, { _: 'start', d: opt.stand(id), n: 1 });
          return;
        }
        if (!id || verb[id] !== c) return;
        if (m._ === 'puls') { roh(c, { _: 'puls' }); return; }
        if (m._ === 'team') { var sp = finde(id); if (sp && opt.teams && (m.t === 0 || m.t === 1) && !L.laeuft) { sp.team = m.t; verteilen(); } return; }
        if (m._ === 'tschuess') { entfernen(id); return; }
        if (m._ === 'g' && L.laeuft && opt.nachricht) opt.nachricht(m.m, id);
      });
      c.on('close', function () { if (g === generation && id && verb[id] === c) getrennt(id); });
      c.on('error', function () { });
    }
    function getrennt(id) {
      var s = finde(id); delete verb[id]; if (!s || !s.da) return;
      s.da = false; verteilen(); meldung(s.name + ' hat die Verbindung verloren');
      Object.defineProperty(s, 'frist', { value: setTimeout(function () { if (!s.da) entfernen(id); }, L.laeuft ? HALTEN : HALTEN_LOBBY), enumerable: false, configurable: true, writable: true });
    }
    function entfernen(id, grund) {
      var s = finde(id), c = verb[id]; if (!s) return;
      if (c) { if (grund) roh(c, { _: 'nein', t: grund }); setTimeout(function () { try { c.close(); } catch (e) { } }, 300); }
      delete verb[id]; delete geheim[id]; clearTimeout(s.frist); L.spieler = L.spieler.filter(function (x) { return x !== s; });
      if (opt.weg) opt.weg(id, s); verteilen(); meldung(s.name + ' ist raus');
    }
    function hostPuls() {
      var t = Date.now(); Object.keys(verb).forEach(function (id) { var c = verb[id]; if (t - c.zuletzt > STILL) { try { c.close(); } catch (e) { } getrennt(id); } });
      if (peer && peer.disconnected && !peer.destroyed) try { peer.reconnect(); } catch (e) { }
    }
    function spielStarten() {
      var d = opt.start(); if (!d) return; L.laeuft = true; verteilen();
      Object.keys(verb).forEach(function (id) { roh(verb[id], { _: 'start', d: d }); });
      zeigen(false); opt.beginnt(d, false);
    }

    /* ---------- Mitspielende ---------- */
    function schluessel() {
      var k = 'bs_lobby_key_' + opt.id, v = ''; try { v = sessionStorage.getItem(k) || ''; if (!v) { v = zufall(16); sessionStorage.setItem(k, v); } } catch (e) { v = L._key || (L._key = zufall(16)); }
      return v;
    }
    function betreten(code, name) {
      raus(); abgang = false; var g = generation; L.code = code; bildWarten('Verbinde mit Raum ' + code + ' …');
      holePeer().then(function () { if (g === generation) verbinden(code, name, g, false); }, function () { if (g === generation) { raus(); bildStart(code, fehlertext()); } });
    }
    function verbinden(code, name, g, wieder) {
      var drin = false, tot = false, p = new window.Peer({ debug: 0 }), alt = peer; peer = p; if (alt) try { alt.destroy(); } catch (e) { }
      var zeit = setTimeout(function () { schief(); }, 15000);
      function schief(e) {
        if (g !== generation || tot) return; tot = true; clearTimeout(zeit); try { p.destroy(); } catch (x) { }
        if (drin || wieder) { nochmal(code, name, g, e); return; }
        raus(); bildStart(code, fehlertext(e));
      }
      p.on('error', function (e) { if (!drin || (e.type !== 'peer-unavailable' && e.type !== 'network' && e.type !== 'server-error' && e.type !== 'socket-error' && e.type !== 'socket-closed')) schief(e); });
      p.on('open', function () {
        if (g !== generation || tot || zumHost && zumHost.open && zumHost.provider === p) return;
        var c = p.connect('buildspace-' + opt.id + '-' + code.toLowerCase(), { reliable: true, serialization: 'json' }); zumHost = c;
        c.on('open', function () { roh(c, { _: 'hallo', name: name, key: schluessel() }); });
        c.on('close', function () { schief(); }); c.on('error', function () { });
        c.on('data', function (m) {
          if (g !== generation || tot || !m || typeof m !== 'object') return; letzte = Date.now();
          switch (m._) {
            case 'willkommen':
              drin = true; clearTimeout(zeit); wiederSeit = 0; clearInterval(puls);
              puls = setInterval(function () { roh(c, { _: 'puls' }); if (Date.now() - letzte > STILL) { try { c.close(); } catch (e) { } schief(); } }, PULS);
              L.aktiv = true; L.ich = m.id; L.spieler = m.s; info = m.info || ''; adresse(code); wach(true); meldung(wieder ? 'Wieder verbunden' : '');
              if (!m.lauf) { if (L.laeuft && opt.zurueck) { L.laeuft = false; opt.zurueck(); } bildLobby(); } else if (opt.spieler) opt.spieler();
              break;
            case 'liste': L.spieler = m.s; info = m.info || ''; liste(); if (opt.spieler) opt.spieler(); break;
            case 'start': L.laeuft = true; zeigen(false); opt.beginnt(m.d, !!m.n); break;
            case 'lobby': L.laeuft = false; if (opt.zurueck) opt.zurueck(); bildLobby(); break;
            case 'g': if (L.laeuft && opt.nachricht) opt.nachricht(m.m, 'host'); break;
            case 'zu': tot = true; geschlossen('Der Host hat den Raum geschlossen.'); break;
            case 'nein': tot = true; clearTimeout(zeit); geschlossen(sauber(m.t, 120)); break;
          }
        });
      });
    }
    function nochmal(code, name, g, e) {
      if (g !== generation) return; clearInterval(puls); zumHost = null;
      if (!wiederSeit) wiederSeit = Date.now();
      if (Date.now() - wiederSeit > HALTEN) { geschlossen('Der Host ist nicht mehr erreichbar.'); return; }
      meldung('Verbindung unterbrochen, ich verbinde neu …', 0);
      clearTimeout(wiederTimer); wiederTimer = setTimeout(function () { if (g === generation) verbinden(code, name, g, true); }, 1500);
    }

    /* ---------- Für das Spiel ---------- */
    L.oeffnen = function (code) { if (L.aktiv) { if (L.laeuft) bildMenue(); else bildLobby(); } else bildStart(code || ''); };
    L.schliessen = function () { zeigen(false); };
    L.offen = function () { return offen; };
    L.senden = function (m, an, o) {
      var p = { _: 'g', m: m }, f = o && o.fluechtig;
      if (!L.host) return roh(zumHost, p, f);
      if (an) return roh(verb[an], p, f);
      Object.keys(verb).forEach(function (id) { roh(verb[id], p, f); }); return true;
    };
    L.weiter = function (m, von, o) { var p = { _: 'g', m: m }; Object.keys(verb).forEach(function (id) { if (id !== von) roh(verb[id], p, o && o.fluechtig); }); };
    L.finde = finde;
    L.name = function (id) { var s = finde(id); return s ? s.name : 'Jemand'; };
    L.farbe = function (id) { var s = finde(id); return s ? s.farbe : '#999999'; };
    L.meldung = meldung;
    L.verlassen = verlassen;
    L.zurLobby = function () {
      if (!L.host) return; L.laeuft = false; L.spieler.slice().forEach(function (s) { if (!s.da) entfernen(s.id); });
      Object.keys(verb).forEach(function (id) { roh(verb[id], { _: 'lobby' }); }); if (opt.zurueck) opt.zurueck(); info = opt.info ? opt.info() : ''; bildLobby(); verteilen();
    };
    document.addEventListener('visibilitychange', function () { if (L.aktiv && document.visibilityState === 'visible') { wach(true); if (L.host) hostPuls(); } });
    window.addEventListener('pagehide', function (e) { if (L.host && !e.persisted) Object.keys(verb).forEach(function (id) { roh(verb[id], { _: 'zu' }); }); });

    /* Einladungslink ?raum=CODE */
    var m = /[?&]raum=([A-Za-z0-9]{5})(?:&|#|$)/.exec(location.href);
    if (m) { var auf = function () { if (!L.aktiv) bildStart(m[1]); }; if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', auf); else auf(); }
    return L;
  }

  window.BuildspaceLobby = { neu: neu, FARBEN: FARBEN };
})();
