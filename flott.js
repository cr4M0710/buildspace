/* flott.js – hält 3D-Spiele und -Tools (Three.js) auf schwächeren Geräten flüssig.
   Misst laufend die Bildrate. Ruckelt es, wird stufenweise entlastet: zuerst Unschärfe-Effekte
   der Anzeigen aus und Schatten nur jedes zweite Bild, dann die Auflösung in kleinen Schritten.
   Hat das Gerät wieder Luft, geht es zurück. Bringt das Entlasten nichts (z. B. Stromsparmodus mit
   festen 30 Bildern), bleibt die volle Qualität.

   Einbinden direkt NACH three.min.js:  <script src="flott.js"></script>
   – mehr ist nicht nötig, jeder neue WebGLRenderer wird automatisch betreut.
   Bei Three.js als Modul:  BuildspaceFlott.anpassen(renderer)
   Nicht einbinden, wenn das Spiel die Auflösung selbst fein regelt (Nachtwache, Sprudelsturm). */
(function () {
  "use strict";
  var W = window, D = document;
  if (W.BuildspaceFlott) return;
  var STUFEN = [1, 1, 0.85, 0.72, 0.6, 0.5];   // Anteil der Auflösung; ab Stufe 1 auch Blur aus + halbe Schattenrate
  var LANGSAM = 20.5, GUT = 17.6, FENSTER = 40;
  var alle = [];

  function blurAus(an) {
    var de = D.documentElement;
    if (!D.getElementById("bs-flott-css")) {
      var st = D.createElement("style"); st.id = "bs-flott-css";
      st.textContent = "html.bs-flott *{-webkit-backdrop-filter:none!important;backdrop-filter:none!important}";
      D.head.appendChild(st);
    }
    de.classList.toggle("bs-flott", an);
  }

  function anpassen(r) {
    if (!r || r.__flott || typeof r.render !== "function" || typeof r.setPixelRatio !== "function") return r;
    var echtPR = r.setPixelRatio, echtRender = r.render;
    var z = r.__flott = { stufe: 0, basis: r.getPixelRatio(), ms: 0 };
    var letzte = 0, summe = 0, n = 0, warte = 0, start = 0, lahm = 0, gut = 0, bild = 0;
    var probe = null, ruhe = 0, decke = 0, deckeBis = 0, eigenerSchatten = r.shadowMap && r.shadowMap.autoUpdate === false;

    function faktor() {
      var f = STUFEN[z.stufe], unten = z.basis > 1 || (W.devicePixelRatio || 1) > 1.25 ? 1 / z.basis : 0.8;   // nie gröber als 1 Bildpunkt je CSS-Pixel (alte Bildschirme: 0,8)
      return Math.max(f, Math.min(1, unten));
    }
    function setze(s) {
      var vorher = faktor(); z.stufe = s;
      if (faktor() !== vorher) echtPR.call(r, z.basis * faktor());
      blurAus(alle.some(function (x) { return x.__flott.stufe > 0; }));
      if (r.shadowMap && !eigenerSchatten) { r.shadowMap.autoUpdate = s === 0; r.shadowMap.needsUpdate = true; }
      summe = n = 0; warte = 10; lahm = gut = 0;
    }
    function maximal() {
      for (var s = z.stufe + 1; s < STUFEN.length; s++) {
        var alt = faktor(), merk = z.stufe; z.stufe = s; var neu = faktor(); z.stufe = merk;
        if (s === 1 || neu < alt) return s;
      }
      return -1;
    }
    function pruefe(jetzt) {
      var ms = summe / n; summe = n = 0; z.ms = ms;
      if (probe) {                                        // hat die letzte Stufe etwas gebracht?
        if (ms > probe.ms * 0.94) probe.nieten++; else { probe.nieten = 0; probe.von = z.stufe; }
        probe.ms = Math.min(probe.ms, ms);
        if (probe.nieten >= 3) { var zu = probe.von; probe = null; ruhe = jetzt + 60000; setze(zu); return; }
      }
      if (ms > LANGSAM) {
        gut = 0;
        if (jetzt < ruhe || ++lahm < 2 && !probe) return;
        if (z.hoch && jetzt - z.hoch < 6000) { decke = z.stufe + 1; deckeBis = jetzt + 120000; }
        var s = maximal();
        if (s < 0) { if (probe && probe.nieten) { var v = probe.von; probe = null; ruhe = jetzt + 60000; setze(v); } else probe = null; return; }
        if (!probe) probe = { ms: ms, von: z.stufe, nieten: 0 };
        setze(s);
      } else {
        lahm = 0; probe = null;
        if (ms < GUT && z.stufe > 0) {
          if (++gut >= 18 && !(jetzt < deckeBis && z.stufe <= decke)) { z.hoch = jetzt; setze(z.stufe - 1); }   // ca. 12 s ruhig: eine Stufe schöner
        } else gut = 0;
      }
    }

    r.setPixelRatio = function (v) { if (v === undefined) return; z.basis = v; echtPR.call(r, v * faktor()); };
    r.render = function () {
      var ziel = r.getRenderTarget ? r.getRenderTarget() : null;
      if (!ziel) {
        var jetzt = performance.now(), dt = jetzt - letzte;
        if (dt > 4) {                                     // mehrere Aufrufe im selben Bild zählen einmal
          letzte = jetzt; if (!start) start = jetzt; bild++;
          var c = r.domElement;
          if (dt < 250 && jetzt - start > 2000 && !D.hidden && c && c.isConnected && c.clientWidth * c.clientHeight > 120000) {
            if (warte > 0) warte--;
            else { summe += dt; if (++n >= FENSTER) pruefe(jetzt); }
          } else if (dt >= 250) { summe = n = 0; warte = 5; }
          if (z.stufe > 0 && r.shadowMap && !eigenerSchatten && bild % 2 === 0) r.shadowMap.needsUpdate = true;
        }
      }
      return echtRender.apply(r, arguments);
    };
    alle.push(r);
    var weg = r.dispose;
    if (weg) r.dispose = function () { var i = alle.indexOf(r); if (i >= 0) alle.splice(i, 1); return weg.apply(r, arguments); };
    return r;
  }

  W.BuildspaceFlott = {
    anpassen: anpassen,
    stand: function () { return alle.map(function (r) { return { stufe: r.__flott.stufe, ms: Math.round(r.__flott.ms * 10) / 10, aufloesung: r.getPixelRatio() }; }); }
  };

  var T = W.THREE;
  if (T && T.WebGLRenderer) {
    var Echt = T.WebGLRenderer;
    var Neu = function (p) {
      p = p || {};
      if (p.powerPreference === undefined) p.powerPreference = "high-performance";
      return anpassen(new Echt(p));
    };
    Neu.prototype = Echt.prototype;
    try { T.WebGLRenderer = Neu; } catch (e) {}
  }
})();
