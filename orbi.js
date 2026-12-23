/* Orbi – das Maskottchen von buildspace (Marc Stroh)
   Die Figur selbst zeichnet orbi-figur.js live in 3D. Dieses Skript sagt ihr,
   wo sie steht und was sie tut:
   - Orte: Willkommensfenster (protect.js) → Ecke unten rechts → Oberkante des
     Tool-Finders.
     Es gibt nur EINE Zeichenfläche, sie zieht jeweils um.
   - Verhalten: schaut dem Zeiger nach, blinzelt, winkt zur Begrüßung, hüpft bei
     einem neuen Favoriten.
   - Antippen öffnet den Tool-Finder: Jahrgang, Fach und Art wählen, Orbi zeigt
     drei passende Schul-Tools aus posts-data.js.
   - An/aus: Menü → Einstellungen → „Orbi“ (localStorage "buildspace_orbi").
   - Bei „Bewegung reduzieren“ steht Orbi still. In Freigabe- und Einbettungs-
     ansicht bleibt er weg. Ohne WebGL erscheint assets/orbi/orbi.webp. */
(function () {
  "use strict";
  var KEY = "buildspace_orbi", WAHL_KEY = "buildspace_orbi_wahl";
  var doc = document.documentElement;
  var weniger = window.matchMedia ? window.matchMedia("(prefers-reduced-motion: reduce)") : { matches: false };

  var TEXT = {
    de: { on: "An", off: "Aus", hit: "Orbi fragen: passendes Tool finden", titel: "Was suchst du?",
      jg: "Jahrgang", fach: "Fach", art: "Art", spiel: "Spiel", tool: "Tool", andere: "Andere zeigen", aus: "Orbi ausblenden", zu: "Schließen",
      leer: "Dazu gibt es noch nichts. Wähle etwas ab, dann finde ich mehr." },
    en: { on: "On", off: "Off", hit: "Ask Orbi: find a matching tool", titel: "What are you looking for?",
      jg: "Year", fach: "Subject", art: "Type", spiel: "Game", tool: "Tool", andere: "Show others", aus: "Hide Orbi", zu: "Close",
      leer: "Nothing here yet. Remove a choice and I'll find more." }
  };
  function T() { return /^en/i.test(doc.lang || "") ? TEXT.en : TEXT.de; }
  function lesen(k) { try { return localStorage.getItem(k); } catch (e) { return null; } }
  function merken(k, v) { try { localStorage.setItem(k, v); } catch (e) {} }
  function istAn() { return lesen(KEY) !== "off"; }
  function gesperrt() { return doc.classList.contains("share-mode") || doc.classList.contains("embed-mode"); }
  function still() { return weniger.matches || doc.classList.contains("calm"); }
  function el(tag, cls, attrs) { var n = document.createElement(tag); if (cls) n.className = cls; for (var k in attrs || {}) n.setAttribute(k, attrs[k]); return n; }

  /* ---------- Figur ---------- */
  var flaeche = el("canvas", "orbi-figur", { "aria-hidden": "true" });
  var figur = window.OrbiFigur ? window.OrbiFigur.erstellen(flaeche) : null;
  if (!figur) flaeche = el("img", "orbi-figur", { src: "assets/orbi/orbi.webp", alt: "" });

  var ecke = el("button", "orbi-ecke", { type: "button", "aria-haspopup": "dialog" });
  ecke.hidden = true;
  var ort = "", finderOffen = false, begruesst = false;

  function fenster() {
    var alle = document.querySelectorAll("#protect-overlay .protect-icon");
    return alle.length ? alle[alle.length - 1] : null;
  }

  /* Entscheidet, wo Orbi gerade hingehört, und zieht ihn bei Bedarf um. */
  function platzieren() {
    var an = istAn() && !gesperrt();
    var tor = fenster(), neu = "", ziel = null;
    if (an && tor) { neu = "tor"; ziel = tor; }
    else if (an && finderOffen) { neu = "finder"; ziel = buehne; }
    else if (an) { neu = "ecke"; ziel = ecke; }
    ecke.hidden = neu !== "ecke";
    if (!ziel) { ort = ""; if (figur) figur.stop(); flaeche.remove(); return; }
    if (flaeche.parentNode !== ziel) {
      if (neu === "tor") tor.classList.add("hat-orbi");
      ziel.insertBefore(flaeche, ziel.firstChild);
    }
    var wechsel = ort !== neu;
    ort = neu;
    if (!figur) return;
    figur.modus({ hell: doc.getAttribute("data-theme") === "light" && neu !== "tor" });
    laufen();
    if (wechsel && !still()) {
      if (neu === "tor" || (neu === "ecke" && !begruesst)) { begruesst = neu === "ecke"; setTimeout(function () { if (ort === neu) figur.geste("winken"); }, 500); }
      else if (neu === "finder") figur.geste("nicken");
    }
  }

  /* ---------- Laufen und Ruhen: Nach einer Minute ohne Eingabe steht das Bild (spart Akku) ---------- */
  var ruheTimer = 0;
  function laufen() {
    if (!figur || !ort) return;
    if (still()) { figur.stop(); figur.blick(0, 0); requestAnimationFrame(function () { figur.bild({ zeit: 1, geste: null, froh: 0, blick: [0, 0] }); }); return; }
    if (document.hidden) { figur.stop(); return; }
    figur.start();
    clearTimeout(ruheTimer);
    ruheTimer = setTimeout(function () { figur.stop(); }, 60000);
  }

  var letzterBlick = 0;
  function schauen(x, y) {
    if (!figur || !ort || still()) return;
    var r = flaeche.getBoundingClientRect();
    figur.blick((x - r.left - r.width / 2) / (window.innerWidth * 0.32), -(y - r.top - r.height * 0.35) / (window.innerHeight * 0.36));
    letzterBlick = Date.now();
  }
  document.addEventListener("pointermove", function (e) { schauen(e.clientX, e.clientY); laufen(); }, { passive: true });
  document.addEventListener("pointerdown", function (e) { schauen(e.clientX, e.clientY); laufen(); }, { passive: true });
  /* Ohne Zeiger (iPad, iPhone) sieht sich Orbi ab und zu selbst um. */
  setInterval(function () {
    if (!figur || !ort || still() || document.hidden || Date.now() - letzterBlick < 3500) return;
    if (Math.random() < 0.55) figur.blick(0, 0); else figur.blick(Math.random() * 1.6 - 0.8, Math.random() * 0.8 - 0.3);
  }, 2600);

  var seiteTimer = 0, letztesY = 0;
  window.addEventListener("scroll", function () {
    laufen();
    var y = window.scrollY;
    if (Math.abs(y - letztesY) < 4) return;
    letztesY = y;
    ecke.classList.add("zur-seite");
    clearTimeout(seiteTimer);
    seiteTimer = setTimeout(function () { ecke.classList.remove("zur-seite"); }, 700);
  }, { passive: true });

  /* Neuer Favorit: Orbi freut sich mit. */
  document.addEventListener("click", function (e) {
    var b = e.target.closest && e.target.closest(".post-fav-btn");
    if (b && figur && !still() && b.getAttribute("aria-pressed") === "false") figur.geste("huepfen");
  }, true);

  /* ---------- Tool-Finder ---------- */
  var FAECHER = ["mathematik", "arbeitslehre", "gesellschaftslehre", "weiterefaecher"];
  var grund = el("div", "orbi-finder-grund"); grund.hidden = true;
  var finder = el("section", "orbi-finder", { role: "dialog", "aria-modal": "true", "aria-labelledby": "orbi-titel", tabindex: "-1" }); finder.hidden = true;
  var buehne = el("div", "orbi-buehne", { "aria-hidden": "true" });
  var innen = el("div", "orbi-innen");
  finder.appendChild(buehne); finder.appendChild(innen);
  var wahl = { jg: "", fach: "", art: "" }, versatz = 0, reihe = [], rueck = null;

  function treffer() {
    var gesehen = {};
    return posts.filter(function (p) {
      if (p.category !== "schule" || p.folder || p.gate || p.subcategory === "faecheruebergreifend" || !isPostAllowed(p) || gesehen[p.url]) return false;
      gesehen[p.url] = 1;
      var tags = p.tags || [];
      return (!wahl.jg || tags.indexOf(wahl.jg) >= 0) && (!wahl.fach || p.subcategory === wahl.fach) && (!wahl.art || tags.indexOf(wahl.art) >= 0);
    });
  }
  function mischen() {
    reihe = treffer(); versatz = 0;
    for (var i = reihe.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)), t = reihe[i]; reihe[i] = reihe[j]; reihe[j] = t; }
  }
  function gruppe(id, titel, werte) {
    return '<fieldset class="orbi-gruppe"><legend>' + titel + '</legend><div class="orbi-wahl">' + werte.map(function (w) {
      return '<button type="button" data-gruppe="' + id + '" data-wert="' + w[0] + '" aria-pressed="' + (wahl[id] === w[0]) + '">' + escapeHtml(w[1]) + "</button>";
    }).join("") + "</div></fieldset>";
  }
  function liste() {
    var tx = T(), zeigen = [];
    for (var i = 0; i < Math.min(3, reihe.length); i++) zeigen.push(reihe[(versatz + i) % reihe.length]);
    var html = zeigen.length
      ? '<ul class="orbi-treffer">' + zeigen.map(function (p0) {
          var p = localizePost(p0), extern = /^https?:/i.test(p.url);
          return '<li><a href="' + escapeHtml(p.url) + '"' + (extern ? ' target="_blank" rel="noopener noreferrer"' : "") + '><span class="post-thumb" aria-hidden="true"><span class="post-thumb-emoji">' + escapeHtml(p0.emoji || "") + "</span>" + previewImage(p0) +
            "</span><span><b>" + escapeHtml(p.title) + "</b><small>" + escapeHtml(p.excerpt) + "</small></span></a></li>";
        }).join("") + "</ul>"
      : '<p class="orbi-leer">' + tx.leer + "</p>";
    innen.querySelector(".orbi-ergebnis").innerHTML = html;
    innen.querySelector(".orbi-andere").hidden = reihe.length <= 3;
  }
  function malen() {
    var tx = T();
    innen.innerHTML = '<div class="orbi-kopf"><h2 id="orbi-titel">' + tx.titel + '</h2><button type="button" class="icon-btn orbi-zu" aria-label="' + tx.zu + '"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" aria-hidden="true"><path d="M6 6l12 12M18 6 6 18"/></svg></button></div>' +
      gruppe("jg", tx.jg, ["5", "6", "7", "8", "9", "10"].map(function (n) { return ["jg" + n, n]; })) +
      gruppe("fach", tx.fach, FAECHER.map(function (f) { return [f, subfolderLabel(f)]; })) +
      gruppe("art", tx.art, [["spiel", tx.spiel], ["tool", tx.tool]]) +
      '<div class="orbi-ergebnis" aria-live="polite"></div>' +
      '<div class="orbi-fuss"><button type="button" class="glass-btn orbi-andere">' + tx.andere + '</button><button type="button" class="orbi-aus">' + tx.aus + "</button></div>";
    liste();
  }
  function oeffnen() {
    if (finderOffen || typeof posts === "undefined") return;
    try { var g = JSON.parse(lesen(WAHL_KEY) || "{}"); wahl.jg = /^jg(5|6|7|8|9|10)$/.test(g.jg) ? g.jg : ""; } catch (e) {}
    /* Auf einer Fachseite ist das Fach schon gewählt. */
    var m = /^#\/schule\/([a-z]+)/.exec(location.hash || "");
    wahl.fach = m && FAECHER.indexOf(m[1]) >= 0 ? m[1] : ""; wahl.art = "";
    mischen(); malen();
    rueck = document.activeElement;
    finderOffen = true; finder.hidden = grund.hidden = false;
    platzieren();
    finder.focus({ preventScroll: true });
  }
  function schliessen(fokus) {
    if (!finderOffen) return;
    finderOffen = false; finder.hidden = grund.hidden = true;
    platzieren();
    if (fokus) (rueck && rueck !== document.body && rueck.offsetParent !== null ? rueck : ecke).focus({ preventScroll: true });
  }
  innen.addEventListener("click", function (e) {
    var b = e.target.closest("button");
    if (!b) { if (e.target.closest("a")) schliessen(false); return; }
    if (b.dataset.gruppe) {
      var g = b.dataset.gruppe;
      wahl[g] = wahl[g] === b.dataset.wert ? "" : b.dataset.wert;
      innen.querySelectorAll('[data-gruppe="' + g + '"]').forEach(function (x) { x.setAttribute("aria-pressed", String(x.dataset.wert === wahl[g])); });
      if (g === "jg") merken(WAHL_KEY, JSON.stringify({ jg: wahl.jg }));
      mischen(); liste();
      if (figur && !still()) figur.geste(reihe.length ? "nicken" : "suchen");
    } else if (b.classList.contains("orbi-andere")) { versatz = (versatz + 3) % reihe.length; liste(); if (figur && !still()) figur.geste("suchen"); }
    else if (b.classList.contains("orbi-aus")) { schliessen(false); setzen(false); }
    else schliessen(true);
  });
  grund.addEventListener("click", function () { schliessen(true); });
  document.addEventListener("keydown", function (e) {
    if (!finderOffen) return;
    if (e.key === "Escape") { schliessen(true); return; }
    if (e.key !== "Tab") return;
    var f = [].filter.call(finder.querySelectorAll("button, a"), function (n) { return n.offsetParent !== null; });
    var a = document.activeElement;
    if (e.shiftKey && (a === f[0] || a === finder)) { e.preventDefault(); f[f.length - 1].focus(); }
    else if (!e.shiftKey && a === f[f.length - 1]) { e.preventDefault(); f[0].focus(); }
  });
  [ecke].forEach(function (b) {
    b.addEventListener("click", oeffnen);
    b.addEventListener("pointerenter", function (e) { if (figur && e.pointerType === "mouse") figur.froh(true); });
    b.addEventListener("pointerleave", function () { if (figur) figur.froh(false); });
  });

  /* ---------- Einstellung im Menü ---------- */
  function texte() {
    var tx = T(), an = istAn();
    document.querySelectorAll("[data-orbi-set]").forEach(function (b) {
      var w = b.getAttribute("data-orbi-set") === "on";
      b.setAttribute("aria-pressed", String(w === an)); b.textContent = w ? tx.on : tx.off;
    });
    ecke.setAttribute("aria-label", tx.hit);
  }
  function setzen(an) { merken(KEY, an ? "on" : "off"); texte(); platzieren(); }

  /* ---------- Start ---------- */
  function init() {
    document.body.appendChild(ecke); document.body.appendChild(grund); document.body.appendChild(finder);
    texte();
    document.querySelectorAll("[data-orbi-set]").forEach(function (b) { b.addEventListener("click", function () { setzen(b.getAttribute("data-orbi-set") === "on"); }); });
    new MutationObserver(function () { texte(); platzieren(); }).observe(doc, { attributes: true, attributeFilter: ["lang", "class", "data-theme"] });
    new MutationObserver(function () { if (!!fenster() !== (ort === "tor") || !flaeche.isConnected) platzieren(); }).observe(document.body, { childList: true });
    window.addEventListener("hashchange", function () { schliessen(false); });
    window.addEventListener("resize", function () { laufen(); });
    document.addEventListener("visibilitychange", laufen);
    platzieren();
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", init); else init();
})();
