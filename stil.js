/* stil.js – gemeinsamer 2D-Look für SVG-Zeichnungen in den Werkstätten und Spielen auf buildspace.
   Gegenstück zu szene.js (3D). Sorgt dafür, dass Zeichnungen nicht wie einzelne flache Teile wirken,
   sondern wie Gegenstände auf einer Bühne: weiche Schatten, Papier-Verlauf, Farbverläufe in Flächen,
   Glanz auf Griffen. Alles als echte SVG-Filter/-Verläufe → scharf im Druck und auf dem iPad.

   Einbinden im <head>:   <script src="stil.js"></script>
   In SVG-Code (die Definitionen liegen einmal im Dokument und gelten für alle SVGs der Seite):
     BuildspaceStil.f('schatten')        → ' filter="url(#bs-schatten)"'   (große, weiche Schatten: Scheiben, Karten)
     BuildspaceStil.f('schatten-klein')  → feiner Schatten für Linien, Schilder
     BuildspaceStil.f('anheben')         → zweistufiger Schatten für Griffe/Knöpfe zum Ziehen
     fill="url(#bs-papier) #fff"          → Papier-Verlauf (mit Rückfallfarbe)
     fill="url(#bs-glanz)"                → Glanzkappe über runden Griffen
     BuildspaceStil.verlauf('#2E9E6A', cx, cy, r) → 'url(#…) #2E9E6A'  (Fläche hell in der Mitte, satt am Rand)
   Container mit Zeichnung: class="bs-buehne" (leichter Lichtkegel + Innenschatten, hell/dunkel).
   „Bewegung reduzieren“ und Druck: Schatten werden im Druck abgeschaltet.
*/
(function(){
  'use strict';
  if (window.BuildspaceStil) return;
  var NS = 'http://www.w3.org/2000/svg', defs = null, cache = {};

  var CSS = '' +
    '.bs-buehne{position:relative;background:radial-gradient(120% 90% at 50% 30%,#fff 0%,#F6F9FD 55%,#EBF1F8 100%)!important;box-shadow:inset 0 1px 0 rgba(255,255,255,.9),inset 0 -14px 30px -18px rgba(27,47,74,.16),0 1px 2px rgba(15,23,42,.06),0 14px 34px -18px rgba(15,23,42,.28)}' +
    'html[data-look="dunkel"] .bs-buehne{background:radial-gradient(120% 90% at 50% 30%,#34404f 0%,#2a3442 60%,#232c38 100%)!important;box-shadow:inset 0 1px 0 rgba(255,255,255,.06),inset 0 -14px 30px -18px rgba(0,0,0,.5),0 14px 34px -18px rgba(0,0,0,.6)}' +
    '@media print{[filter^="url(#bs-"]{filter:none!important}.bs-buehne{background:none!important;box-shadow:none!important}}';

  var DEFS = '' +
    '<filter id="bs-schatten" x="-25%" y="-25%" width="150%" height="160%" color-interpolation-filters="sRGB">' +
      '<feDropShadow dx="0" dy="2" stdDeviation="2" flood-color="#0F2340" flood-opacity=".14"/>' +
      '<feDropShadow dx="0" dy="10" stdDeviation="11" flood-color="#0F2340" flood-opacity=".16"/></filter>' +
    // Bereich in Nutzerkoordinaten: sonst verschwinden waagerechte/senkrechte Linien (Breite 0 → Filterfläche 0)
    '<filter id="bs-schatten-klein" filterUnits="userSpaceOnUse" x="-3000" y="-3000" width="6000" height="6000" color-interpolation-filters="sRGB">' +
      '<feDropShadow dx="0" dy="1.2" stdDeviation="1.2" flood-color="#0F2340" flood-opacity=".22"/></filter>' +
    '<filter id="bs-anheben" x="-60%" y="-60%" width="220%" height="240%" color-interpolation-filters="sRGB">' +
      '<feDropShadow dx="0" dy="1.5" stdDeviation="1.5" flood-color="#0F2340" flood-opacity=".25"/>' +
      '<feDropShadow dx="0" dy="6" stdDeviation="6" flood-color="#0F2340" flood-opacity=".22"/></filter>' +
    '<radialGradient id="bs-papier" cx="45%" cy="38%" r="70%">' +
      '<stop offset="0" stop-color="#FFFFFF"/><stop offset=".72" stop-color="#FBFCFE"/><stop offset="1" stop-color="#EEF3F9"/></radialGradient>' +
    '<linearGradient id="bs-glanz" x1="0" y1="0" x2="0" y2="1">' +
      '<stop offset="0" stop-color="#fff" stop-opacity=".55"/><stop offset=".5" stop-color="#fff" stop-opacity=".08"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient>';

  function ensure(){
    if (defs) return defs;
    var host = document.body || document.documentElement;
    if (!host) return null;
    var st = document.createElement('style'); st.textContent = CSS; (document.head || host).appendChild(st);
    var svg = document.createElementNS(NS, 'svg');
    svg.setAttribute('aria-hidden', 'true'); svg.setAttribute('focusable', 'false');
    svg.style.cssText = 'position:absolute;width:0;height:0;overflow:hidden;pointer-events:none';
    svg.innerHTML = '<defs>' + DEFS + '</defs>';
    host.appendChild(svg); defs = svg.firstChild;
    return defs;
  }
  if (document.body) ensure(); else document.addEventListener('DOMContentLoaded', ensure);

  function hex(c){
    c = String(c).trim();
    if (/^#[0-9a-f]{3}$/i.test(c)) c = '#' + c[1] + c[1] + c[2] + c[2] + c[3] + c[3];
    return /^#[0-9a-f]{6}$/i.test(c) ? c.toLowerCase() : null;
  }
  function mische(c, mit, k){
    var a = parseInt(c.slice(1), 16), b = parseInt(mit.slice(1), 16);
    var r = Math.round(((a >> 16) & 255) * (1 - k) + ((b >> 16) & 255) * k),
        g = Math.round(((a >> 8) & 255) * (1 - k) + ((b >> 8) & 255) * k),
        bl = Math.round((a & 255) * (1 - k) + (b & 255) * k);
    return '#' + ((1 << 24) | (r << 16) | (g << 8) | bl).toString(16).slice(1);
  }

  /* Radialer Verlauf für Flächen (z. B. Winkelsektor): innen hell, außen satt. Gibt fill-Wert mit Rückfallfarbe zurück. */
  function verlauf(farbe, cx, cy, r){
    var h = hex(farbe); if (!h || !ensure()) return farbe;
    var id = 'bs-v' + h.slice(1) + '-' + [cx, cy, r].map(function(n){ return Math.round(n || 0); }).join('_').replace(/-/g, 'm');
    if (!cache[id]){
      var g = document.createElementNS(NS, 'radialGradient');
      g.setAttribute('id', id);
      if (r != null){ g.setAttribute('gradientUnits', 'userSpaceOnUse'); g.setAttribute('cx', cx); g.setAttribute('cy', cy); g.setAttribute('r', r); }
      g.innerHTML = '<stop offset="0" stop-color="' + mische(h, '#ffffff', 0.55) + '"/><stop offset=".7" stop-color="' + mische(h, '#ffffff', 0.12) + '"/><stop offset="1" stop-color="' + mische(h, '#000000', 0.08) + '"/>';
      defs.appendChild(g); cache[id] = 1;
    }
    return 'url(#' + id + ') ' + h;
  }
  function f(name){ return ensure() ? ' filter="url(#bs-' + name + ')"' : ''; }

  window.BuildspaceStil = { f: f, verlauf: verlauf, mische: function(c, m, k){ var h = hex(c); return h ? mische(h, hex(m) || '#ffffff', k) : c; }, version: 1 };
})();
