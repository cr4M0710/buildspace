/* ---------------------------------------------------------
   knopf.js – Button-Muster für alle Seiten auf buildspace

   Einbinden (im <head>, NICHT defer, damit Übergänge zwischen
   Seiten klappen):   <script src="knopf.js"></script>
   Unterordner:       <script src="../knopf.js"></script>

   Muster (nur dort, wo sie dem Nutzer wirklich helfen):
     laden    1  Ladekreis → Haken: Aktionen, die dauern (Cloud,
                 Export). Breite bleibt, Doppeltippen gesperrt.
     halten   2  Halten zum Bestätigen: Unumkehrbares (Löschen,
                 Zurücksetzen). Ersetzt die Ja/Nein-Abfrage.
     wischen  3  Wischen zum Bestätigen: Buchen von Geld/Strafen.
     pruefen  4  Wackeln bei Fehler: falsche Antwort, falscher Code.
     herz     5  Herz-Pop: Favorit/Merken.
     wachsen  6  Wächst in den nächsten Screen (View Transitions).
     kopieren 7  „Kopiert“ mit Haken – läuft automatisch, sobald
                 eine Seite etwas in die Zwischenablage legt.
     warum    8  Gesperrter Button bleibt antippbar und sagt, was
                 noch fehlt (Text in data-knopf-warum).
     schalter 10 Federnder Schalter (An/Aus, Hell/Dunkel, Ton).
   Keine Haptik, kein Liquid Glass (bewusst weggelassen).

   Neue Tools: einfach am Button angeben, z. B.
     <button data-knopf="halten">Alles löschen</button>
     <button data-knopf="laden">PDF erstellen</button>
     <button data-knopf-warum="Wähle zuerst ein Thema." disabled>Los</button>
     <button data-knopf="kein">…</button>   (Muster abschalten)
   Kopieren, Prüfen/Beitreten, Favoriten, Hell/Dunkel und Schalter
   erkennt das Skript meist von selbst. Für bestehende Seiten stehen
   die Zuordnungen unten in REGELN (Datei → Selektor → Muster).

   Allgemein: Animationen höchstens ca. 0,5 s mit Federkurve,
   „Bewegung reduzieren“ (System und Einstellungen › Aussehen)
   wird beachtet, Tippflächen werden auf mind. 44 × 44 pt erweitert.
--------------------------------------------------------- */
(function () {
  "use strict";
  if (window.BuildspaceKnopf) return;
  var D = document, W = window;

  /* ---------- Welche Seite? ---------- */
  var SKRIPT = D.currentScript;
  var BASIS = "";
  try { BASIS = new URL(".", SKRIPT && SKRIPT.src ? SKRIPT.src : location.href).href; } catch (e) {}
  var SEITE = location.href.split("#")[0].split("?")[0];
  if (BASIS && SEITE.indexOf(BASIS) === 0) SEITE = SEITE.slice(BASIS.length);
  else SEITE = SEITE.replace(/^.*\//, "");
  if (SEITE === "" || /\/$/.test(SEITE)) SEITE += "index.html";
  SEITE = decodeURIComponent(SEITE);

  /* ---------- Zuordnungen für bestehende Seiten ----------
     [Selektor, Muster, Text bei „warum“ oder Optionen]
     Optionen: taps:2 (Seite will zweimal getippt werden),
     ziel/warte (bei „wachsen“), nurText (RegExp auf den Buttontext). */
  var RAUM = [
    ['[data-a="joinNext"]', "pruefen"],
    ['[data-a="startRoom"]', "warum", "Warte, bis jemand dem Raum beigetreten ist."],
    ["#clueBtn", "warum", "Alle Hinweise sind schon aufgedeckt."]
  ];
  var KLASSENLISTE = [["#klDel", "halten"]];
  var REGELN = {
    "*": [
      ["#protect-join-login", "pruefen"],
      ["#bs-verwandt-modal .bs-v-item", "wachsen", { verwandt: true }]
    ],
    "index.html": [
      ["#look-reset", "halten"],
      ["a.folder-card:not(.is-disabled)", "wachsen", { ziel: "#content", warte: "hash" }],
      ["a.post-card-link", "seite"]
    ],
    "akte-wahrheit-1938.html": [["#teacherReset", "halten"]],
    "berufe-kompass.html": [
      ['[data-a="mres1"]', "warum", "Wähle zuerst genau drei Bereiche aus."],
      ['[data-a="mres3"]', "warum", "Beantworte zuerst alle Aussagen."]
    ],
    "blattwerk.html": [["#ex-go", "laden"]],
    "blockwerk.html": [
      ["#btn-delete", "halten", { taps: 2 }],
      ["#btn-tasks-reset", "halten"],
      ["#btn-upload, #btn-publish, #btn-google, #btn-code-new, #btn-sync, #btn-pub, #btn-pub-update, #btn-pub-stop, #btn-host", "laden"],
      ["#btn-join, #btn-code-login", "pruefen"]
    ],
    "bruch-domino-memory.html": [["#start", "warum", "Wähle mindestens zwei Darstellungen aus."]],
    "druck-werk.html": KLASSENLISTE,
    "flaechen-fuchs.html": RAUM,
    "flaechenwerkstatt.html": [["#pzClr", "halten"]],
    "foerderplan-bausteine.html": [["#bClear", "halten"]],
    "formelsammlung.html": [["#favClear", "halten"]],
    "funktionsleiter.html": [["#codebtn", "pruefen"], ["#hostB", "laden"]],
    "gehaltszettel-detektiv.html": [['[data-act="reset"]', "halten"]],
    "geoheft.html": [["#sWipe", "halten"], ["#expPng, #aLogin, #aNow", "laden"]],
    "geschenkwerk.html": [
      ['[data-act="pdf"], [data-act="sharelist"]', "warum", "Trage zuerst einen Wunsch in die Liste ein."],
      ["[data-del], #eReset", "halten"],
      ["#eStart, #wuOk, #tsStop", "laden"],
      ["#bjOk", "pruefen"]
    ],
    "gleichungs-duell.html": RAUM,
    "gleichungs-waage.html": [["#lobStart", "warum", "Warte, bis die zweite Person verbunden ist."]],
    "hallendienst/index.html": [
      ['#m-ok, #r-ok, #c-ok, #p-ok, #s-ok, #v-ok, #d-ok, #pu-an, [onclick^="App.abgleichJetzt"]', "laden"],
      ['[onclick^="App.planLoeschen"]', "halten"]
    ],
    "hallenplan.html": [["#btnExportPng, #btnExportPdf", "laden"]],
    "hitwerk.html": [['[data-act="delDeck"]', "halten"]],
    "kabine/index.html": [
      ["#anw-ok, #e-ok, #pe-ok, #m-ok, #s-ok, #im-ok, #r-ok, #aw-ok, #pu-an", "laden"],
      ["#st-ok", "wischen"],
      ["#fab", "wachsen"]
    ],
    "kanban-board.html": [['[onclick^="deleteBoardConfirm"]', "halten"]],
    "kart-krawall.html": [["#lbStart", "warum", function () { return txt("#lbHint") || "Warte, bis alle bereit sind."; }]],
    "klassen-cockpit.html": [["#lStarReset, #klDel", "halten"]],
    "klassenbuch-werk.html": KLASSENLISTE,
    "kochfaul.html": [['[onclick^="resetAll"]', "halten"], [".dcard, [data-open]", "wachsen"]],
    "kompetenz-parcours.html": [["#okp", "warum", "Ordne zuerst alle Schritte in deinen Plan ein."], ["#spok, #lok", "pruefen"]],
    "kompo7-formulierungshilfe.html": [["#clear", "halten"]],
    "kopfrechen-quiz.html": RAUM,
    "koordinaten-schiffe.html": [
      ["#btnHost", "warum", "Der Online-Modus ist hier gerade nicht verfügbar."],
      ["#btnStart", "warum", "Warte, bis dein Gegenüber verbunden ist."],
      ["#btnReady", "warum", function () { return txt("#placeWait") || "Setze zuerst alle Schiffe aufs Feld."; }]
    ],
    "kritzelei.html": [
      ["#btnCreate", "warum", "Der Online-Modus ist hier gerade nicht verfügbar."],
      ["#btnStart", "warum", "Es braucht mindestens 2 Mitspielende."]
    ],
    "kurse-projekte.html": [['[onclick^="deleteClass"], [onclick^="deleteProject"]', "halten"]],
    "lernwerk.html": [["#loginBtn, #retrySync", "laden"], ['[data-act="del"], [data-del]', "halten"]],
    "lichtlabor.html": [["#resetAll", "halten"], ["#helpBtn", "warum", "Alle Tipps sind schon aufgedeckt."], ["#sc", "pruefen"]],
    "los-werk.html": [["#zClear, #klDel", "halten"]],
    "maerkte-preise.html": [["#chkSort", "pruefen"]],
    "millionenquiz.html": [
      ["#lobbyStart", "warum", "Warte, bis mindestens eine Person beigetreten ist."],
      ["#impSave, #impPlay", "warum", "Für ein Spiel sind mindestens 5 gültige Fragen nötig."],
      ["#s-reset", "halten"]
    ],
    "mission-erde.html": [["#resetAll", "halten"]],
    "mitmach-werk.html": KLASSENLISTE,
    "praesentations-bewertung.html": [['[data-act="clearEval"], [data-act="delMyTpl"], #sReset', "halten"]],
    "prozent-rennen.html": RAUM,
    "pummelparty.html": [["#btnStart", "warum", "Es braucht mindestens 2 Spieler."]],
    "raetsel-des-tages.html": [["#btnNext", "warum", "Das nächste Rätsel gibt es erst morgen."]],
    "rechenblick.html": [["#padGo", "laden"]],
    "scanwerk.html": [
      ["#btnScan", "wachsen", { ziel: "#view-camera" }],
      ["#btnBuildPdf, #btnShare, #btnSaveTxt", "laden"],
      ["#dlgOk", "halten", { nurText: /lösch|verwerf/i }],
      ["#cropApply", "warum", "Ziehe die Ecken, bis das Dokument erkannt ist."]
    ],
    "sitzplan-studio.html": [["#bClearRoom, #bResetDay, #sDay, #sWipe", "halten"]],
    "sol-zusammenleben-schule.html": [["#resetP", "halten"]],
    "spielerunde.html": KLASSENLISTE,
    "strafenkasse/index.html": [
      ["#sync-jetzt-btn", "laden"],
      ['[onclick^="App.zahlungSpeichern"], [onclick^="App.sammelZahlungSpeichern"], [onclick^="App.schnellzahlungAusfuehren"]', "wischen"],
      ['[onclick^="App.buchungLoeschen"], [onclick^="App.spielerLoeschen"]', "halten"]
    ],
    "trigonometrie-lernpfad.html": [['[data-act="resetStudent"]', "halten"]],
    "tueren-challenge.html": [["#ownDelete", "halten"]],
    "turnier-arena.html": [["#btnStart", "warum", "Es braucht mindestens 2 Teilnehmende."]],
    "vertretungsmappe.html": [["#bDocx", "laden"], ["#tplDel", "halten"], ["#bClear", "halten", { taps: 2 }]],
    "vokabel-arena.html": [["#resetProg", "halten"]],
    "wizard-kartenspiel.html": [["#resumeDelBtn", "halten"]],
    "wizard-scoreboard.html": [['[onclick^="doReset"]', "halten"]],
    "zahlen-detektiv.html": RAUM,
    "zahlenkanone.html": [["#resetBtn, #lbClear", "halten", { taps: 2 }], ["#boxTrain", "warum", "Die Fehlerkiste ist leer – stark!"]],
    "zufalls-labor.html": [
      ['[data-act="hoststart"]', "warum", "Warte, bis die zweite Person verbunden ist."],
      ["#finbtn", "warum", function () { return txt("#finhint") || "Mach zuerst noch ein paar Versuche."; }],
      ['[data-act="mode"][data-m="host"], [data-act="mode"][data-m="guest"]', "warum", "Der Online-Modus ist hier gerade nicht verfügbar."],
      ['[data-act="reset"]', "halten"]
    ],
    "anwurf/index.html": [["[data-open]", "wachsen"]]
  };
  var REGEL_LISTE = (REGELN["*"] || []).concat(REGELN[SEITE] || []);

  /* ---------- kleine Helfer ---------- */
  function txt(sel) { var e = D.querySelector(sel); return e ? (e.textContent || "").replace(/\s+/g, " ").trim() : ""; }
  function jetzt() { return W.performance ? performance.now() : Date.now(); }
  function sichtbar(el) {
    if (!el || !el.isConnected) return false;
    var r = el.getBoundingClientRect();
    if (r.width < 1 || r.height < 1) return false;
    var cs = getComputedStyle(el);
    return cs.visibility !== "hidden" && cs.display !== "none";
  }
  function knopfText(el) { return ((el.textContent || "") + " " + (el.getAttribute("aria-label") || "")).replace(/\s+/g, " ").trim(); }
  var mq = W.matchMedia ? W.matchMedia("(prefers-reduced-motion: reduce)") : null;
  function ruhig() {
    if (mq && mq.matches) return true;
    if (D.documentElement.classList.contains("calm")) return true;
    try { var l = JSON.parse(localStorage.getItem("myhome_look") || "{}"); if (l && l.motion === false) return true; } catch (e) {}
    return false;
  }
  function ruhigKlasse() { D.documentElement.classList.toggle("bs-ruhig", ruhig()); }
  ruhigKlasse();
  if (mq && mq.addEventListener) mq.addEventListener("change", ruhigKlasse);

  /* ---------- Stil ---------- */
  var FEDER = "linear(0, 0.009, 0.035 2.1%, 0.141, 0.281 6.7%, 0.723 12.9%, 0.938 16.7%, 1.017, 1.077, 1.121, 1.149 24.3%, 1.159, 1.163, 1.161, 1.154 29.9%, 1.129 32.8%, 1.051 39.6%, 1.017 43.1%, 0.991, 0.977 51%, 0.974 53.8%, 0.975 57.1%, 0.997 69.8%, 1.003 76.9%, 1)";
  var STIL = [
    ":root{--bs-feder:cubic-bezier(.34,1.56,.64,1)}",
    "@supports (transition-timing-function: linear(0, 1)){:root{--bs-feder:" + FEDER + "}}",
    ".bs-ov{position:fixed;z-index:2147483000;box-sizing:border-box;display:flex;align-items:center;justify-content:center;gap:.4em;margin:0;overflow:hidden;pointer-events:none;white-space:nowrap;text-align:center}",
    ".bs-weg{visibility:hidden!important}",
    ".bs-spin{width:1.15em;height:1.15em;flex:0 0 auto;box-sizing:border-box;border-radius:50%;border:2.5px solid currentColor;border-right-color:transparent;animation:bs-dreh .7s linear infinite}",
    "@keyframes bs-dreh{to{transform:rotate(360deg)}}",
    ".bs-haken{display:inline-block;font-weight:700;animation:bs-plopp .45s var(--bs-feder) both}",
    "@keyframes bs-plopp{from{scale:.3;opacity:0}to{scale:1;opacity:1}}",
    ".bs-wackel{animation:bs-wackel .42s cubic-bezier(.36,.07,.19,.97) both}",
    "@keyframes bs-wackel{10%,90%{translate:-2px 0}20%,80%{translate:4px 0}30%,50%,70%{translate:-7px 0}40%,60%{translate:7px 0}}",
    ".bs-rot{box-shadow:0 0 0 3px rgba(220,38,38,.6)!important;outline:none!important}",
    ".bs-herz{animation:bs-herz .45s var(--bs-feder)}",
    "@keyframes bs-herz{0%{scale:.6}100%{scale:1}}",
    ".bs-feder{animation:bs-feder .45s var(--bs-feder)}",
    "@keyframes bs-feder{0%{scale:.88}100%{scale:1}}",
    ".bs-feder-dreh{animation:bs-feder-dreh .5s var(--bs-feder)}",
    "@keyframes bs-feder-dreh{0%{rotate:-120deg;scale:.7}100%{rotate:0deg;scale:1}}",
    ".bs-halten,.bs-wischen{-webkit-touch-callout:none;-webkit-user-select:none;user-select:none;touch-action:manipulation}",
    ".bs-fuell{position:absolute;inset:0;background:currentColor;opacity:.28;transform-origin:left center;transform:scaleX(0)}",
    "[data-bs-gesperrt]{opacity:.45!important;cursor:not-allowed!important;filter:saturate(.35)}",
    ".bs-tipp{position:relative}",
    ".bs-tipp::after{content:'';position:absolute;top:var(--bs-tv);bottom:var(--bs-tv);left:var(--bs-th);right:var(--bs-th)}",
    ".bs-info{position:fixed;z-index:2147483001;box-sizing:border-box;max-width:min(300px,calc(100vw - 24px));padding:8px 12px;border-radius:12px;font:600 13px/1.35 system-ui,-apple-system,'Segoe UI',sans-serif;background:rgba(22,26,32,.95);color:#fff;box-shadow:0 8px 24px rgba(0,0,0,.28);pointer-events:none;opacity:0;translate:0 -4px;transition:opacity .2s ease,translate .4s var(--bs-feder)}",
    ".bs-info.an{opacity:1;translate:0 0}",
    ".bs-info.fehler{background:#fdecec;color:#a4161a;border:1px solid #f3b4b4}",
    ".bs-wisch{pointer-events:auto;touch-action:none;justify-content:flex-start;padding:4px!important;cursor:grab}",
    ".bs-wisch-text{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;padding-left:2.4em;font-weight:600;pointer-events:none}",
    ".bs-wisch-knopf{position:relative;z-index:1;height:100%;min-height:34px;aspect-ratio:1/1;border-radius:999px;background:#fff;color:#1b2f4a;display:flex;align-items:center;justify-content:center;font:700 20px/1 system-ui,sans-serif;box-shadow:0 2px 8px rgba(0,0,0,.25)}",
    "::view-transition-group(bs-wachsen){animation-duration:.45s;animation-timing-function:cubic-bezier(.3,1.2,.5,1)}",
    "::view-transition-old(bs-wachsen),::view-transition-new(bs-wachsen){height:100%;object-fit:cover;animation-duration:.3s}",
    "::view-transition-old(root),::view-transition-new(root){animation-duration:.28s}",
    ".bs-vt #content.view-in{animation:none!important}",
    ".bs-ruhig .bs-wackel,.bs-ruhig .bs-herz,.bs-ruhig .bs-feder,.bs-ruhig .bs-feder-dreh,.bs-ruhig .bs-haken{animation:none!important}",
    ".bs-ruhig .bs-spin{animation:none;border-right-color:currentColor;opacity:.55}",
    ".bs-ruhig .bs-info{transition:opacity .15s linear;translate:none}"
  ].join("\n");
  if (!ruhig()) STIL += "\n@view-transition{navigation:auto}";
  (function stil() {
    var s = D.createElement("style");
    s.id = "bs-knopf-css";
    s.textContent = STIL;
    (D.head || D.documentElement).appendChild(s);
  })();

  /* ---------- Als App vom Homescreen: nur das Tool selbst ----------
     Wurde genau diese Seite zum Home-Bildschirm hinzugefügt, entfallen die
     Website-Extras (Zurück, QR-Aushang, Freigeben, Bewertung, „Passt dazu“).
     Wer die ganze buildspace-Startseite als App hat, behält sie, weil er sonst
     nicht mehr zurückkäme. */
  (function alsApp() {
    var app = window.navigator.standalone === true ||
      (window.matchMedia && (matchMedia("(display-mode: standalone)").matches || matchMedia("(display-mode: fullscreen)").matches && window.navigator.maxTouchPoints > 0));
    if (!app) return;
    var start = null;
    try {
      start = sessionStorage.getItem("bs_app_start");
      if (start === null) {
        start = D.referrer ? "" : location.pathname;
        sessionStorage.setItem("bs_app_start", start);
      }
    } catch (e) { start = D.referrer ? "" : location.pathname; }
    if (start !== location.pathname || /(^|\/)(index\.html)?$/.test(start)) return;
    var s = D.createElement("style");
    s.id = "bs-app-css";
    s.textContent = "#protect-back-link,#protect-poster-btn,#protect-share-btn,.protect-feedback-widget,#protect-install-banner,#protect-ui-handle,#bs-verwandt-btn,#bs-verwandt-tab{display:none!important}";
    (D.head || D.documentElement).appendChild(s);
  })();

  /* ---------- Welcher Button bekommt welches Muster? ---------- */
  var NAMEN = { laden: "laden", halten: "halten", wischen: "wischen", pruefen: "pruefen", herz: "herz", wachsen: "wachsen", kopieren: "kopieren", warum: "warum", schalter: "schalter", kein: "kein" };
  var PRUEF_TEXT = /^[\s✓✔🔍]*(prüfen|überprüfen|kontrollieren|antwort abgeben|antwort prüfen|lösung prüfen|beitreten|code prüfen)[\s✓✔!]*$/i;
  var THEMA_ID = /^(themeBtn|theme-btn|bTheme|themeToggle|tglTheme|btnTheme)$/;
  var TON_TEXT = /^(🔊|🔇|🔈)?\s*(ton|sound)(\s*(an|aus))?$/i;
  var KANDIDAT = "button, a, [role=button], [role=switch], input[type=checkbox], [data-knopf], [data-knopf-warum]";

  function regelFuer(el) {
    if (!el || el.nodeType !== 1) return null;
    var dk = el.getAttribute("data-knopf");
    if (dk && NAMEN[dk]) return dk === "kein" ? null : { typ: NAMEN[dk], opt: {} };
    if (el.hasAttribute("data-knopf-warum")) return { typ: "warum", warum: el.getAttribute("data-knopf-warum"), opt: {} };
    for (var i = 0; i < REGEL_LISTE.length; i++) {
      var r = REGEL_LISTE[i];
      var ok = false;
      try { ok = el.matches(r[0]); } catch (e) {}
      if (!ok) continue;
      var opt = r[2] && typeof r[2] === "object" && !(r[2] instanceof RegExp) ? r[2] : {};
      if (opt.nurText && !opt.nurText.test(knopfText(el))) continue;
      return { typ: r[1], warum: r[1] === "warum" ? r[2] : null, opt: opt };
    }
    return generisch(el);
  }
  function generisch(el) {
    var r = erkenne(el);
    if (r) r.generisch = true;
    return r;
  }
  function erkenne(el) {
    var tag = el.tagName;
    if (tag === "INPUT") return istSchalter(el) ? { typ: "schalter", opt: {} } : null;
    if (tag !== "BUTTON" && el.getAttribute("role") !== "button") return null;
    if (el.getAttribute("role") === "tab" || el.hasAttribute("data-tab")) return null;
    var t = knopfText(el);
    if (el.matches("[data-fav], [data-unfav], [data-act='fav'], #favBtn")) return { typ: "herz", opt: {} };
    if (THEMA_ID.test(el.id || "") || el.matches("[data-act='theme'], [onclick*='themeWechseln']") ||
        (/hell|dunkel/i.test(el.getAttribute("aria-label") || el.title || "") && t.length < 40)) return { typ: "schalter", opt: { thema: true } };
    if (TON_TEXT.test((el.textContent || "").trim())) return { typ: "schalter", opt: {} };
    if (PRUEF_TEXT.test((el.textContent || "").trim())) return { typ: "pruefen", opt: { beitreten: /beitreten/i.test(t) } };
    return null;
  }
  function istSchalter(inp) {
    if (inp.type !== "checkbox") return false;
    if (inp.getAttribute("role") === "switch") return true;
    var e = inp, n = 0;
    while (e && n < 3) {
      var c = (typeof e.className === "string" ? e.className : "") + " " + (e.nextElementSibling && typeof e.nextElementSibling.className === "string" ? e.nextElementSibling.className : "");
      if (/(^|[\s_-])(switch|toggle|schalter|sw|slider|tgl|knob)([\s_-]|$)/i.test(c)) return true;
      e = e.parentElement; n++;
    }
    return false;
  }
  /* Treffer aus REGELN/data-knopf werden gemerkt; die automatische
     Erkennung läuft jedes Mal neu, weil Seiten Buttontexte ändern. */
  function typVon(el) {
    var c = el.__bsRegel;
    if (c && c.fest && !(c.opt && c.opt.nurText)) return c;
    var r = regelFuer(el);
    if (r && !r.generisch) { r.fest = true; el.__bsRegel = r; }
    return r;
  }
  /* Vom angetippten Element nach oben zum passenden Button */
  function finde(start, typ) {
    var e = start && start.nodeType === 1 ? start : start && start.parentElement;
    for (var n = 0; e && n < 8; n++, e = e.parentElement) {
      if (!e.matches || !e.matches(KANDIDAT)) continue;
      var r = typVon(e);
      if (r && (!typ || r.typ === typ)) return { el: e, r: r };
      if (r) return null;
    }
    return null;
  }

  /* ---------- Überlagerung (für Ladekreis, Kopiert, Wischen, Halten) ---------- */
  var LOOK = ["backgroundColor", "backgroundImage", "backgroundSize", "backgroundPosition", "borderTopLeftRadius", "borderTopRightRadius",
    "borderBottomLeftRadius", "borderBottomRightRadius", "borderTopWidth", "borderRightWidth", "borderBottomWidth", "borderLeftWidth",
    "borderTopStyle", "borderRightStyle", "borderBottomStyle", "borderLeftStyle", "borderTopColor", "borderRightColor", "borderBottomColor",
    "borderLeftColor", "boxShadow", "color", "fontFamily", "fontSize", "fontWeight", "letterSpacing", "paddingLeft", "paddingRight",
    "backdropFilter", "webkitBackdropFilter"];
  function ueberlagern(el, kl, voll) {
    var o = D.createElement("div");
    o.className = "bs-ov " + (kl || "");
    o.setAttribute("aria-hidden", "true");
    var cs = getComputedStyle(el);
    if (voll) LOOK.forEach(function (p) { try { if (cs[p]) o.style[p] = cs[p]; } catch (e) {} });
    else {
      o.style.color = cs.color;
      ["borderTopLeftRadius", "borderTopRightRadius", "borderBottomLeftRadius", "borderBottomRightRadius"].forEach(function (p) { o.style[p] = cs[p]; });
    }
    /* durchsichtiger Button (z. B. Glas): leicht hinterlegen, damit Text lesbar bleibt */
    if (voll && /rgba\(0, 0, 0, 0\)|transparent/.test(cs.backgroundColor) && cs.backgroundImage === "none") {
      o.style.backgroundColor = "rgba(127,127,127,.18)";
    }
    D.body.appendChild(o);
    setze(el, o);
    return o;
  }
  function setze(el, o) {
    var r = el.getBoundingClientRect();
    o.style.left = r.left + "px"; o.style.top = r.top + "px";
    o.style.width = r.width + "px"; o.style.height = r.height + "px";
    return r;
  }
  /* folgt dem Button beim Scrollen, solange die Überlagerung lebt */
  function folge(el, o, weg) {
    (function f() {
      if (!o.isConnected) return;
      if (!el.isConnected) { weg(); return; }
      setze(el, o);
      requestAnimationFrame(f);
    })();
  }

  /* ---------- Hinweis-Blase (unter dem Button) ---------- */
  var blasen = new WeakMap();
  function hinweis(el, text, art, dauer) {
    if (!text || !el || !el.isConnected) return;
    var alt = blasen.get(el);
    if (alt) { alt.remove(); }
    var b = D.createElement("div");
    b.className = "bs-info" + (art === "fehler" ? " fehler" : "");
    b.setAttribute("role", "status");
    b.setAttribute("aria-live", "polite");
    b.textContent = text;
    D.body.appendChild(b);
    blasen.set(el, b);
    var r = el.getBoundingClientRect(), bw = b.offsetWidth, bh = b.offsetHeight;
    var x = Math.max(12, Math.min(innerWidth - bw - 12, r.left + r.width / 2 - bw / 2));
    var y = r.bottom + 8;
    if (y + bh > innerHeight - 8) y = r.top - bh - 8;
    b.style.left = x + "px"; b.style.top = Math.max(8, y) + "px";
    requestAnimationFrame(function () { b.classList.add("an"); });
    setTimeout(function () {
      b.classList.remove("an");
      setTimeout(function () { b.remove(); if (blasen.get(el) === b) blasen.delete(el); }, 260);
    }, dauer || 2600);
  }

  /* ---------- Tippfläche mind. 44 × 44 pt ---------- */
  function tippflaeche(el) {
    if (el.__bsTipp || el.tagName === "INPUT") return;
    el.__bsTipp = true;
    requestAnimationFrame(function () {
      if (!el.isConnected) return;
      var r = el.getBoundingClientRect();
      if (!r.width || (r.width >= 44 && r.height >= 44)) return;
      var cs = getComputedStyle(el);
      if (cs.position !== "static") return;
      if (getComputedStyle(el, "::after").content !== "none") return;
      el.style.setProperty("--bs-tv", Math.min(0, (r.height - 44) / 2) + "px");
      el.style.setProperty("--bs-th", Math.min(0, (r.width - 44) / 2) + "px");
      el.classList.add("bs-tipp");
    });
  }

  /* ---------- Freigabe für eigene, nachgespielte Klicks ---------- */
  var erlaubt = new Set();
  function ausloesen(el, opt) {
    opt = opt || {};
    erlaubt.add(el);
    var oc = W.confirm;
    if (opt.bestaetigen) W.confirm = function () { return true; };
    try {
      el.click();
      if (opt.taps === 2 && el.isConnected) el.click();
    } finally {
      erlaubt.delete(el);
      if (opt.bestaetigen) setTimeout(function () { W.confirm = oc; }, 700);
    }
  }
  /* öffnet die Seite danach doch noch ein eigenes Ja/Nein-Fenster,
     wird es bestätigt – das Halten war schon die Bestätigung */
  var JA = /^\s*(ja[,!.]?\s*)?(alles\s+|alle\s+daten\s+|endgültig\s+|wirklich\s+)?(löschen|zurücksetzen|leeren|entfernen|verwerfen)\s*[!.]?\s*$|^\s*ja[!.]?\s*$/i;
  var FENSTER = "dialog[open], [role=dialog], [role=alertdialog], .modal, .dlg, .overlay, .sheet, .confirm, [class*='dialog'], [class*='modal'], [class*='confirm']";
  function dialogBestaetigen(ausser) {
    var bis = jetzt() + 900, mo = null, fertig = false;
    function suche() {
      if (fertig) return;
      var kn = D.querySelectorAll("button");
      for (var i = kn.length - 1; i >= 0; i--) {
        var b = kn[i];
        if (b === ausser || !JA.test(b.textContent || "") || !b.closest(FENSTER) || !sichtbar(b)) continue;
        fertig = true; if (mo) mo.disconnect();
        ausloesen(b, { bestaetigen: true });
        return;
      }
      if (jetzt() > bis && mo) { mo.disconnect(); fertig = true; }
    }
    setTimeout(suche, 0);
    mo = new MutationObserver(suche);
    mo.observe(D.body, { childList: true, subtree: true, attributes: true, attributeFilter: ["open", "class", "hidden", "style"] });
    setTimeout(function () { if (!fertig) { fertig = true; mo.disconnect(); } }, 950);
  }

  /* =========================================================
     1  Ladekreis → Haken
     ========================================================= */
  var offen = new Set(), ladeFenster = 0;
  var KANAL = /\/(Listen|Write)\/channel|\/channel\?|longpoll|\/socket/i;
  function merkeAnfrage(url, fertig) {
    if (jetzt() > ladeFenster || KANAL.test(String(url))) return;
    var tok = {};
    offen.add(tok);
    var aus = function () { offen.delete(tok); };
    fertig(aus);
    setTimeout(aus, 8000);
  }
  if (W.fetch) {
    var _fetch = W.fetch;
    W.fetch = function (inp) {
      var p = _fetch.apply(this, arguments);
      try { merkeAnfrage(inp && inp.url || inp, function (aus) { p.then(aus, aus); }); } catch (e) {}
      return p;
    };
  }
  if (W.XMLHttpRequest) {
    var XP = XMLHttpRequest.prototype, _open = XP.open, _send = XP.send;
    XP.open = function (m, u) { this.__bsUrl = u; return _open.apply(this, arguments); };
    XP.send = function () {
      var x = this;
      try { merkeAnfrage(x.__bsUrl, function (aus) { x.addEventListener("loadend", aus); }); } catch (e) {}
      return _send.apply(this, arguments);
    };
  }
  var FEHLER_TEXT = /fehler|fehlgeschlagen|nicht möglich|nicht gespeichert|offline|keine verbindung|abgelehnt|ungültig|failed|error/i;
  var laufend = new WeakMap();
  function laden(el) {
    if (laufend.has(el)) return;
    var r = el.getBoundingClientRect();
    if (!r.width) return;
    var st = { t0: jetzt(), still: jetzt(), fehler: false };
    laufend.set(el, st);
    ladeFenster = jetzt() + 2000;
    var o = ueberlagern(el, "bs-laden", true);
    o.style.pointerEvents = "auto";
    o.addEventListener("click", function (e) { e.preventDefault(); e.stopPropagation(); });
    o.innerHTML = '<span class="bs-spin"></span>';
    el.classList.add("bs-weg");
    el.setAttribute("aria-busy", "true");
    var mo = new MutationObserver(function (ms) {
      for (var i = 0; i < ms.length; i++) {
        var t = ms[i].target, e = t.nodeType === 1 ? t : t.parentElement;
        if (!e || (e.closest && e.closest(".bs-ov, .bs-info")) || e === el) continue;
        st.still = jetzt();
        var neu = ms[i].addedNodes;
        for (var k = 0; neu && k < neu.length; k++) {
          var s = (neu[k].textContent || "");
          if (s.length < 200 && FEHLER_TEXT.test(s)) st.fehler = true;
        }
        if (ms[i].type === "characterData" && (t.data || "").length < 200 && FEHLER_TEXT.test(t.data || "")) st.fehler = true;
      }
    });
    mo.observe(D.body, { subtree: true, childList: true, characterData: true, attributes: true, attributeFilter: ["class", "hidden", "open"] });
    var ende = function (ok) {
      mo.disconnect();
      if (ok && el.isConnected && sichtbarOhneWeg(el)) {
        o.innerHTML = '<span class="bs-haken">✓</span>';
        setTimeout(aufraeumen, 700);
      } else aufraeumen();
    };
    function aufraeumen() {
      o.remove();
      el.classList.remove("bs-weg");
      el.removeAttribute("aria-busy");
      laufend.delete(el);
    }
    (function f() {
      if (!o.isConnected) return;
      if (!el.isConnected) { ende(false); return; }
      var rr = setze(el, o), t = jetzt() - st.t0;
      if (!rr.width) { ende(false); return; }
      if (t > 10000) { ende(!st.fehler); return; }
      if (t > 480 && jetzt() - st.still > 320 && offen.size === 0) { ende(!st.fehler); return; }
      requestAnimationFrame(f);
    })();
  }
  function sichtbarOhneWeg(el) {
    var r = el.getBoundingClientRect();
    if (!r.width || !r.height) return false;
    return getComputedStyle(el).display !== "none";
  }

  /* =========================================================
     2  Halten zum Bestätigen
     ========================================================= */
  var DAUER_HALTEN = 1000, halten = null;
  function verb(el) {
    var t = knopfText(el).toLowerCase();
    if (/zurücksetz|reset/.test(t)) return "zurückzusetzen";
    if (/leer/.test(t)) return "zu leeren";
    if (/verwerf/.test(t)) return "zu verwerfen";
    if (/entfern/.test(t)) return "zu entfernen";
    return "zu löschen";
  }
  function haltenStart(el, r, ev) {
    haltenAbbruch(true);
    var o = ueberlagern(el, "bs-halten-ov", false);
    o.innerHTML = '<span class="bs-fuell"></span>';
    var fuell = o.firstChild;
    var h = { el: el, r: r, o: o, t0: jetzt(), id: ev.pointerId };
    h.timer = setTimeout(function () {
      if (halten !== h) return;
      halten = null;
      o.remove();
      ausloesen(el, { bestaetigen: true, taps: r.opt.taps });
      dialogBestaetigen(el);
    }, DAUER_HALTEN);
    halten = h;
    folge(el, o, function () { haltenAbbruch(true); });
    requestAnimationFrame(function () {
      fuell.style.transition = "transform " + DAUER_HALTEN + "ms linear";
      fuell.style.transform = "scaleX(1)";
    });
  }
  function haltenAbbruch(still) {
    var h = halten;
    if (!h) return;
    halten = null;
    clearTimeout(h.timer);
    h.o.remove();
    if (!still) hinweis(h.el, "Gedrückt halten, um " + verb(h.el), "info", 1800);
  }

  /* =========================================================
     3  Wischen zum Bestätigen
     ========================================================= */
  function wischen(el) {
    if (el.__bsWisch && el.__bsWisch.isConnected) return;
    var o = ueberlagern(el, "bs-wisch", true);
    el.__bsWisch = o;
    el.classList.add("bs-weg");
    o.innerHTML = '<span class="bs-wisch-text">Zum Buchen wischen</span><span class="bs-wisch-knopf">›</span>';
    o.setAttribute("aria-hidden", "false");
    var knopf = o.lastChild, text = o.firstChild, x0 = null, dx = 0, max = 1, zu = null;
    function schliessen() {
      clearTimeout(zu);
      o.remove();
      el.classList.remove("bs-weg");
      el.__bsWisch = null;
      D.removeEventListener("pointerdown", aussen, true);
    }
    function aussen(e) { if (!o.contains(e.target)) schliessen(); }
    function warte() { clearTimeout(zu); zu = setTimeout(schliessen, 6000); }
    warte();
    setTimeout(function () { D.addEventListener("pointerdown", aussen, true); }, 0);
    folge(el, o, schliessen);
    o.addEventListener("pointerdown", function (e) {
      e.preventDefault(); e.stopPropagation();
      x0 = e.clientX - dx; max = Math.max(1, o.clientWidth - knopf.offsetWidth - 8);
      knopf.style.transition = "none";
      try { o.setPointerCapture(e.pointerId); } catch (err) {}
      clearTimeout(zu);
    });
    o.addEventListener("pointermove", function (e) {
      if (x0 === null) return;
      dx = Math.max(0, Math.min(max, e.clientX - x0));
      knopf.style.transform = "translateX(" + dx + "px)";
      text.style.opacity = String(1 - dx / max);
    });
    function los() {
      if (x0 === null) return;
      x0 = null;
      if (dx >= max * 0.85) {
        knopf.style.transition = "transform .2s ease-out";
        knopf.style.transform = "translateX(" + max + "px)";
        text.style.opacity = "0";
        setTimeout(function () {
          o.innerHTML = '<span class="bs-haken">✓</span>';
          o.style.justifyContent = "center";
          ausloesen(el, {});
          setTimeout(schliessen, 650);
        }, 160);
      } else {
        dx = 0;
        knopf.style.transition = ruhig() ? "none" : "transform .45s var(--bs-feder)";
        knopf.style.transform = "translateX(0)";
        text.style.opacity = "1";
        warte();
      }
    }
    o.addEventListener("pointerup", los);
    o.addEventListener("pointercancel", los);
    o.addEventListener("click", function (e) { e.preventDefault(); e.stopPropagation(); });
  }

  /* =========================================================
     4  Wackeln bei Fehler
     ========================================================= */
  var NEIN = /(falsch|leider|nicht ganz|nicht richtig|stimmt (noch |so )?nicht|ungültig|nicht gültig|nicht gefunden|gibt es nicht|existiert nicht|unbekannt|nicht erreichbar|daneben|passt (noch )?nicht|noch nicht (ganz )?richtig|(probier|versuch)[a-z']*\s+(es\s+)?(noch ?mal|erneut)|fehler)/i;
  var JA_OK = /(richtig|korrekt|genau so|super|stark|perfekt|bravo|geschafft|klasse|toll|verbunden|beigetreten|willkommen)/i;
  var KL_NEIN = /(^|[\s_-])(wrong|bad|err|error|false|incorrect|falsch|nope|fail|failed|invalid|shake|no)([\s_-]|$)/i;
  var KL_JA = /(^|[\s_-])(ok|right|good|correct|richtig|success|win|done)([\s_-]|$)/i;
  function pruefen(el, r) {
    var dauer = r.opt && r.opt.beitreten || /beitreten|anmelden|weiter|login/i.test(knopfText(el)) ? 8000 : 1500;
    var bis = jetzt() + dauer, fertig = false;
    var mo = new MutationObserver(function (ms) {
      if (fertig) return;
      var neg = null, pos = false;
      for (var i = 0; i < ms.length; i++) {
        var m = ms[i], t = m.target, e = t.nodeType === 1 ? t : t.parentElement;
        if (!e || (e.closest && e.closest(".bs-ov, .bs-info, #tour-root, [class*='tour']"))) continue;
        var kand = [];
        if (m.type === "childList") for (var k = 0; k < m.addedNodes.length; k++) { var a = m.addedNodes[k]; kand.push(a.nodeType === 1 ? a : a.parentElement); }
        else kand.push(e);
        for (var j = 0; j < kand.length; j++) {
          var c = kand[j];
          if (!c || c === el || c.closest && c.closest("h1,h2,h3,legend,label,.q,.question,.frage")) continue;
          var s = (c.textContent || "").replace(/\s+/g, " ").trim();
          var kl = typeof c.className === "string" ? c.className : "";
          if (s && s.length <= 160 && (!c.childElementCount || c.childElementCount <= 4)) {
            if (NEIN.test(s)) { neg = neg || { el: c, text: s }; }
            else if (JA_OK.test(s)) pos = true;
          }
          if (m.type === "attributes" && kl) {
            if (KL_NEIN.test(kl) && !/disabled/.test(kl)) neg = neg || { el: c, text: "" };
            else if (KL_JA.test(kl)) pos = true;
          }
        }
      }
      if (neg) { stop(); wackeln(el, neg); }
      else if (pos && dauer < 3000) stop();
      else if (jetzt() > bis) stop();
    });
    function stop() { fertig = true; mo.disconnect(); }
    mo.observe(D.body, { subtree: true, childList: true, characterData: true, attributes: true, attributeFilter: ["class", "aria-invalid"] });
    setTimeout(stop, dauer + 50);
  }
  function wackeln(el, neg) {
    if (!el.isConnected) return;
    el.classList.remove("bs-wackel", "bs-rot");
    void el.offsetWidth;
    if (!ruhig()) el.classList.add("bs-wackel");
    el.classList.add("bs-rot");
    setTimeout(function () { el.classList.remove("bs-wackel"); }, 450);
    setTimeout(function () { el.classList.remove("bs-rot"); }, 1100);
    /* Meldung darunter – nur, wenn die Seite sie nicht schon direkt daneben zeigt */
    var text = neg && neg.text;
    if (!text) return;
    var nah = false;
    if (neg.el && sichtbar(neg.el)) {
      var a = el.getBoundingClientRect(), b = neg.el.getBoundingClientRect();
      nah = Math.abs((b.top + b.bottom) / 2 - (a.top + a.bottom) / 2) < 140 && b.right > a.left - 200 && b.left < a.right + 200;
    }
    /* Gestapelte Brüche, Hochzahlen und Bilder lassen sich nicht als reiner Text zeigen
       („3/4“ würde zu „34“): dann statt der Blase die echte Rückmeldung ins Bild holen. */
    if (!nah && neg.el && neg.el.querySelector && neg.el.querySelector(".fr,.frac,.fraction,.bruch,.br,[class*='frac'],[class*='bruch'],sup,sub,math,svg,table")) {
      if (sichtbar(neg.el)) neg.el.scrollIntoView({ block: "nearest", behavior: ruhig() ? "auto" : "smooth" });
      return;
    }
    if (!nah) hinweis(el, text.length > 110 ? text.slice(0, 107) + " …" : text, "fehler", 2800);
  }

  /* =========================================================
     5  Herz-Pop
     ========================================================= */
  function herz(el) {
    var sel = null;
    for (var i = 0; i < el.attributes.length; i++) {
      var a = el.attributes[i];
      if (/^data-/.test(a.name)) { sel = (sel || "") + "[" + a.name + '="' + String(a.value).replace(/["\\]/g, "\\$&") + '"]'; }
    }
    if (!sel && el.id) sel = "#" + CSS.escape(el.id);
    requestAnimationFrame(function () {
      requestAnimationFrame(function () {
        var z = el.isConnected ? el : null;
        if (!z && sel) { try { z = D.querySelector(sel); } catch (e) {} }
        if (!z || ruhig()) return;
        z.classList.remove("bs-herz"); void z.offsetWidth; z.classList.add("bs-herz");
        setTimeout(function () { z.classList.remove("bs-herz"); }, 500);
      });
    });
  }

  /* =========================================================
     6  Wächst in den nächsten Screen
     ========================================================= */
  var KAND_SCREEN = "dialog, [role=dialog], .modal, .sheet, .overlay, .ov, .dlg, .view, .screen, [class*='modal'], [class*='sheet'], [class*='overlay'], [id^='view'], [id*='screen'], #bs-verwandt-modal *";
  function sichtbareSet() {
    var s = new Set();
    D.querySelectorAll(KAND_SCREEN).forEach(function (e) { if (sichtbar(e)) s.add(e); });
    return s;
  }
  function wachsen(el, r) {
    var vor = sichtbareSet(), ziel = null, opt = r.opt || {};
    el.style.viewTransitionName = "bs-wachsen";
    D.documentElement.classList.add("bs-vt");
    var vt;
    try {
      vt = D.startViewTransition(function () {
        el.style.viewTransitionName = "";
        var warte = opt.warte === "hash" ? new Promise(function (res) {
          var t = setTimeout(res, 500);
          W.addEventListener("hashchange", function () { clearTimeout(t); setTimeout(res, 0); }, { once: true });
        }) : Promise.resolve();
        ausloesen(el, {});
        return warte.then(function () { return findeZiel(opt.ziel, vor, 600); }).then(function (z) {
          if (z) { ziel = z; z.style.viewTransitionName = "bs-wachsen"; }
        });
      });
    } catch (e) {
      el.style.viewTransitionName = "";
      D.documentElement.classList.remove("bs-vt");
      ausloesen(el, {});
      return;
    }
    vt.finished.finally(function () {
      if (ziel) ziel.style.viewTransitionName = "";
      el.style.viewTransitionName = "";
      D.documentElement.classList.remove("bs-vt");
    });
  }
  function findeZiel(sel, vor, max) {
    return new Promise(function (res) {
      var t0 = jetzt();
      (function f() {
        var z = null;
        if (sel) { var e = D.querySelector(sel); if (sichtbar(e)) z = e; }
        else {
          var best = 0;
          D.querySelectorAll(KAND_SCREEN).forEach(function (e) {
            if (vor.has(e) || !sichtbar(e)) return;
            var q = e.getBoundingClientRect(), fl = q.width * q.height;
            if (fl > best) { best = fl; z = e; }
          });
          if (z && best < innerWidth * innerHeight * 0.12) z = null;
        }
        if (z || jetzt() - t0 > max) return res(z);
        setTimeout(f, 30);   /* kein requestAnimationFrame: während des Übergangs ruht das Zeichnen */
      })();
    });
  }
  /* Karte auf der Startseite → Tool-Seite (Übergang zwischen Seiten) */
  function seiteWachsen(link) {
    if (ruhig()) return;
    var karte = link.closest(".post-card") || link;
    karte.style.viewTransitionName = "bs-wachsen";
    try { sessionStorage.setItem("bs-wachsen", String(Date.now())); } catch (e) {}
  }
  W.addEventListener("pageshow", function () {
    D.querySelectorAll(".post-card").forEach(function (k) { if (k.style.viewTransitionName) k.style.viewTransitionName = ""; });
  });
  W.addEventListener("pagereveal", function (e) {
    if (!e.viewTransition) return;
    var t = 0;
    try { t = +sessionStorage.getItem("bs-wachsen") || 0; sessionStorage.removeItem("bs-wachsen"); } catch (err) {}
    if (ruhig()) { e.viewTransition.skipTransition(); return; }
    if (Date.now() - t < 4000 && D.body) {
      D.body.style.viewTransitionName = "bs-wachsen";
      e.viewTransition.finished.finally(function () { D.body.style.viewTransitionName = ""; });
    }
  });

  /* =========================================================
     7  „Kopiert“
     ========================================================= */
  var letzter = null, letzteZeit = 0;
  function kopiert() {
    var el = letzter;
    if (!el || jetzt() - letzteZeit > 4000 || !el.isConnected || el.__bsKop || laufend.has(el)) return;
    if (el.getAttribute("data-knopf") === "kein" || el.closest(".bs-ov")) return;
    var rr = el.getBoundingClientRect();
    if (!rr.width) return;
    var o = ueberlagern(el, "bs-kopiert", true);
    o.innerHTML = rr.width < 80 ? '<span class="bs-haken">✓</span>' : '<span class="bs-haken">✓</span><span>Kopiert</span>';
    el.__bsKop = o;
    el.classList.add("bs-weg");
    folge(el, o, weg);
    var t = setTimeout(weg, 1600);
    function weg() { clearTimeout(t); o.remove(); el.classList.remove("bs-weg"); el.__bsKop = null; }
  }
  try {
    var cb = navigator.clipboard;
    if (cb) {
      ["writeText", "write"].forEach(function (fn) {
        if (typeof cb[fn] !== "function") return;
        var orig = cb[fn].bind(cb);
        cb[fn] = function () { var p = orig.apply(null, arguments); try { p.then(kopiert, function () {}); } catch (e) {} return p; };
      });
    }
  } catch (e) {}
  var _exec = D.execCommand;
  D.execCommand = function (cmd) {
    var ok = _exec.apply(D, arguments);
    try { if (ok && String(cmd).toLowerCase() === "copy") setTimeout(kopiert, 0); } catch (e) {}
    return ok;
  };

  /* =========================================================
     8  Grauer Button sagt, warum
     ========================================================= */
  var DIS = Object.getOwnPropertyDescriptor(HTMLButtonElement.prototype, "disabled");
  function sperrbar(el, r) {
    if (el.__bsSperre || el.tagName !== "BUTTON") return;
    el.__bsSperre = { r: r, zu: el.hasAttribute("disabled") };
    var s = el.__bsSperre;
    Object.defineProperty(el, "disabled", {
      configurable: true,
      get: function () { return s.zu; },
      set: function (v) { s.zu = !!v; anwenden(el); }
    });
    anwenden(el);
  }
  function anwenden(el) {
    var s = el.__bsSperre;
    if (el.hasAttribute("disabled")) { DIS.set.call(el, false); }
    if (s.zu) { el.setAttribute("data-bs-gesperrt", ""); el.setAttribute("aria-disabled", "true"); }
    else { el.removeAttribute("data-bs-gesperrt"); el.removeAttribute("aria-disabled"); }
  }
  function grund(el) {
    var s = el.__bsSperre, w = s && s.r.warum;
    try { if (typeof w === "function") w = w(el); } catch (e) { w = ""; }
    return w || el.getAttribute("data-knopf-warum") || el.title || "Das geht gerade noch nicht.";
  }

  /* =========================================================
     10  Federnder Schalter
     ========================================================= */
  function federn(el, r) {
    if (ruhig()) return;
    var ziel = el;
    if (el.tagName === "INPUT") ziel = el.closest("label") || el.nextElementSibling || el.parentElement;
    if (!ziel) return;
    var icon = r && r.opt && r.opt.thema ? el.querySelector("svg, img") : null;
    var z = icon || ziel, kl = icon ? "bs-feder-dreh" : "bs-feder";
    requestAnimationFrame(function () {
      var n = icon ? (el.querySelector("svg, img") || z) : z;
      n.classList.remove(kl); void n.offsetWidth; n.classList.add(kl);
      setTimeout(function () { n.classList.remove(kl); }, 520);
    });
  }

  /* =========================================================
     Ereignisse (alles in der Einfangphase, vor den Seiten-Skripten)
     ========================================================= */
  function blocken(e) { e.preventDefault(); e.stopImmediatePropagation(); }

  W.addEventListener("pointerdown", function (e) {
    var b = e.target.closest && e.target.closest("button, a, [role=button], .btn");
    if (b) { letzter = b; letzteZeit = jetzt(); }
    if (e.button !== 0) return;
    var f = finde(e.target, "halten");
    if (f && !f.el.__bsSperre) haltenStart(f.el, f.r, e);
  }, true);
  W.addEventListener("pointerup", function (e) { if (halten && halten.id === e.pointerId) haltenAbbruch(false); }, true);
  W.addEventListener("pointercancel", function () { haltenAbbruch(true); }, true);
  W.addEventListener("scroll", function () { if (halten) haltenAbbruch(true); }, true);
  W.addEventListener("contextmenu", function (e) { if (finde(e.target, "halten") || finde(e.target, "wischen")) e.preventDefault(); }, true);

  W.addEventListener("click", function (e) {
    var b = e.target.closest && e.target.closest("button, a, [role=button], .btn");
    if (b) { letzter = b; letzteZeit = jetzt(); }
    var f = finde(e.target);
    if (!f) return;
    var el = f.el, r = f.r;
    if (erlaubt.has(el)) return;
    if (el.__bsSperre && el.__bsSperre.zu) { blocken(e); hinweis(el, grund(el), "info", 2600); return; }
    switch (r.typ) {
      case "laden":
        if (laufend.has(el)) { blocken(e); return; }
        laden(el);
        return;
      case "halten":
        blocken(e);
        if (e.detail === 0) {          /* Tastatur: klassisch nachfragen */
          if (W.confirm(knopfText(el) + " – wirklich?")) { ausloesen(el, { bestaetigen: true, taps: r.opt.taps }); dialogBestaetigen(el); }
        }
        return;
      case "wischen":
        blocken(e);
        if (e.detail === 0) { if (W.confirm("Wirklich buchen?")) ausloesen(el, {}); }
        else wischen(el);
        return;
      case "pruefen":
        pruefen(el, r);
        return;
      case "herz":
        herz(el);
        return;
      case "schalter":
        if (el.tagName !== "INPUT") federn(el, r);
        return;
      case "wachsen":
        if (ruhig() || !D.startViewTransition || e.defaultPrevented) return;
        if (r.opt.verwandt && !verwandtIntern(el)) return;
        blocken(e);
        wachsen(el, r);
        return;
      case "seite":
        if (!e.metaKey && !e.ctrlKey && !e.shiftKey && el.target !== "_blank") seiteWachsen(el);
        return;
    }
  }, true);
  W.addEventListener("change", function (e) {
    var t = e.target;
    if (!t || t.tagName !== "INPUT") return;
    var r = typVon(t);
    if (r && r.typ === "schalter") federn(t, r);
  }, true);
  function verwandtIntern(el) {
    try {
      var l = W.BuildspaceVerwandt && W.BuildspaceVerwandt.list && W.BuildspaceVerwandt.list();
      var p = l && l[Number(el.getAttribute("data-i"))];
      var u = p && (p.url || (p.p && p.p.url));
      return !!u && !/^https?:/i.test(u);
    } catch (e) { return false; }
  }

  /* ---------- Buttons einrichten (beim Laden und bei jedem Neu-Zeichnen) ---------- */
  function einrichten(wurzel) {
    wurzel = wurzel || D;
    var liste = Array.prototype.slice.call(wurzel.querySelectorAll(KANDIDAT));
    if (wurzel.nodeType === 1 && wurzel.matches(KANDIDAT)) liste.push(wurzel);
    for (var i = 0; i < liste.length; i++) {
      var el = liste[i];
      var r = typVon(el);
      if (!r) continue;
      if (r.typ === "warum") sperrbar(el, r);
      if (r.typ === "halten" || r.typ === "wischen") el.classList.add("bs-" + r.typ);
      if (r.typ !== "seite" && r.typ !== "wachsen") tippflaeche(el);
    }
  }
  var geplant = false, neue = new Set();
  function bald(knoten) {
    if (knoten) neue.add(knoten); else neue.add(D);
    if (geplant) return;
    geplant = true;
    setTimeout(function () {
      geplant = false;
      var l = neue; neue = new Set();
      if (l.has(D)) { einrichten(D); return; }
      l.forEach(function (k) { if (k.isConnected) einrichten(k); });
    }, 60);
  }
  function start() {
    einrichten();
    new MutationObserver(function (ms) {
      for (var i = 0; i < ms.length; i++) {
        var m = ms[i];
        if (m.type === "attributes") {
          var el = m.target;
          if (el.__bsSperre && el.hasAttribute("disabled")) { el.__bsSperre.zu = true; anwenden(el); }
          else if (m.attributeName === "data-knopf" || m.attributeName === "data-knopf-warum") { el.__bsRegel = undefined; bald(el); }
        } else {
          for (var k = 0; k < m.addedNodes.length; k++) if (m.addedNodes[k].nodeType === 1 && !m.addedNodes[k].classList.contains("bs-ov") && !m.addedNodes[k].classList.contains("bs-info")) bald(m.addedNodes[k]);
        }
      }
    }).observe(D.body, { subtree: true, childList: true, attributes: true, attributeFilter: ["disabled", "data-knopf", "data-knopf-warum"] });
  }
  if (D.readyState === "loading") D.addEventListener("DOMContentLoaded", start);
  else start();

  /* iPhone/iPad: Safari zoomt beim Tippen in Felder mit kleiner Schrift die ganze
     Seite heran. Kurz vor dem Fokus wird die Schrift dort auf 16 px gesetzt. */
  if (W.matchMedia && W.matchMedia("(pointer:coarse)").matches) {
    var ohneZoom = function (e) {
      var f = e.target && e.target.closest ? e.target.closest("input,select,textarea") : null;
      if (!f || /^(checkbox|radio|range|color|file|button|submit)$/.test(f.type)) return;
      if (parseFloat(getComputedStyle(f).fontSize) < 16) f.style.setProperty("font-size", "16px", "important");
    };
    D.addEventListener("touchstart", ohneZoom, { capture: true, passive: true });
    D.addEventListener("pointerdown", ohneZoom, true);
  }

  W.BuildspaceKnopf = {
    seite: SEITE,
    laden: laden,
    wackeln: function (el, text) { wackeln(el, { text: text || "", el: null }); },
    hinweis: hinweis,
    typ: function (el) { return typVon(el); }
  };
})();
