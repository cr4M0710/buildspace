/* ---------------------------------------------------------
   verwandt.js – „Passt dazu“: verknüpft jedes Tool automatisch mit
   den dazu passenden Tools auf buildspace.

   Wird von protect.js auf jeder Tool-Seite nachgeladen (nicht auf der
   Startseite, nicht im Einbettungsmodus ?embed=1). Neue Tools brauchen
   dafür KEINEN eigenen Code: Die Liste kommt aus posts-data.js, die
   Zuordnung aus den Feldern des Eintrags:
     - gemeinsame Thema-Tags (bruchrechnung, prozent, geometrie, ki …)
     - gleiches Kerncurriculum-Kapitel (curriculum)
     - gleiches Fach/Unterordner, passende Jahrgänge, gleiche Art
     - ähnliche Wörter im Titel (z. B. „Bruch“, „Prozent“, „Wizard“)
     - optional von Hand: related: ["andere-datei.html", …] im Eintrag
       (gilt in beide Richtungen, auch über Kategorien hinweg)

   Ein Tipp auf ein passendes Tool öffnet es direkt im aktuellen Tool
   (Fenster mit eingebetteter Seite) – das eigene Tool bleibt mit
   seinem Stand erhalten. „Ganz öffnen“ wechselt komplett hinüber.
   Freigaben für Lernende (Kategorie, Kursmappe, Vertretung) werden
   beachtet: Es erscheinen nur Tools, die in der Freigabe enthalten
   sind, und die Freigabe-Parameter werden mitgegeben.

   Abschalten für eine einzelne Seite: data-verwandt="0" am
   protect.js-Tag. Eigener Knopf statt des schwebenden: im Tool
   BuildspaceVerwandt.open() aufrufen (und data-verwandt="0" setzen).
--------------------------------------------------------- */
(function (global) {
  "use strict";
  if (global.BuildspaceVerwandt) return;

  const script = document.currentScript;
  const SCHLICHT = !!(script && script.dataset && script.dataset.schlicht === "1");
  const BASE = (script && script.src ? script.src : location.href).replace(/verwandt\.js(?:\?.*)?$/, "");
  const MAX = 8;

  const META = ["spiel", "tool", "einzelarbeit", "partnerarbeit", "gruppenarbeit", "mehrgeraete", "klassenquiz", "vertretung"];
  const STOP = ["werkstatt", "spiel", "tool", "quiz", "jahrgang", "klasse", "mathe", "lernen", "lernpfad", "detektiv",
    "detektive", "challenge", "generator", "arena", "labor", "duell", "rennen", "wettenberg", "fuer", "für", "und", "der", "die", "das"];

  function esc(s) {
    return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) {
      return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c];
    });
  }
  function isExternal(url) { return /^https?:\/\//i.test(url); }
  function normPath(p) { return decodeURIComponent(p).replace(/\/index\.html$/, "/").replace(/\/+$/, "/"); }
  function pathOf(url) {
    try { return normPath(new URL(url, BASE).pathname); } catch (e) { return ""; }
  }
  function words(title) {
    const out = new Set();
    String(title || "").toLowerCase().replace(/[–—:()&]/g, " ").split(/[\s\-\/]+/).forEach(function (w) {
      w = w.replace(/[^a-zäöüß]/g, "");
      if (w.length >= 4 && STOP.indexOf(w) === -1) out.add(w.slice(0, 6));
    });
    return out;
  }

  /* Einträge mit derselben URL (z. B. ein Spiel unter Schule UND Freizeit) zusammenführen. */
  function mergePosts(posts) {
    const by = {};
    const order = [];
    posts.forEach(function (p) {
      if (!p || !p.url) return;
      let e = by[p.url];
      if (!e) {
        e = by[p.url] = { p: p, url: p.url, cats: new Set(), subs: new Set(), tags: new Set(), cur: new Set(), related: [], gate: p.gate || null, words: words(p.title) };
        order.push(e);
      }
      e.cats.add(p.category);
      e.subs.add(p.category + "/" + (p.subcategory || "") + "/" + (p.folder || ""));
      (p.tags || []).forEach(function (t) { e.tags.add(t); });
      [].concat(p.curriculum || []).forEach(function (c) { e.cur.add(c); });
      [].concat(p.related || []).forEach(function (r) { e.related.push(r); });
      if (!p.gate) e.gate = null;
    });
    return order;
  }

  function score(a, b) {
    let s = 0;
    if (a.related.indexOf(b.url) !== -1 || b.related.indexOf(a.url) !== -1) s += 100;
    let cat = null;
    a.cats.forEach(function (c) { if (!cat && b.cats.has(c)) cat = c; });
    if (!cat && s < 100) return 0;

    a.cur.forEach(function (c) { if (b.cur.has(c)) s += 8; });
    let themen = 0;
    a.tags.forEach(function (t) { if (META.indexOf(t) === -1 && !/^jg/.test(t) && b.tags.has(t)) themen++; });
    s += themen * 6;
    let sameSub = false, sameFolder = false;
    a.subs.forEach(function (x) {
      if (b.subs.has(x)) { sameSub = true; if (!/\/$/.test(x)) sameFolder = true; }
      else {
        const sub = x.replace(/\/[^/]*$/, "/");
        b.subs.forEach(function (y) { if (y.indexOf(sub) === 0) sameSub = true; });
      }
    });
    if (sameSub) s += 3;
    if (sameFolder) s += 2;
    if (cat === "handball") s += 3;

    const ja = [], jb = [];
    a.tags.forEach(function (t) { if (/^jg/.test(t)) ja.push(t); });
    b.tags.forEach(function (t) { if (/^jg/.test(t)) jb.push(t); });
    if (ja.length && jb.length) {
      const inter = ja.filter(function (t) { return jb.indexOf(t) !== -1; }).length;
      const uni = new Set(ja.concat(jb)).size;
      s += 3 * inter / uni;
      if (inter === 0 && themen > 0) s -= 3;
    }
    ["spiel", "tool", "mehrgeraete", "klassenquiz", "vertretung"].forEach(function (t) { if (a.tags.has(t) && b.tags.has(t)) s += 1; });
    let kw = 0;
    a.words.forEach(function (w) { if (b.words.has(w)) kw++; });
    s += kw * 5;

    const need = cat === "schule" ? 6 : cat === "freizeit" ? 4 : 3;
    return s >= need ? s : 0;
  }

  /* ---------- Freigaben & Zugriff ---------- */
  function shareInfo() {
    let q;
    try { q = new URLSearchParams(location.search); } catch (e) { return { active: false }; }
    const vertretung = q.get("vertretung") === "1";
    const active = q.get("share") === "1" || vertretung;
    const posts = q.get("posts") ? q.get("posts").split(",").map(function (s) { return s.trim(); }).filter(Boolean) : null;
    return { active: active, vertretung: vertretung, posts: posts, cat: q.get("cat") || null };
  }
  function allowed(e) {
    const P = global.Protect;
    /* Freizeit und Handball nehmen an „Passt dazu“ nicht teil. */
    if (!e.cats.has("schule")) return false;
    if (e.gate) {
      const full = P && typeof P.getAccess === "function" && P.getAccess() === "full";
      if (!full) return false;
    }
    const s = shareInfo();
    if (!s.active) return true;
    if (isExternal(e.url)) return false;
    if (s.vertretung) return e.tags.has("vertretung");
    if (s.posts) {
      const file = e.url.split("/").pop();
      return s.posts.indexOf(e.url) !== -1 || s.posts.indexOf(file) !== -1;
    }
    if (s.cat) return e.cats.has(s.cat);
    return false;
  }
  function hrefFor(e, embed) {
    if (isExternal(e.url)) return e.url;
    const P = global.Protect;
    let qs = (P && typeof P.shareQueryString === "function") ? P.shareQueryString() : "";
    if (embed) qs += (qs ? "&" : "?") + "embed=1";
    const parts = e.url.split("?");
    let url = new URL(parts[0], BASE).href;
    if (parts[1]) qs = qs ? qs + "&" + parts[1] : "?" + parts[1];
    return url + qs;
  }

  /* ---------- Daten laden ---------- */
  let cache = null;
  function loadPosts() {
    if (cache) return cache;
    cache = fetch(BASE + "posts-data.js", { cache: "no-cache" })
      .then(function (r) { if (!r.ok) throw new Error("HTTP " + r.status); return r.text(); })
      .then(function (txt) { return new Function(txt + "\n;return posts;")(); });
    return cache;
  }
  function findMatches(posts) {
    const list = mergePosts(posts);
    const here = normPath(location.pathname);
    const self = list.filter(function (e) { return !isExternal(e.url) && pathOf(e.url.split("?")[0]) === here; })[0];
    if (!self || !self.cats.has("schule")) return { self: null, matches: [] };
    const matches = list
      .filter(function (e) { return e !== self && allowed(e); })
      .map(function (e) { return { e: e, s: score(self, e) }; })
      .filter(function (x) { return x.s > 0; })
      .sort(function (x, y) { return y.s - x.s || String(x.e.p.title).localeCompare(String(y.e.p.title), "de"); })
      .slice(0, MAX)
      .map(function (x) { return x.e; });
    return { self: self, matches: matches };
  }

  /* ---------- Aussehen ---------- */
  const ICON = '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' +
    '<rect x="3" y="3" width="7.5" height="7.5" rx="2"/><rect x="13.5" y="13.5" width="7.5" height="7.5" rx="2"/><path d="M10.5 6.75h3.75a3 3 0 0 1 3 3v3.75M13.5 17.25H9.75a3 3 0 0 1-3-3V10.5"/></svg>';
  const GLASS = "border:1px solid rgba(255,255,255,0.22);background:linear-gradient(160deg,rgba(44,46,58,0.86),rgba(14,15,20,0.82));color:#F4F6FB;" +
    "backdrop-filter:blur(14px) saturate(130%);-webkit-backdrop-filter:blur(14px) saturate(130%);box-shadow:inset 0 1.5px 0 rgba(255,255,255,0.28),0 8px 24px rgba(0,0,0,0.5);";

  function ensureStyle() {
    if (document.getElementById("bs-verwandt-style")) return;
    const st = document.createElement("style");
    st.id = "bs-verwandt-style";
    st.textContent = [
      "#bs-verwandt-btn{position:fixed;right:18px;z-index:9998;display:inline-flex;align-items:center;gap:8px;padding:10px 14px;min-height:40px;border-radius:999px;font:600 13px/1.2 Arial,Helvetica,sans-serif;cursor:pointer;touch-action:manipulation;transition:opacity .35s ease,transform .18s ease;" + GLASS + "}",
      "#bs-verwandt-btn:hover{transform:translateY(-2px)}",
      "#bs-verwandt-btn .bs-v-count{min-width:18px;height:18px;padding:0 5px;border-radius:9px;background:rgba(255,255,255,0.2);font-size:11px;display:inline-flex;align-items:center;justify-content:center}",
      "html.protect-ui-hidden #bs-verwandt-btn{opacity:0!important;pointer-events:none!important;visibility:hidden;transition:opacity .5s ease,visibility 0s linear .5s}",
      "#bs-verwandt-tab{position:fixed;right:0;top:50%;transform:translateY(-50%);z-index:9998;width:26px;height:58px;padding:0;border-radius:14px 0 0 14px;border-right:none!important;display:flex;align-items:center;justify-content:center;cursor:pointer;opacity:.45;transition:opacity .2s;touch-action:manipulation;" + GLASS + "}",
      "#bs-verwandt-tab:hover,#bs-verwandt-tab:focus-visible{opacity:.95}",
      "#bs-verwandt-modal{position:fixed;inset:0;z-index:999999;display:flex;align-items:center;justify-content:center;padding:20px;background:rgba(0,0,0,0.62);backdrop-filter:blur(10px);-webkit-backdrop-filter:blur(10px);font-family:Arial,Helvetica,sans-serif}",
      "#bs-verwandt-modal .bs-v-card{width:100%;max-width:460px;max-height:min(640px,calc(100vh - 40px));display:flex;flex-direction:column;border-radius:24px;padding:18px 16px 14px;box-sizing:border-box;color:#F4F6FB;" +
        "border:1px solid rgba(255,255,255,0.22);background:linear-gradient(160deg,rgba(40,42,54,0.96),rgba(14,15,20,0.96));box-shadow:0 30px 80px rgba(0,0,0,0.6)}",
      "#bs-verwandt-modal .bs-v-head{display:flex;align-items:center;gap:10px;margin:0 4px 4px}",
      "#bs-verwandt-modal h2{flex:1;margin:0;font-size:17px;font-weight:700;letter-spacing:.01em}",
      "#bs-verwandt-modal .bs-v-sub{margin:0 4px 12px;font-size:12.5px;color:#AAABB2}",
      "#bs-verwandt-modal .bs-v-x{width:36px;height:36px;border-radius:50%;border:1px solid rgba(255,255,255,0.2);background:rgba(255,255,255,0.08);color:#F4F6FB;font-size:18px;line-height:1;cursor:pointer}",
      "#bs-verwandt-modal .bs-v-list{overflow-y:auto;-webkit-overflow-scrolling:touch;display:flex;flex-direction:column;gap:8px;padding:2px}",
      "#bs-verwandt-modal .bs-v-item{display:flex;align-items:center;gap:12px;width:100%;text-align:left;padding:10px 12px;border-radius:16px;border:1px solid rgba(255,255,255,0.14);background:rgba(255,255,255,0.06);color:inherit;cursor:pointer;font:inherit;text-decoration:none;box-sizing:border-box;min-height:56px}",
      "#bs-verwandt-modal .bs-v-item:hover,#bs-verwandt-modal .bs-v-item:focus-visible{background:rgba(255,255,255,0.14)}",
      "#bs-verwandt-modal .bs-v-emo{flex:0 0 40px;height:40px;border-radius:12px;display:flex;align-items:center;justify-content:center;font-size:22px;background:linear-gradient(155deg,rgba(255,255,255,0.2),rgba(255,255,255,0.05))}",
      "#bs-verwandt-modal .bs-v-txt{flex:1;min-width:0}",
      "#bs-verwandt-modal .bs-v-t{display:block;font-size:14.5px;font-weight:700}",
      "#bs-verwandt-modal .bs-v-e{display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow:hidden;font-size:12px;color:#B9BAC2;margin-top:2px}",
      "#bs-verwandt-modal .bs-v-go{flex:0 0 auto;font-size:11.5px;color:#C9CAD2;white-space:nowrap}",
      "#bs-verwandt-modal .bs-v-empty{font-size:13.5px;color:#C9CAD2;padding:10px 4px}",
      "#bs-verwandt-view{position:fixed;inset:0;z-index:1000000;display:flex;flex-direction:column;background:#0B0C10}",
      "#bs-verwandt-view .bs-v-bar{display:flex;align-items:center;gap:8px;padding:8px 10px;padding-top:max(8px,env(safe-area-inset-top));font:600 13.5px/1.2 Arial,Helvetica,sans-serif;color:#F4F6FB;background:linear-gradient(180deg,rgba(40,42,54,0.98),rgba(20,21,28,0.98));border-bottom:1px solid rgba(255,255,255,0.12)}",
      "#bs-verwandt-view .bs-v-bar b{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;font-size:14.5px}",
      "#bs-verwandt-view .bs-v-btn{min-height:38px;padding:0 14px;border-radius:999px;border:1px solid rgba(255,255,255,0.24);background:rgba(255,255,255,0.1);color:#F4F6FB;font:600 13px Arial,Helvetica,sans-serif;cursor:pointer;text-decoration:none;display:inline-flex;align-items:center;gap:6px;white-space:nowrap}",
      "#bs-verwandt-view iframe{flex:1;width:100%;border:0;background:#fff}",
      "@media (max-width:480px){#bs-verwandt-btn .bs-v-label{display:none}#bs-verwandt-view .bs-v-btn .bs-v-long{display:none}}",
      "html.embed-mode #bs-verwandt-btn,html.embed-mode #bs-verwandt-tab{display:none!important}",
      "@media print{#bs-verwandt-btn,#bs-verwandt-tab,#bs-verwandt-modal,#bs-verwandt-view{display:none!important}}"
    ].join("\n");
    document.head.appendChild(st);
  }

  /* ---------- Fenster ---------- */
  let state = { self: null, matches: [] };
  let lastFocus = null;

  function closeModal() {
    const m = document.getElementById("bs-verwandt-modal");
    if (m) m.remove();
    if (lastFocus && lastFocus.focus) try { lastFocus.focus(); } catch (e) {}
  }
  function closeView() {
    const v = document.getElementById("bs-verwandt-view");
    if (v) v.remove();
    document.documentElement.style.overflow = "";
  }
  function onKey(ev) {
    if (ev.key !== "Escape") return;
    if (document.getElementById("bs-verwandt-view")) closeView();
    else if (document.getElementById("bs-verwandt-modal")) closeModal();
  }

  function openView(e) {
    closeModal();
    closeView();
    ensureStyle();
    const v = document.createElement("div");
    v.id = "bs-verwandt-view";
    v.setAttribute("role", "dialog");
    v.setAttribute("aria-label", e.p.title);
    v.innerHTML =
      '<div class="bs-v-bar">' +
        '<button type="button" class="bs-v-btn" data-act="back" aria-label="Zurück zur Liste">‹ <span class="bs-v-long">Passt dazu</span></button>' +
        "<b>" + esc((e.p.emoji ? e.p.emoji + " " : "") + e.p.title) + "</b>" +
        '<a class="bs-v-btn" data-act="full" href="' + esc(hrefFor(e, false)) + '" target="_top">↗ <span class="bs-v-long">Ganz öffnen</span></a>' +
        '<button type="button" class="bs-v-btn" data-act="close" aria-label="Schließen">✕</button>' +
      "</div>" +
      '<iframe title="' + esc(e.p.title) + '" src="' + esc(hrefFor(e, true)) + '" allow="fullscreen; clipboard-write; camera; microphone; autoplay" allowfullscreen></iframe>';
    v.querySelector('[data-act="close"]').addEventListener("click", closeView);
    v.querySelector('[data-act="back"]').addEventListener("click", function () { closeView(); open(); });
    document.body.appendChild(v);
    document.documentElement.style.overflow = "hidden";
  }

  function open() {
    ensureStyle();
    closeModal();
    lastFocus = document.activeElement;
    const m = document.createElement("div");
    m.id = "bs-verwandt-modal";
    m.setAttribute("role", "dialog");
    m.setAttribute("aria-modal", "true");
    m.setAttribute("aria-labelledby", "bs-verwandt-h");
    let items = "";
    state.matches.forEach(function (e, i) {
      const ext = isExternal(e.url);
      items +=
        '<button type="button" class="bs-v-item" data-i="' + i + '">' +
          '<span class="bs-v-emo" aria-hidden="true">' + esc(e.p.emoji || "🔗") + "</span>" +
          '<span class="bs-v-txt"><span class="bs-v-t">' + esc(e.p.title) + '</span><span class="bs-v-e">' + esc(e.p.excerpt || "") + "</span></span>" +
          '<span class="bs-v-go">' + (ext ? "↗ extern" : "Öffnen ›") + "</span>" +
        "</button>";
    });
    m.innerHTML =
      '<div class="bs-v-card">' +
        '<div class="bs-v-head"><span aria-hidden="true">' + ICON + '</span><h2 id="bs-verwandt-h">Passt dazu</h2>' +
        '<button type="button" class="bs-v-x" aria-label="Schließen">✕</button></div>' +
        '<p class="bs-v-sub">Tools auf buildspace, die zu „' + esc(state.self ? state.self.p.title : document.title) + '“ passen. Sie öffnen sich hier drin – dein Stand bleibt erhalten.</p>' +
        '<div class="bs-v-list">' + (items || '<p class="bs-v-empty">Noch keine passenden Tools gefunden.</p>') + "</div>" +
      "</div>";
    m.addEventListener("click", function (ev) {
      if (ev.target === m) { closeModal(); return; }
      if (ev.target.closest(".bs-v-x")) { closeModal(); return; }
      const it = ev.target.closest(".bs-v-item");
      if (!it) return;
      const e = state.matches[Number(it.dataset.i)];
      if (!e) return;
      if (isExternal(e.url)) { closeModal(); global.open(e.url, "_blank", "noopener"); }
      else openView(e);
    });
    document.body.appendChild(m);
    const first = m.querySelector(".bs-v-item, .bs-v-x");
    if (first) try { first.focus({ preventScroll: true }); } catch (err) {}
  }

  function addTrigger() {
    if (document.getElementById("bs-verwandt-btn") || document.getElementById("bs-verwandt-tab")) return;
    ensureStyle();
    const n = state.matches.length;
    const label = n + (n === 1 ? " passendes Tool" : " passende Tools");
    let el;
    if (SCHLICHT) {
      /* Eigenständige Apps (Handball, Hitwerk …): nur eine schmale Lasche am rechten Rand. */
      el = document.createElement("button");
      el.id = "bs-verwandt-tab";
      el.innerHTML = ICON;
    } else {
      el = document.createElement("button");
      el.id = "bs-verwandt-btn";
      el.innerHTML = ICON + '<span class="bs-v-label">Passt dazu</span><span class="bs-v-count">' + n + "</span>";
      /* Über den vorhandenen Knöpfen unten rechts (Freigeben, QR-Aushang) einreihen. */
      let bottom = 18;
      if (document.getElementById("protect-share-btn")) bottom = Math.max(bottom, 70);
      if (document.getElementById("protect-poster-btn")) bottom = Math.max(bottom, 122);
      el.style.bottom = "max(" + bottom + "px, env(safe-area-inset-bottom))";
    }
    el.type = "button";
    el.title = label;
    el.setAttribute("aria-label", label + " öffnen");
    el.addEventListener("click", open);
    document.body.appendChild(el);
  }

  function init() {
    const inFrame = (function () { try { return global.self !== global.top; } catch (e) { return true; } })();
    let embed = false;
    try { embed = new URLSearchParams(location.search).get("embed") === "1"; } catch (e) {}
    if (embed || inFrame) return;
    document.addEventListener("keydown", onKey);
    loadPosts().then(function (posts) {
      state = findMatches(posts);
      if (!state.self || !state.matches.length) return;
      if (!(script && script.dataset && script.dataset.button === "0")) addTrigger();
    }).catch(function () { /* offline ohne Cache o. Ä.: einfach kein Knopf */ });
  }

  global.BuildspaceVerwandt = {
    open: function () {
      loadPosts().then(function (posts) { if (!state.self) state = findMatches(posts); open(); }).catch(function () {});
    },
    list: function () { return loadPosts().then(function (posts) { return findMatches(posts).matches.map(function (e) { return e.p; }); }); },
    _score: score,
    _merge: mergePosts
  };

  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", init);
  else init();
})(window);
