/* ---------------------------------------------------------
   protect.js
   Einmalige Anmeldung für die komplette Seite: Passwort (voller
   Zugriff), Kolleg:innen-Kennwort (Schule + Kolleg:innen-Bereich)
   oder "Als Gast fortfahren" (Zugriff nur auf Schule).

   Dazu mehrere zeitlich begrenzte bzw. dauerhafte Freigaben,
   unabhängig von der Anmeldung — alle über Adresszeilen-Parameter
   gesteuert, damit sie sich als einfacher Link/QR-Code verteilen
   lassen:
     ?share=1&exp=...&cat=...          "Für Lernende freigeben"
                                        (ganze Kategorie, zeitlich
                                        begrenzt)
     ?share=1&exp=...&posts=a.html,b.html[&title=...]
                                        "Kursmappe" (einzelne
                                        Beiträge, zeitlich begrenzt)
     ?vertretung=1                     "Vertretungsstunde" (fester,
                                        nicht ablaufender Satz an
                                        selbsterklärenden Werkzeugen)
     ?embed=1                          Einbettungsmodus (blendet
                                        Navigation/Fußzeile/Rücklink/
                                        Zusatz-Buttons aus, für ein
                                        iFrame z. B. im Schulportal)

   WICHTIG: Das ist eine Komfort-Sperre für eine statische
   GitHub-Pages-Seite, keine echte Serversicherheit. Die
   Kennwörter stehen nur noch als PBKDF2-Hash im Quelltext
   (nicht im Klartext); wer sich auskennt, kann die Sperre im
   Browser trotzdem umgehen. Für wirklich sensible Inhalte ist
   das nicht geeignet. Neues Kennwort setzen:
     node tools/passwort-setzen.js full "neues Kennwort"
--------------------------------------------------------- */
(function (global) {
  "use strict";

  /* Kennwörter nur als PBKDF2-SHA256-Hash (250 000 Runden, eigenes Salz).
     Ändern mit: node tools/passwort-setzen.js full|kollegen "Kennwort" */
  const PW_ITER = 250000;
  const PW_HASHES = {
    full: { salt: "7727e58ed196af6fae8e117da9a6ee90", hash: "354e2543e76ed990abc6bb8f27ba21725760b4f963bf0577230705276373d945" },
    kollegen: { salt: "8bf191302b4a9d68ea5f21260c861806", hash: "292ff0d8ef35ca51c5228276f68c65deeb5d28585eee8e5023b3a65eea7aa7f3" }
  };
  /* Kolleg:innen-Bereich vorübergehend deaktiviert (Kennwort wird nicht angenommen); siehe auch KOLLEGEN_AKTIV in app.js */
  const KOLLEGEN_AKTIV = false;
  const LABELS = {
    schule: "Schule",
    handball: "Handball",
    freizeit: "Freizeit",
    neueste: "Neueste",
    kollegen: "Kolleg:innen-Bereich",
    material: "Unterrichtsmaterialien"
  };
  const ACCESS_KEY = "buildspace_access_v1";
  const INSTALL_DISMISS_KEY = "buildspace_install_dismissed_until";
  const LOCK_SVG =
    '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="4.5" y="10.5" width="15" height="9.5" rx="2.5"/><path d="M8 10.5V7.2a4 4 0 0 1 8 0v3.3"/></svg>';

  /* Fest ausgewählte, selbsterklärende Lernspiele ohne jede Vorbereitung
     — erreichbar über den dauerhaften "Vertretungsstunde"-Link, ganz
     ohne Anmeldung. Liste hier UND das Tag "vertretung" in posts-data.js
     halten dieselbe Auswahl fest (getrennt, weil diese Datei auch auf
     einzelnen Werkzeug-Seiten ohne posts-data.js läuft). */
  const VERTRETUNG_FILES = [
    "sol-zusammenleben-schule.html",
    "zahlenkanone.html",
    "bruch-werkstatt.html",
    "prozent-werkstatt.html",
    "dezimal-werkstatt.html",
    "geometrie-werkstatt.html",
    "potenz-werkstatt.html",
    "dreieck-werkstatt.html",
    "mission-erde.html",
    "tueren-challenge.html",
    "trigonometrie-lernpfad.html",
    "mathewettbewerb-lernpfad.html",
    "rsa-lernpfad.html",
    "zahlenstrahl-werkstatt.html",
    "minigolf-winkel.html",
    "zahlen-werkstatt.html",
    "bruch-quiz-fussball.html",
    "prozent-rennen.html",
    "gleichungs-duell.html",
    "flaechen-fuchs.html",
    "zahlen-detektiv.html",
    "kopfrechen-quiz.html",
    "mathe-fussball.html",
    "raetsel-des-tages.html"
  ];

  /* Werkzeuge mit optionaler, freiwilliger Bestenliste. */
  const HIGHSCORE_FILES = [
    "mathe-fussball.html",
    "bruch-quiz-fussball.html",
    "zahlen-detektiv.html",
    "kopfrechen-quiz.html",
    "prozent-rennen.html",
    "gleichungs-duell.html"
  ];

  /* Dasselbe Firebase-Projekt, das schon für die Kanban-Tools läuft —
     wird hier nur für "Feedback pro Tool" und die Bestenlisten
     nachgeladen (lazy), damit einfache Seiten ohne Klick auf eines der
     beiden Widgets keinerlei zusätzliches Skript laden.
     WICHTIG: kanban-board.html trägt dieselben Werte noch einmal separat
     ein (bewusst NICHT hierher ausgelagert — die Datei ist als
     eigenständige Vorlage gedacht, die sich z. B. eine Kollegin mit einem
     eigenen Firebase-Projekt kopieren kann, siehe Kommentar dort). Ändert
     sich das Projekt hier, bitte dort ebenfalls anpassen. */
  const FIREBASE_CONFIG = {
    apiKey: "AIzaSyAt35KpU63iGk8UAX5X4T5Vj18zPf_JUus",
    authDomain: "kanban-board-281da.firebaseapp.com",
    projectId: "kanban-board-281da",
    storageBucket: "kanban-board-281da.firebasestorage.app",
    messagingSenderId: "210909884248",
    appId: "1:210909884248:web:10ffacb3a74f7b3c887f2d"
  };

  /* Zeigt für "Zur Startseite" immer auf die echte Top-Level-index.html,
     egal wie tief die aktuelle Seite verschachtelt ist (z. B.
     strafenkasse/index.html lädt protect.js über "../protect.js") —
     wir übernehmen einfach denselben relativen Pfadanteil. */
  let HOME_HREF = "index.html";
  (function captureHomeHref() {
    const scriptTag = document.currentScript;
    const raw = scriptTag && scriptTag.getAttribute("src");
    if (raw) HOME_HREF = raw.replace(/protect\.js(?:\?.*)?$/, "index.html");
  })();

  function nowMs() { return Date.now(); }

  /* Läuft protect.js gerade auf der Startseite (app.js)? Daran hängt, ob
     eine Freigabe hier "gilt" und ob render() neu aufgerufen wird. Nicht
     an der bloßen Existenz einer Funktion namens render() festmachen —
     viele Spiele haben selbst eine globale render()-Funktion. */
  function isHomeApp_() { return global.BUILDSPACE_HOME === true && typeof global.render === "function"; }

  function currentPageFile() {
    const path = location.pathname;
    const base = path.substring(path.lastIndexOf("/") + 1);
    return base || "index.html";
  }

  /* ---------------------------------------------------------
     Zugriffs-Ebene: "full" (Passwort korrekt), "kollegen"
     (Kolleg:innen-Kennwort: Schule + Kolleg:innen-Bereich) oder
     "guest" (als Gast fortgefahren, nur Schule nutzbar). Einmal
     gesetzt, gilt es seitenübergreifend (localStorage), bis der
     Browser-Speicher geleert wird.
  --------------------------------------------------------- */
  function getAccess() {
    try {
      const v = localStorage.getItem(ACCESS_KEY);
      return v === "full" || v === "guest" || v === "kollegen" ? v : null;
    } catch (e) {
      return null;
    }
  }
  function setAccess(level) {
    try { localStorage.setItem(ACCESS_KEY, level); } catch (e) {}
  }
  function categoryAllowedForAccess(cat, access) {
    if (!cat) return true;
    if (access === "full") return true;
    if (access === "kollegen") return cat === "schule" || cat === "kollegen";
    if (access === "guest") return cat === "schule";
    return false;
  }
  function isCategoryAllowed(cat) {
    return categoryAllowedForAccess(cat, getAccess());
  }

  function isEmbedMode() {
    try { return new URLSearchParams(location.search).get("embed") === "1"; }
    catch (e) { return false; }
  }

  function getShareParams() {
    let params;
    try { params = new URLSearchParams(location.search); }
    catch (e) { return { active: false }; }
    const share = params.get("share");
    const exp = Number(params.get("exp") || 0);
    const cat = params.get("cat") || null;
    const postsRaw = params.get("posts") || null;
    const posts = postsRaw ? postsRaw.split(",").map((s) => s.trim()).filter(Boolean) : null;
    const title = params.get("title") || null;
    const vertretung = params.get("vertretung") === "1";
    return { active: share === "1" || vertretung, exp: exp, cat: cat, posts: posts, title: title, vertretung: vertretung };
  }

  function shareStatus(cat) {
    const s = getShareParams();
    if (!s.active) return { active: false };
    const isHomeApp = isHomeApp_();
    if (s.vertretung) {
      const applies = isHomeApp || VERTRETUNG_FILES.indexOf(currentPageFile()) !== -1;
      return { active: true, valid: true, exp: null, mode: "vertretung", applies: applies, title: null };
    }
    if (s.posts) {
      const valid = !!s.exp && nowMs() <= s.exp;
      const applies = isHomeApp || s.posts.indexOf(currentPageFile()) !== -1;
      return { active: true, valid: valid, exp: s.exp, mode: "posts", applies: applies, title: s.title, posts: s.posts };
    }
    if (s.cat && cat && s.cat !== cat) return { active: false };
    const valid = !!s.exp && nowMs() <= s.exp;
    return { active: true, valid: valid, exp: s.exp, mode: "cat", applies: true, cat: s.cat };
  }

  function isShareMode() { return getShareParams().active === true; }
  function isVertretungMode() { return getShareParams().vertretung === true; }
  function isKursmappeMode() {
    const s = getShareParams();
    return s.active === true && !!s.posts && !s.vertretung;
  }

  function kursmappeStatus() {
    const s = getShareParams();
    if (!s.active || !s.posts) return { active: false };
    return { active: true, urls: s.posts, title: s.title, exp: s.exp };
  }

  /* Solange eine Freigabe (Kategorie, Kursmappe oder Vertretungsstunde)
     aktiv ist, darf per Routing nur die freigegebene Route erreicht
     werden. Ist gar keine Freigabe aktiv, ist ganz normal alles erlaubt
     (regulärer Anmeldefluss). */
  function isRouteAllowed(cat) {
    const s = getShareParams();
    if (!s.active) return true;
    if (s.vertretung) return cat === "vertretung";
    if (s.posts) return cat === "kursmappe";
    return !!cat && s.cat === cat;
  }

  /* Baut die Abfrageparameter der aktuell aktiven Freigabe, damit sie
     beim Klick von der Übersicht auf einen einzelnen Beitrag mitgegeben
     werden können — sonst würde die Freigabe auf der nächsten Seite
     verloren gehen und dort erneut die Anmeldung verlangt. */
  function shareQueryString() {
    const s = getShareParams();
    if (!s.active) return "";
    if (s.vertretung) return "?vertretung=1";
    const out = new URLSearchParams();
    out.set("share", "1");
    out.set("exp", String(s.exp));
    if (s.posts) {
      out.set("posts", s.posts.join(","));
      if (s.title) out.set("title", s.title);
    } else if (s.cat) {
      out.set("cat", s.cat);
    }
    return "?" + out.toString();
  }

  function kursmappeLinkFor(urlList, minutes, title) {
    const exp = nowMs() + minutes * 60000;
    const base = location.origin + location.pathname;
    const out = new URLSearchParams();
    out.set("share", "1");
    out.set("exp", String(exp));
    out.set("posts", urlList.join(","));
    if (title) out.set("title", title);
    return base + "?" + out.toString() + "#/kursmappe";
  }

  function fmtRemaining(exp) {
    const ms = Math.max(0, exp - nowMs());
    const min = Math.ceil(ms / 60000);
    if (min <= 1) return "unter 1 Minute";
    if (min < 60) return min + " Minuten";
    const h = Math.floor(min / 60), m = min % 60;
    return h + " Std" + (m ? " " + m + " Min" : "");
  }

  function ensureStyle() {
    if (document.getElementById("protect-inline-style")) return;
    const style = document.createElement("style");
    style.id = "protect-inline-style";
    style.textContent = [
      "html:not(.protect-ready):not(.protect-open) body { visibility: hidden; }",
      "html.protect-expired body > *:not(#protect-overlay) { visibility: hidden !important; pointer-events: none !important; }",
      "#protect-overlay { visibility: visible !important; position: fixed; inset: 0; z-index: 999999;",
      "  display: flex; align-items: center; justify-content: center; padding: 24px;",
      "  background: radial-gradient(ellipse at 50% 30%, rgba(20,22,30,0.4), rgba(0,0,0,0.72));",
      "  backdrop-filter: blur(8px) saturate(120%); -webkit-backdrop-filter: blur(8px) saturate(120%); }",
      "#protect-overlay .protect-card, #protect-share-modal .protect-card, #protect-highscore-modal .protect-card {",
      "  width: 100%; max-width: 380px; background: linear-gradient(160deg, rgba(255,255,255,0.13), rgba(255,255,255,0.04));",
      "  border: 1px solid rgba(255,255,255,0.22); border-radius: 28px; padding: 32px 28px; text-align: center; color: #F4F6FB;",
      "  box-shadow: inset 0 1.5px 0 rgba(255,255,255,0.3), inset 0 0 22px rgba(255,255,255,0.03), 0 20px 60px rgba(0,0,0,0.55);",
      "  backdrop-filter: blur(14px) saturate(130%); -webkit-backdrop-filter: blur(14px) saturate(130%);",
      "  max-height: calc(100vh - 48px); overflow-y: auto; -webkit-overflow-scrolling: touch;",
      "  font-family: Arial, Helvetica, sans-serif; }",
      "#protect-overlay .protect-icon, #protect-share-modal .protect-icon, #protect-highscore-modal .protect-icon {",
      "  width: 52px; height: 52px; margin: 0 auto 14px; border-radius: 16px; display: flex; align-items: center; justify-content: center;",
      "  background: linear-gradient(155deg, rgba(255,255,255,0.22), rgba(255,255,255,0.06)); font-size: 24px;",
      "  border: 1px solid rgba(255,255,255,0.22);",
      "  box-shadow: inset 0 1px 0 rgba(255,255,255,0.35), 0 6px 16px -4px rgba(0,0,0,0.5); color: #F4F6FB; }",
      "#protect-overlay h2, #protect-share-modal h2, #protect-highscore-modal h2 { margin: 0 0 6px; font-size: 19px; font-weight: 700; color: #F4F6FB; }",
      "#protect-overlay p.protect-sub, #protect-share-modal p.protect-sub, #protect-highscore-modal p.protect-sub { margin: 0 0 18px; font-size: 14px; color: #AAABB2; }",
      "#protect-overlay input[type=password], #protect-highscore-modal input {",
      "  width: 100%; padding: 12px 14px; font-size: 16px; border-radius: 14px; border: 1px solid rgba(255,255,255,0.2); color: #F4F6FB;",
      "  background: rgba(255,255,255,0.07); margin-bottom: 10px; box-sizing: border-box; text-align: center; font-family: inherit;",
      "  box-shadow: inset 0 2px 6px rgba(0,0,0,0.35); outline: none; }",
      "#protect-overlay input[type=password]:focus, #protect-highscore-modal input:focus { border-color: rgba(255,255,255,0.45); }",
      "#protect-overlay input::placeholder, #protect-highscore-modal input::placeholder { color: #8d8e96; }",
      "button.protect-submit {",
      "  width: 100%; padding: 12px 14px; font-size: 15px; font-weight: 700; border-radius: 999px; cursor: pointer; color: #fff;",
      "  background: linear-gradient(160deg, rgba(255,255,255,0.3), rgba(255,255,255,0.1)); border: 1px solid rgba(255,255,255,0.32);",
      "  box-shadow: inset 0 1.5px 0 rgba(255,255,255,0.35), 0 8px 22px rgba(0,0,0,0.45);",
      "  font-family: Arial, Helvetica, sans-serif; }",
      "button.protect-submit:hover { background: linear-gradient(160deg, rgba(255,255,255,0.4), rgba(255,255,255,0.15)); }",
      "#protect-overlay .protect-error, #protect-share-modal .protect-error, #protect-highscore-modal .protect-error { color: #FF8A80; font-size: 13px; margin-top: 10px; min-height: 16px; }",
      "#protect-overlay .protect-expired {",
      "  background: rgba(255,138,128,0.1); border: 1px solid rgba(255,138,128,0.3); border-radius: 12px;",
      "  padding: 10px 12px; font-size: 13px; color: #FFB4AB; margin-bottom: 16px; }",
      "#protect-overlay .protect-alt, #protect-share-modal .protect-close, #protect-highscore-modal .protect-close {",
      "  margin-top: 14px; font-size: 12.5px; color: #AAABB2; background: none; border: none; text-decoration: underline; cursor: pointer; font-family: inherit; }",
      "#protect-overlay .protect-divider {",
      "  display: flex; align-items: center; gap: 10px; margin: 16px 0 12px;",
      "  font-size: 13px; font-weight: 600; color: #B4B6BE; }",
      "#protect-overlay .protect-divider::before, #protect-overlay .protect-divider::after {",
      "  content: ''; flex: 1; height: 1px; background: rgba(255,255,255,0.16); }",
      "#protect-overlay button.protect-guest-btn {",
      "  width: 100%; min-height: 64px; padding: 16px 20px; font-size: 20px; font-weight: 800; letter-spacing: -0.01em; border-radius: 999px; cursor: pointer; font-family: inherit;",
      "  color: #fff; background: linear-gradient(160deg, rgba(255,255,255,0.34), rgba(255,255,255,0.12)); border: 1px solid rgba(255,255,255,0.4);",
      "  box-shadow: inset 0 1.5px 0 rgba(255,255,255,0.4), 0 10px 28px rgba(0,0,0,0.45); touch-action: manipulation; transition: transform 0.1s ease-out, background 0.2s ease; }",
      "#protect-overlay button.protect-guest-btn:hover { background: linear-gradient(160deg, rgba(255,255,255,0.44), rgba(255,255,255,0.18)); }",
      "#protect-overlay button.protect-guest-btn:active { transform: scale(0.97); }",
      "#protect-overlay .protect-guest-hint { margin: 10px 0 0; font-size: 12.5px; color: #AAABB2; }",
      "#protect-share-btn, .protect-feedback-widget, .protect-highscore-btn {",
      "  border: 1px solid rgba(255,255,255,0.22); background: linear-gradient(160deg, rgba(44,46,58,0.82), rgba(14,15,20,0.78)); color: #F4F6FB;",
      "  backdrop-filter: blur(14px) saturate(130%); -webkit-backdrop-filter: blur(14px) saturate(130%);",
      "  box-shadow: inset 0 1.5px 0 rgba(255,255,255,0.28), 0 8px 24px rgba(0,0,0,0.5);",
      "  font-weight: 600; font-family: Arial, Helvetica, sans-serif; }",
      "#protect-share-btn {",
      "  position: fixed; right: 18px; bottom: 18px; z-index: 9998; display: inline-flex; align-items: center; gap: 8px;",
      "  padding: 12px 16px; border-radius: 999px; font-size: 13.5px; cursor: pointer; transition: transform 0.18s ease; }",
      "#protect-share-btn:hover { transform: translateY(-2px); }",
      "#protect-share-modal, #protect-highscore-modal {",
      "  position: fixed; inset: 0; z-index: 999999; display: flex; align-items: center; justify-content: center;",
      "  padding: 24px; background: rgba(0,0,0,0.72); backdrop-filter: blur(12px); -webkit-backdrop-filter: blur(12px); }",
      "#protect-share-modal select { width: 100%; padding: 10px 12px; font-size: 15px; border-radius: 12px; color: #F4F6FB;",
      "  border: 1px solid rgba(255,255,255,0.2); background: rgba(255,255,255,0.08); margin-bottom: 10px; box-sizing: border-box; font-family: inherit; }",
      "#protect-share-modal select option { color: #111; }",
      "#protect-share-modal .protect-minutes-row {",
      "  display: flex; align-items: center; gap: 10px; margin-bottom: 8px; }",
      "#protect-share-modal #protect-minutes {",
      "  flex: 1; min-width: 0; padding: 10px 12px; font-size: 16px; font-weight: 600; text-align: center; border-radius: 12px; color: #F4F6FB;",
      "  border: 1px solid rgba(255,255,255,0.2); background: rgba(255,255,255,0.08); box-sizing: border-box; font-family: inherit; }",
      "#protect-share-modal .protect-minutes-suffix { font-size: 13px; color: #AAABB2; white-space: nowrap; }",
      "#protect-share-modal .protect-minutes-presets {",
      "  display: flex; gap: 6px; margin-bottom: 12px; }",
      "#protect-share-modal .protect-preset-btn {",
      "  flex: 1; padding: 8px 4px; font-size: 13px; font-weight: 600; color: #F4F6FB; cursor: pointer; font-family: inherit;",
      "  border: 1px solid rgba(255,255,255,0.18); border-radius: 999px; background: rgba(255,255,255,0.06); }",
      "#protect-share-modal .protect-preset-btn:hover { background: rgba(255,255,255,0.16); }",
      "#protect-share-modal .protect-link-row, #protect-highscore-modal .protect-link-row { display: flex; gap: 8px; }",
      "#protect-share-modal .protect-link-row input, #protect-highscore-modal .protect-link-row input { flex: 1; font-size: 12.5px; padding: 10px 10px; border-radius: 10px; border: 1px solid rgba(255,255,255,0.2); background: rgba(255,255,255,0.08); color: #F4F6FB; min-width: 0; font-family: inherit; }",
      ".protect-copy-btn { padding: 10px 16px; border-radius: 999px; font-weight: 600; cursor: pointer; color: #F4F6FB;",
      "  border: 1px solid rgba(255,255,255,0.28); background: linear-gradient(160deg, rgba(255,255,255,0.22), rgba(255,255,255,0.08));",
      "  font-family: Arial, Helvetica, sans-serif; }",
      ".protect-copy-btn:hover { background: linear-gradient(160deg, rgba(255,255,255,0.32), rgba(255,255,255,0.12)); }",
      ".protect-qr-wrap { display: flex; justify-content: center; margin: 14px 0 4px; }",
      ".protect-qr-wrap svg, .protect-qr-wrap img { width: 152px; height: 152px; border-radius: 14px; background: #fff; padding: 10px; box-shadow: 0 6px 16px -4px rgba(0,0,0,0.5); box-sizing: border-box; display: block; }",
      "#protect-share-modal .protect-qr-hint { font-size: 11.5px; color: #AAABB2; text-align: center; margin: 8px 0 0; }",
      "html.share-mode .site-logo, html.share-mode .nav-brand, html.share-mode .breadcrumb a { pointer-events: none; opacity: 0.45; }",
      "html.share-mode #protect-share-btn { display: none; }",
      ".protect-back {",
      "  position: fixed; top: max(14px, env(safe-area-inset-top)); left: 14px; z-index: 9990; display: inline-flex; align-items: center; gap: 6px;",
      "  min-height: 40px; padding: 0 14px 0 10px; border-radius: 999px; text-decoration: none; font-size: 13.5px;",
      "  border: 1px solid rgba(255,255,255,0.22); background: linear-gradient(160deg, rgba(44,46,58,0.82), rgba(14,15,20,0.78)); color: #F4F6FB;",
      "  backdrop-filter: blur(14px) saturate(130%); -webkit-backdrop-filter: blur(14px) saturate(130%);",
      "  box-shadow: inset 0 1.5px 0 rgba(255,255,255,0.28), 0 8px 24px rgba(0,0,0,0.5); font-weight: 600; font-family: Arial, Helvetica, sans-serif; }",
      ".protect-back:hover { background: linear-gradient(160deg, rgba(255,255,255,0.22), rgba(255,255,255,0.08)); }",
      "html.share-mode .protect-back { top: 44px; }",
      "@media (max-width: 480px) { .protect-back .protect-back-label { display: none; } .protect-back { padding: 0 12px; } }",
      "#protect-poster-btn {",
      "  position: fixed; right: 18px; bottom: 70px; z-index: 9998; display: inline-flex; align-items: center; gap: 8px;",
      "  padding: 10px 14px; border-radius: 999px; font-size: 13px; cursor: pointer; min-height: 40px;",
      "  border: 1px solid rgba(255,255,255,0.22); background: linear-gradient(160deg, rgba(44,46,58,0.82), rgba(14,15,20,0.78)); color: #F4F6FB;",
      "  backdrop-filter: blur(14px) saturate(130%); -webkit-backdrop-filter: blur(14px) saturate(130%);",
      "  box-shadow: inset 0 1.5px 0 rgba(255,255,255,0.28), 0 8px 24px rgba(0,0,0,0.5); font-weight: 600; font-family: Arial, Helvetica, sans-serif; }",
      "#protect-poster-btn:hover { background: linear-gradient(160deg, rgba(255,255,255,0.22), rgba(255,255,255,0.08)); }",
      "#protect-poster-modal { position: fixed; inset: 0; z-index: 999999; display: flex; align-items: center; justify-content: center;",
      "  padding: 24px; background: rgba(0,0,0,0.72); backdrop-filter: blur(12px); -webkit-backdrop-filter: blur(12px); }",
      "#protect-poster-modal .protect-card { width: 100%; max-width: 420px; background: linear-gradient(160deg, rgba(255,255,255,0.13), rgba(255,255,255,0.04));",
      "  border: 1px solid rgba(255,255,255,0.22); border-radius: 28px; padding: 28px 24px; text-align: center; color: #F4F6FB;",
      "  box-shadow: inset 0 1.5px 0 rgba(255,255,255,0.3), 0 20px 60px rgba(0,0,0,0.55); max-height: calc(100vh - 48px); overflow-y: auto; font-family: Arial, Helvetica, sans-serif; }",
      "#protect-poster-modal h2 { margin: 0 0 6px; font-size: 19px; font-weight: 700; color: #F4F6FB; }",
      "#protect-poster-modal p.protect-sub { margin: 0 0 16px; font-size: 14px; color: #AAABB2; }",
      "#protect-poster-modal [hidden] { display: none !important; }",
      "#protect-poster-modal input[type=number] { flex: 1; min-width: 0; padding: 10px 12px; font-size: 16px; font-weight: 600; text-align: center; border-radius: 12px; color: #F4F6FB;",
      "  border: 1px solid rgba(255,255,255,0.2); background: rgba(255,255,255,0.08); box-sizing: border-box; font-family: inherit; }",
      "#protect-poster-modal .protect-minutes-row { display: flex; align-items: center; gap: 10px; margin-bottom: 8px; }",
      "#protect-poster-modal .protect-minutes-suffix { font-size: 13px; color: #AAABB2; white-space: nowrap; }",
      "#protect-poster-modal .protect-minutes-presets { display: flex; gap: 6px; margin-bottom: 12px; }",
      "#protect-poster-modal .protect-preset-btn { flex: 1; padding: 8px 4px; font-size: 13px; font-weight: 600; color: #F4F6FB; cursor: pointer; font-family: inherit;",
      "  border: 1px solid rgba(255,255,255,0.18); border-radius: 999px; background: rgba(255,255,255,0.06); min-height: 40px; }",
      "#protect-poster-modal .protect-close { margin-top: 14px; font-size: 12.5px; color: #AAABB2; background: none; border: none; text-decoration: underline; cursor: pointer; font-family: inherit; min-height: 40px; }",
      ".protect-poster { background: #fff; color: #111; border-radius: 18px; padding: 26px 20px 20px; margin-bottom: 14px; }",
      ".protect-poster-kicker { font-size: 12px; font-weight: 700; letter-spacing: 0.14em; text-transform: uppercase; color: #666; }",
      ".protect-poster-title { font-size: 26px; font-weight: 700; line-height: 1.2; margin: 8px 0 6px; }",
      ".protect-poster-how { font-size: 14px; color: #444; }",
      ".protect-poster .protect-qr-wrap { margin: 14px 0 8px; }",
      ".protect-poster .protect-qr-wrap img { box-shadow: none; padding: 0; width: 200px; height: 200px; }",
      ".protect-poster-until { font-size: 14px; font-weight: 700; }",
      ".protect-poster-url { font-size: 10px; color: #777; word-break: break-all; margin-top: 8px; }",
      ".protect-poster-actions { display: flex; gap: 8px; }",
      "html.embed-mode #protect-back-link, html.embed-mode #protect-poster-btn { display: none !important; }",
      /* Nur während der QR-Aushang gedruckt wird (Klasse html.protect-poster-printing,
         gesetzt in printHandout) – sonst würde jede Tool-Seite beim Drucken leer. */
      "@media print {",
      "  html.protect-poster-printing body > *:not(#protect-poster-modal) { display: none !important; }",
      "  #protect-poster-modal { position: static !important; background: none !important; padding: 0 !important; backdrop-filter: none !important; }",
      "  #protect-poster-modal .protect-card { box-shadow: none !important; background: none !important; border: none !important; max-width: none !important; padding: 0 !important; }",
      "  #protect-poster-modal .protect-card > :not(.protect-poster-out), .protect-poster-actions { display: none !important; }",
      "  .protect-poster { border: 3px solid #000; border-radius: 24px; padding: 60px 40px; }",
      "  .protect-poster-title { font-size: 48px; }",
      "  .protect-poster-how { font-size: 22px; }",
      "  .protect-poster .protect-qr-wrap img { width: 420px; height: 420px; }",
      "  .protect-poster-until { font-size: 22px; }",
      "  .protect-poster-url { font-size: 11px; }",
      "}",
      ".protect-banner {",
      "  position: fixed; top: 0; left: 0; right: 0; z-index: 9997; text-align: center; font-size: 12.5px;",
      "  font-weight: 600; color: #F4F6FB; padding: 8px 10px; background: rgba(8,9,12,0.62); font-family: Arial, Helvetica, sans-serif;",
      "  border-bottom: 1px solid rgba(255,255,255,0.2); box-shadow: inset 0 -1px 0 rgba(255,255,255,0.06);",
      "  backdrop-filter: blur(14px); -webkit-backdrop-filter: blur(14px); }",
      "@media (max-width: 480px) { #protect-share-btn span.protect-share-label { display: none; } }",
      ".protect-update-banner {",
      "  position: fixed; left: 50%; bottom: 18px; transform: translateX(-50%); z-index: 999998;",
      "  display: flex; align-items: center; gap: 12px; padding: 10px 12px 10px 18px; border-radius: 999px;",
      "  background: linear-gradient(160deg, rgba(44,46,58,0.82), rgba(14,15,20,0.78)); color: #F4F6FB; border: 1px solid rgba(255,255,255,0.22); font-family: Arial, Helvetica, sans-serif;",
      "  font-size: 13px; font-weight: 600; box-shadow: inset 0 1.5px 0 rgba(255,255,255,0.28), 0 10px 30px rgba(0,0,0,0.55);",
      "  backdrop-filter: blur(14px); -webkit-backdrop-filter: blur(14px); }",
      ".protect-update-banner button, .protect-install-banner #protect-install-btn {",
      "  padding: 7px 14px; border-radius: 999px; border: 1px solid rgba(255,255,255,0.3); font-weight: 700; font-size: 12.5px; cursor: pointer;",
      "  color: #F4F6FB; background: linear-gradient(160deg, rgba(255,255,255,0.26), rgba(255,255,255,0.08)); font-family: inherit; }",
      ".protect-install-banner {",
      "  position: fixed; right: 18px; bottom: 126px; z-index: 9998; display: flex; align-items: center; flex-wrap: wrap; gap: 10px;",
      "  max-width: 280px; padding: 10px 10px 10px 16px; border-radius: 22px;",
      "  background: linear-gradient(160deg, rgba(44,46,58,0.82), rgba(14,15,20,0.78)); color: #F4F6FB; border: 1px solid rgba(255,255,255,0.22);",
      "  font-size: 12.5px; font-weight: 600; box-shadow: inset 0 1.5px 0 rgba(255,255,255,0.28), 0 10px 30px rgba(0,0,0,0.55);",
      "  backdrop-filter: blur(14px); -webkit-backdrop-filter: blur(14px); font-family: Arial, Helvetica, sans-serif; }",
      ".protect-install-banner #protect-install-dismiss {",
      "  border: none; background: none; color: rgba(255,255,255,0.7); font-size: 15px; cursor: pointer; padding: 2px 4px; line-height: 1; }",
      ".protect-feedback-widget {",
      "  position: fixed; left: 18px; bottom: 18px; z-index: 9998; display: flex; align-items: center; gap: 8px;",
      "  padding: 10px 14px; border-radius: 999px; font-size: 13px; }",
      ".protect-feedback-btn { border: none; background: none; font-size: 17px; cursor: pointer; padding: 2px 3px; line-height: 1; }",
      ".protect-feedback-btn:disabled { opacity: 0.5; cursor: default; }",
      ".protect-feedback-thanks { opacity: 0.9; }",
      ".protect-feedback-comment-link {",
      "  border: none; background: none; font-size: 12px; text-decoration: underline; color: #F4F6FB; cursor: pointer; padding: 0; margin-left: 2px; font-family: inherit; }",
      ".protect-feedback-comment-input {",
      "  font: inherit; font-size: 13px; padding: 5px 10px; border-radius: 999px; border: 1px solid rgba(255,255,255,0.22); width: 150px; background: rgba(255,255,255,0.08); color: #F4F6FB; }",
      ".protect-highscore-btn {",
      "  position: fixed; left: 18px; bottom: 66px; z-index: 9998; display: inline-flex; align-items: center; gap: 6px;",
      "  padding: 10px 14px; border-radius: 999px; cursor: pointer; font-size: 13px; }",
      "#protect-highscore-modal .protect-hs-list { text-align: left; margin-top: 14px; max-height: 220px; overflow-y: auto; }",
      "#protect-highscore-modal .protect-hs-list ol { list-style: decimal; margin: 0; padding-left: 20px; }",
      "#protect-highscore-modal .protect-hs-list li { display: flex; justify-content: space-between; gap: 10px; padding: 4px 0; font-size: 14px; }",
      "#protect-highscore-modal .protect-hs-loading { font-size: 13px; color: #AAABB2; text-align: center; }",
      "html.embed-mode .site-nav, html.embed-mode .hero, html.embed-mode .site-footer, html.embed-mode .top-link,",
      /* Auf Spiel- und Tool-Seiten blenden Zurück-Link, QR-Aushang, Freigabe-Button und Feedback
         nach 10 Sekunden aus (stören sonst im Spiel); ein kleiner Knopf holt sie für 10 Sekunden zurück. */
      "html.protect-ui-hidden #protect-back-link, html.protect-ui-hidden #protect-poster-btn, html.protect-ui-hidden #protect-share-btn,",
      "html.protect-ui-hidden .protect-feedback-widget { opacity: 0 !important; pointer-events: none !important; visibility: hidden; transition: opacity 0.5s ease, visibility 0s linear 0.5s; }",
      "#protect-back-link, #protect-poster-btn, #protect-share-btn, .protect-feedback-widget { transition: opacity 0.35s ease; }",
      "#protect-ui-handle { position: fixed; left: 14px; bottom: 14px; z-index: 9998; width: 40px; height: 40px; border-radius: 50%; display: none; align-items: center; justify-content: center; cursor: pointer; padding: 0;",
      "  border: 1px solid rgba(255,255,255,0.22); background: linear-gradient(160deg, rgba(44,46,58,0.7), rgba(14,15,20,0.66)); color: #F4F6FB; opacity: 0.4; transition: opacity 0.2s;",
      "  backdrop-filter: blur(10px); -webkit-backdrop-filter: blur(10px); box-shadow: inset 0 1.5px 0 rgba(255,255,255,0.22), 0 6px 18px rgba(0,0,0,0.45); }",
      "#protect-ui-handle:hover, #protect-ui-handle:focus-visible { opacity: 0.95; }",
      "html.protect-ui-hidden #protect-ui-handle { display: inline-flex; }",
      "html.embed-mode #protect-ui-handle { display: none !important; }",
      "html.embed-mode #protect-share-btn, html.embed-mode .protect-update-banner,",
      "html.embed-mode .protect-install-banner,",
      "html.embed-mode .protect-feedback-widget, html.embed-mode .protect-highscore-btn { display: none !important; }",
      "#protect-legal { position: fixed; left: 50%; transform: translateX(-50%); bottom: max(4px, env(safe-area-inset-bottom)); z-index: 9989; display: flex; gap: 6px; align-items: center;",
      "  padding: 2px 10px; border-radius: 999px; font: 11px/1.6 Arial, Helvetica, sans-serif; color: #F4F6FB; background: rgba(10,11,16,0.45); opacity: 0.65; transition: opacity 0.2s; white-space: nowrap; }",
      "#protect-legal:hover, #protect-legal:focus-within { opacity: 1; }",
      ".protect-legal-mini { margin: 12px 0 0; font-size: 11px; text-align: center; opacity: 0.6; }",
      ".protect-legal-mini a { color: inherit; text-decoration: underline; text-underline-offset: 2px; }",
      "#protect-legal a { color: inherit; text-decoration: underline; text-underline-offset: 2px; }",
      "html.embed-mode #protect-legal { display: none !important; }",
      "@media print {",
      "  #protect-legal,",
      "  #protect-share-btn, #protect-back-link, #protect-poster-btn, .protect-update-banner, .protect-install-banner,",
      "  .protect-feedback-widget, .protect-highscore-btn, .protect-banner, #protect-ui-handle { display: none !important; }",
      "}"
    ].join("\n");
    document.head.appendChild(style);
  }

  function closeOverlay() {
    const el = document.getElementById("protect-overlay");
    if (el) el.remove();
    document.documentElement.classList.remove("protect-open", "protect-expired");
  }

  function hexToBytes_(hex) {
    const out = new Uint8Array(hex.length / 2);
    for (let i = 0; i < out.length; i++) out[i] = parseInt(hex.substr(i * 2, 2), 16);
    return out;
  }
  function pbkdf2Hex_(value, saltHex) {
    const subtle = global.crypto && global.crypto.subtle;
    if (!subtle) return Promise.reject(new Error("no-crypto"));
    return subtle
      .importKey("raw", new TextEncoder().encode(value), "PBKDF2", false, ["deriveBits"])
      .then((key) => subtle.deriveBits({ name: "PBKDF2", hash: "SHA-256", salt: hexToBytes_(saltHex), iterations: PW_ITER }, key, 256))
      .then((bits) => Array.from(new Uint8Array(bits)).map((b) => b.toString(16).padStart(2, "0")).join(""));
  }
  /* Gibt (asynchron) "full", "kollegen" oder null zurück. */
  function checkPasswordInput(value) {
    if (!value) return Promise.resolve(null);
    const levels = KOLLEGEN_AKTIV ? ["full", "kollegen"] : ["full"];
    return levels.reduce(
      (prev, level) => prev.then((found) => found || pbkdf2Hex_(value, PW_HASHES[level].salt)
        .then((hex) => (hex === PW_HASHES[level].hash ? level : null))),
      Promise.resolve(null)
    ).catch(() => null);
  }

  /* Einmalige Anmeldung: Passwort (voller Zugriff), Kolleg:innen-
     Kennwort oder als Gast fortfahren (nur Schule). onResolved wird
     nach jeder erfolgreichen Wahl aufgerufen — der Aufrufer prüft
     danach selbst per isCategoryAllowed(cat), ob der ursprünglich
     gewünschte Bereich damit erreichbar ist. */
  function showLoginOverlay(expiredHint, onResolved) {
    ensureStyle();
    document.documentElement.classList.add("protect-open");
    const wrap = document.createElement("div");
    wrap.id = "protect-overlay";
    wrap.innerHTML =
      '<div class="protect-card">' +
        '<div class="protect-icon">' + LOCK_SVG + "</div>" +
        "<h2>Willkommen</h2>" +
        (expiredHint
          ? '<div class="protect-expired">Dieser Freigabe-Link ist abgelaufen. Bitte anmelden.</div>'
          : '<p class="protect-sub">Starte direkt als Gast – oder melde dich mit Passwort an.</p>') +
        (expiredHint ? "" : '<button type="button" class="protect-guest-btn" id="protect-guest-btn">Als Gast fortfahren</button>' +
        '<p class="protect-guest-hint">Als Gast hast du Zugriff auf den Bereich Schule.</p>') +
        '<div class="protect-divider"><span>Mit Anmeldung bzw. Passwort anmelden</span></div>' +
        '<form id="protect-form" autocomplete="off">' +
          '<input type="password" id="protect-input" placeholder="Passwort" />' +
          '<button type="submit" class="protect-submit">Anmelden</button>' +
        "</form>" +
        '<div class="protect-error" id="protect-error"></div>' +
      "</div>";
    document.body.appendChild(wrap);
    const form = wrap.querySelector("#protect-form");
    const input = wrap.querySelector("#protect-input");
    const errorEl = wrap.querySelector("#protect-error");
    const guestBtn = wrap.querySelector("#protect-guest-btn");
    setTimeout(() => (guestBtn || input).focus({ preventScroll: true, focusVisible: false }), 30);
    form.addEventListener("submit", function (e) {
      e.preventDefault();
      const btn = form.querySelector("button[type=submit]");
      if (btn) btn.disabled = true;
      errorEl.textContent = "";
      checkPasswordInput(input.value).then((level) => {
        if (btn) btn.disabled = false;
        if (level) {
          setAccess(level);
          closeOverlay();
          onResolved();
        } else {
          errorEl.textContent = "Falsches Passwort — bitte erneut versuchen.";
          input.value = "";
          input.focus();
        }
      });
    });
    if (guestBtn) guestBtn.addEventListener("click", function () {
      setAccess("guest");
      closeOverlay();
      onResolved();
    });
  }

  /* Wird gezeigt, wenn jemand mit Gast- oder Kolleg:innen-Zugriff einen
     Bereich erreichen will, der für die aktuelle Ebene nicht freigegeben
     ist — bietet weiterhin die Möglichkeit, sich per Passwort
     hochzustufen, statt einfach nur abzuweisen. */
  function showBlockedOverlay(cat, onUpgraded) {
    ensureStyle();
    document.documentElement.classList.add("protect-open");
    const wrap = document.createElement("div");
    wrap.id = "protect-overlay";
    const label = LABELS[cat] || cat;
    wrap.innerHTML =
      '<div class="protect-card">' +
        '<div class="protect-icon">' + LOCK_SVG + "</div>" +
        "<h2>" + label + " ist hier nicht verfügbar</h2>" +
        '<p class="protect-sub">Mit dem passenden Zugangscode kannst du auch diesen Bereich freischalten.</p>' +
        '<form id="protect-form" autocomplete="off">' +
          '<input type="password" id="protect-input" placeholder="Passwort" autofocus />' +
          '<button type="submit" class="protect-submit">Freischalten</button>' +
        "</form>" +
        '<div class="protect-error" id="protect-error"></div>' +
        '<button type="button" class="protect-alt" id="protect-home-btn">Zur Startseite</button>' +
      "</div>";
    document.body.appendChild(wrap);
    const form = wrap.querySelector("#protect-form");
    const input = wrap.querySelector("#protect-input");
    const errorEl = wrap.querySelector("#protect-error");
    const homeBtn = wrap.querySelector("#protect-home-btn");
    setTimeout(() => input.focus(), 30);
    form.addEventListener("submit", function (e) {
      e.preventDefault();
      const btn = form.querySelector("button[type=submit]");
      if (btn) btn.disabled = true;
      errorEl.textContent = "";
      checkPasswordInput(input.value).then((level) => {
        if (btn) btn.disabled = false;
        if (level) {
          setAccess(level);
          closeOverlay();
          onUpgraded();
        } else {
          errorEl.textContent = "Falsches Passwort — bitte erneut versuchen.";
          input.value = "";
          input.focus();
        }
      });
    });
    homeBtn.addEventListener("click", function () {
      location.href = HOME_HREF + "#/";
    });
  }

  /* ---------------------------------------------------------
     Classroom Management -- eigene, echte Anmeldung per Google-Konto
     (Firebase Auth, siehe cm-auth.js), unabhängig vom normalen
     Zugriffslevel oben. Ersetzt das frühere geteilte Lehrkraft-Kennwort:
     jede Lehrkraft bekommt ein eigenes Konto, muss aber erst von Marc
     (Admin) freigeschaltet werden (Warteliste in Firestore). onUnlock
     bekommt { user, status, isAdmin } übergeben, damit z. B. app.js dem
     Admin zusätzlich eine Warteliste zum Freischalten anzeigen kann. */
  let cmAuthReadyPromise = null;
  let CM_AUTH_SRC = "cm-auth.js";
  (function captureCmAuthSrc() {
    const scriptTag = document.currentScript;
    const raw = scriptTag && scriptTag.getAttribute("src");
    if (raw) CM_AUTH_SRC = raw.replace(/protect\.js(?:\?.*)?$/, "cm-auth.js");
  })();
  function loadCmAuth() {
    if (cmAuthReadyPromise) return cmAuthReadyPromise;
    cmAuthReadyPromise = new Promise((resolve, reject) => {
      const s = document.createElement("script");
      s.src = CM_AUTH_SRC;
      s.onload = () => resolve(global.CmAuth);
      s.onerror = reject;
      document.head.appendChild(s);
    });
    return cmAuthReadyPromise;
  }

  function renderCmGateCard(inner) {
    let wrap = document.getElementById("protect-overlay");
    if (!wrap) {
      ensureStyle();
      document.documentElement.classList.add("protect-open");
      wrap = document.createElement("div");
      wrap.id = "protect-overlay";
      document.body.appendChild(wrap);
    }
    wrap.innerHTML = '<div class="protect-card">' + '<div class="protect-icon">' + LOCK_SVG + "</div>" + inner + "</div>";
    return wrap;
  }

  function showCmGoogleSignIn(CmAuth) {
    const wrap = renderCmGateCard(
      "<h2>Classroom Management</h2>" +
        '<p class="protect-sub">Dieser Bereich sammelt deine eigene Unterrichtsorganisation und ist nicht für Lernende gedacht. Melde dich mit deinem Google-Konto an.</p>' +
        '<button type="button" class="protect-submit" id="protect-google-btn">Mit Google anmelden</button>' +
        '<div class="protect-error" id="protect-error"></div>' +
        '<button type="button" class="protect-alt" id="protect-home-btn">Zurück</button>'
    );
    const btn = wrap.querySelector("#protect-google-btn");
    const errorEl = wrap.querySelector("#protect-error");
    btn.addEventListener("click", function () {
      btn.disabled = true;
      errorEl.textContent = "";
      cmFreshLogin = true; /* frische Google-Anmeldung zählt als entsperrt */
      CmAuth.signInWithGoogle().then((res) => {
        if (!res) { cmFreshLogin = false; btn.disabled = false; }
      }).catch((err) => {
        cmFreshLogin = false;
        errorEl.textContent = "Anmeldung fehlgeschlagen (" + ((err && err.message) || err) + ").";
        btn.disabled = false;
      });
      /* Bei Erfolg (Popup) übernimmt der onAuthChange-Listener aus
         guardClassroomManagement automatisch die Weiterleitung zum
         nächsten Schritt -- hier ist nichts weiter zu tun. Bei einer
         Weiterleitung (signInWithRedirect) verlässt die Seite ohnehin
         gleich die aktuelle Ansicht. */
    });
    wrap.querySelector("#protect-home-btn").addEventListener("click", function () {
      closeOverlay();
      location.hash = "#/schule";
    });
  }

  /* ---------------------------------------------------------
     Face ID / Touch ID vor Classroom Management (siehe "passkey" in
     cm-auth.js). Nach 10 Minuten ohne Eingabe wird wieder gesperrt;
     der Stand der Seite bleibt dahinter erhalten.
  --------------------------------------------------------- */
  let cmFreshLogin = false;
  let cmWatch = null;

  function cmLeave() {
    if (!isHomeApp_()) { location.href = HOME_HREF + "#/schule"; return; }
    if (location.hash === "#/schule") { closeOverlay(); return; }
    /* erst wechseln, dann aufdecken -- sonst blitzt der gesperrte Inhalt auf */
    global.addEventListener("hashchange", () => setTimeout(closeOverlay, 0), { once: true });
    location.hash = "#/schule";
  }

  function cmPasskeyGate(CmAuth, info, done) {
    const pk = CmAuth.passkey, uid = info.user.uid;
    if (cmFreshLogin) { cmFreshLogin = false; pk.markOpen(); }
    const go = () => { cmStartWatch(CmAuth, info); done(); };
    if (pk.enabled(uid)) {
      if (pk.isOpen()) go(); else showCmPasskey(CmAuth, info, go);
      return;
    }
    if (isEmbedMode() || pk.later(uid)) { go(); return; }
    pk.supported().then((ok) => {
      if (ok) showCmPasskeyOffer(CmAuth, info, go); else go();
    });
  }

  function showCmPasskey(CmAuth, info, go) {
    const pk = CmAuth.passkey;
    const wrap = renderCmGateCard(
      "<h2>Classroom Management</h2>" +
        '<p class="protect-sub">Gesperrt. Angemeldet als <strong>' + escapeHtmlLocal(info.user.email || "") + "</strong>.</p>" +
        '<button type="button" class="protect-submit" id="protect-pk-btn" data-knopf="kein">Mit ' + pk.name() + " öffnen</button>" +
        '<div class="protect-error" id="protect-error" role="alert"></div>' +
        '<button type="button" class="protect-alt" id="protect-pk-google">Neu mit Google anmelden</button><br>' +
        '<button type="button" class="protect-alt" id="protect-home-btn">Zurück</button>'
    );
    const btn = wrap.querySelector("#protect-pk-btn");
    const errorEl = wrap.querySelector("#protect-error");
    const finish = () => { if (btn.isConnected) go(); };
    btn.addEventListener("click", () => {
      btn.disabled = true;
      errorEl.textContent = "";
      pk.verify().then(finish).catch(() => {
        errorEl.textContent = "Nicht erkannt oder abgebrochen. Bitte noch einmal versuchen.";
        btn.disabled = false;
      });
    });
    wrap.querySelector("#protect-pk-google").addEventListener("click", () => {
      errorEl.textContent = "";
      cmFreshLogin = true;
      CmAuth.signInWithGoogle().then((res) => {
        if (!res) { cmFreshLogin = false; return; }
        /* Gleiches Konto: Firebase meldet keinen Wechsel, daher hier selbst öffnen.
           Anderes Konto: onAuthChange übernimmt (mit eigener Freischaltung). */
        if (res.user && res.user.uid === info.user.uid) { cmFreshLogin = false; pk.markOpen(); finish(); }
      }).catch((err) => {
        cmFreshLogin = false;
        errorEl.textContent = "Anmeldung fehlgeschlagen (" + ((err && err.message) || err) + ").";
      });
    });
    wrap.querySelector("#protect-home-btn").addEventListener("click", cmLeave);
    btn.focus();
  }

  function showCmPasskeyOffer(CmAuth, info, go) {
    const pk = CmAuth.passkey;
    const wrap = renderCmGateCard(
      "<h2>Mit " + pk.name() + " öffnen?</h2>" +
        '<p class="protect-sub">Classroom Management wird dann auf diesem Gerät gesperrt und öffnet sich nur mit ' + pk.name() + " oder deinem Gerätecode. Dein Gesicht oder Fingerabdruck verlässt das Gerät nicht.</p>" +
        '<button type="button" class="protect-submit" id="protect-pk-on" data-knopf="kein">Einrichten</button>' +
        '<div class="protect-error" id="protect-error" role="alert"></div>' +
        '<button type="button" class="protect-alt" id="protect-pk-later">Später</button>'
    );
    const btn = wrap.querySelector("#protect-pk-on");
    btn.addEventListener("click", () => {
      btn.disabled = true;
      wrap.querySelector("#protect-error").textContent = "";
      pk.register(info.user).then(go).catch(() => {
        wrap.querySelector("#protect-error").textContent = "Nicht eingerichtet. Bitte noch einmal versuchen oder „Später“ wählen.";
        btn.disabled = false;
      });
    });
    wrap.querySelector("#protect-pk-later").addEventListener("click", () => { pk.later(info.user.uid, true); go(); });
  }

  function cmStartWatch(CmAuth, info) {
    if (cmWatch) { cmWatch.info = info; return; }
    cmWatch = { info: info };
    const pk = CmAuth.passkey;
    const check = () => {
      const onPage = !isHomeApp_() || location.hash.indexOf("#/schule/faecheruebergreifend") === 0;
      const user = global.firebase && global.firebase.auth().currentUser;
      if (!onPage || !user || user.uid !== cmWatch.info.user.uid || !pk.enabled(user.uid)) return true;
      if (pk.isOpen()) return true;
      if (!document.getElementById("protect-overlay")) {
        showCmPasskey(CmAuth, cmWatch.info, closeOverlay);
        document.documentElement.classList.add("protect-expired");
      }
      return false;
    };
    let last = 0;
    const active = () => {
      if (Date.now() - last < 5000) return;
      if (check() && pk.isOpen()) { last = Date.now(); pk.markOpen(); }
    };
    ["pointerdown", "keydown"].forEach((t) => document.addEventListener(t, active, true));
    document.addEventListener("visibilitychange", check);
    global.addEventListener("pageshow", check);
    setInterval(check, 15000);
  }

  /* Knopf in der Konto-Leiste (app.js): ein- oder ausschalten */
  function initCmPasskeyButton(btn, info) {
    const pk = global.CmAuth && global.CmAuth.passkey;
    if (!btn || !pk || !info) return;
    const label = () => {
      btn.textContent = pk.name() + (pk.enabled(info.user.uid) ? " ausschalten" : " einrichten");
    };
    label();
    pk.supported().then((ok) => { btn.hidden = !ok && !pk.enabled(info.user.uid); });
    btn.addEventListener("click", () => {
      btn.disabled = true;
      const on = pk.enabled(info.user.uid);
      (on ? pk.verify().then(() => { pk.remove(); pk.later(info.user.uid, true); }) : pk.register(info.user))
        .then(label)
        .catch(() => {
          btn.textContent = "Nicht bestätigt – erneut versuchen";
          setTimeout(label, 2600);
        })
        .then(() => { btn.disabled = false; });
    });
  }

  function showCmPending(CmAuth, email) {
    renderCmGateCard(
      "<h2>Zugang wartet auf Freischaltung</h2>" +
        '<p class="protect-sub">Angemeldet als <strong>' + escapeHtmlLocal(email || "") + "</strong>. Marc muss diesen Zugang erst freischalten, bevor Classroom Management nutzbar ist.</p>" +
        '<button type="button" class="protect-alt" id="protect-cm-logout">Abmelden</button>'
    ).querySelector("#protect-cm-logout").addEventListener("click", function () {
      CmAuth.signOut();
    });
  }

  function showCmLoadError(CmAuth, err) {
    renderCmGateCard(
      "<h2>Anmeldung nicht erreichbar</h2>" +
        '<p class="protect-sub">Die Anmeldung für Classroom Management konnte nicht geladen werden (evtl. kein Netzwerkzugriff auf Google/Firebase). Bitte Internetverbindung prüfen und erneut versuchen.</p>' +
        '<div class="protect-error">' + escapeHtmlLocal((err && err.message) || String(err)) + "</div>" +
        '<button type="button" class="protect-submit" id="protect-cm-retry">Erneut versuchen</button>' +
        '<button type="button" class="protect-alt" id="protect-home-btn">Zurück</button>'
    );
    document.getElementById("protect-cm-retry").addEventListener("click", () => location.reload());
    document.getElementById("protect-home-btn").addEventListener("click", () => {
      closeOverlay();
      location.hash = "#/schule";
    });
  }

  /* Blendet einen kurzen "Lädt…"-Zustand ein, solange die erste Antwort
     von Firebase noch aussteht -- verhindert, dass beim Öffnen kurz eine
     leere Fläche zu sehen ist, bevor der eigentliche Anmeldezustand
     feststeht. */
  function showCmLoading() {
    renderCmGateCard("<h2>Classroom Management</h2><p class=\"protect-sub\">Lädt…</p>");
  }

  function guardClassroomManagement(onUnlock) {
    showCmLoading();
    loadCmAuth()
      .then((CmAuth) => {
        CmAuth.completeRedirectSignIn()
          .catch(() => {})
          .then(() => {
            CmAuth.onAuthChange((info) => {
              if (!info) {
                showCmGoogleSignIn(CmAuth);
                return;
              }
              if (info.error) {
                showCmLoadError(CmAuth, info.error);
                return;
              }
              if (info.status === "approved") {
                cmPasskeyGate(CmAuth, info, () => {
                  closeOverlay();
                  onUnlock(info);
                });
                return;
              }
              showCmPending(CmAuth, info.user.email);
            });
          });
      })
      .catch((err) => showCmLoadError(null, err));
  }

  /* Wird gezeigt, wenn ein Werkzeug über einen gültigen Kursmappen- oder
     Vertretungsstunden-Link erreicht wird, aber selbst nicht Teil dieser
     Auswahl ist (z. B. Adresse von Hand geändert). */
  function showNotIncludedOverlay(s) {
    ensureStyle();
    document.documentElement.classList.add("protect-open");
    const wrap = document.createElement("div");
    wrap.id = "protect-overlay";
    const backHash = s.mode === "vertretung" ? "#/vertretung" : "#/kursmappe";
    wrap.innerHTML =
      '<div class="protect-card">' +
        '<div class="protect-icon">' + LOCK_SVG + "</div>" +
        "<h2>Nicht Teil dieser Freigabe</h2>" +
        '<p class="protect-sub">Dieses Werkzeug gehört nicht zur aktuell freigegebenen Auswahl.</p>' +
        '<button type="button" class="protect-submit" id="protect-back-btn">Zurück</button>' +
      "</div>";
    document.body.appendChild(wrap);
    wrap.querySelector("#protect-back-btn").addEventListener("click", function () {
      location.href = HOME_HREF + shareQueryString() + backHash;
    });
  }

  function showBanner(text) {
    if (document.querySelector(".protect-banner")) return;
    const b = document.createElement("div");
    b.className = "protect-banner";
    b.textContent = text;
    document.body.appendChild(b);
  }

  function clearBanner() {
    const b = document.querySelector(".protect-banner");
    if (b) b.remove();
  }

  /* Mehrspieler-Spiele (PeerJS): Mitspielende kommen meist per Link oder
     Raumcode und haben kein Passwort. Statt Login/Gast (Gast reicht für
     Freizeit nicht) gibt es hier EINEN Klick „Mitspielen“. Er gilt nur für
     diese Seite und nur für diesen Tab (sessionStorage) – der übrige
     Zugriff auf buildspace bleibt geschützt. */
  const MULTIPLAYER_FILES = [
    "pummelparty.html",
    "wizard-kartenspiel.html",
    "nachtwache.html",
    "klecks-wache.html",
    "koordinaten-schiffe.html",
    "funktionsleiter.html",
    "gleichungs-waage.html",
    "minigolf-winkel.html",
    "escape-room-baukasten-3d.html",
    "kart-krawall.html",
    "blockwerk.html",
    "vokabel-arena.html",
    "kopfrechen-quiz.html",
    "zahlen-detektiv.html",
    "flaechen-fuchs.html",
    "gleichungs-duell.html",
    "prozent-rennen.html",
    "jelly-rush.html",
    "millionenquiz.html",
    "turnier-arena.html",
    "spielesalon.html",
    "lernwerk.html",
    "kritzelei.html",
    "hitwerk.html",
    "placemat.html",
    "stundenblick.html",
    "minispiele.html",
    "lueckenlos.html",
    "sprudelsturm.html",
    "kalthafen.html"
  ];
  function isMultiplayerPage_() { return MULTIPLAYER_FILES.indexOf(currentPageFile()) !== -1; }
  function joinKey_() { return "buildspace_join_" + currentPageFile(); }
  function joinGranted() {
    try { return sessionStorage.getItem(joinKey_()) === "1"; } catch (e) { return false; }
  }
  function showJoinOverlay(onJoin, onLogin) {
    ensureStyle();
    document.documentElement.classList.add("protect-open");
    const wrap = document.createElement("div");
    wrap.id = "protect-overlay";
    wrap.setAttribute("role", "dialog");
    wrap.setAttribute("aria-modal", "true");
    wrap.setAttribute("aria-labelledby", "protect-join-h");
    wrap.innerHTML =
      '<div class="protect-card">' +
        "<h2 id=\"protect-join-h\">Mehrspieler-Spiel</h2>" +
        '<p class="protect-sub">Du wurdest zu einem Spiel eingeladen? Tippe auf „Mitspielen“ – ein Passwort brauchst du nicht.</p>' +
        '<button type="button" class="protect-submit" id="protect-join-btn" style="width:100%;min-height:52px;font-size:17px">Mitspielen</button>' +
        '<button type="button" class="protect-alt" id="protect-join-login">Mit Passwort anmelden</button>' +
      "</div>";
    document.body.appendChild(wrap);
    const b = wrap.querySelector("#protect-join-btn");
    setTimeout(function () { b.focus(); }, 30);
    b.addEventListener("click", function () {
      try { sessionStorage.setItem(joinKey_(), "1"); } catch (e) {}
      closeOverlay();
      onJoin();
    });
    wrap.querySelector("#protect-join-login").addEventListener("click", function () {
      closeOverlay();
      onLogin();
    });
  }

  /* Zeitlich begrenzte Freigaben müssen auch ABLAUFEN, wenn die Seite schon offen ist
     (Tab bleibt im Hintergrund, iPad schläft, Spiel läuft weiter). Deshalb nicht nur beim
     Laden prüfen: Ein Timer genau zum Ablaufzeitpunkt plus eine Kontrolle alle 15 Sekunden
     und beim Zurückkehren in den Tab/auf die Seite (Zeitgeber ruhender Tabs sind unzuverlässig).
     Nach Ablauf wird die Seite ausgeblendet und die Anmeldung mit Hinweis „abgelaufen“ gezeigt. */
  let shareWatch_ = null;
  function stopShareWatch_() {
    if (!shareWatch_) return;
    clearTimeout(shareWatch_.t); clearInterval(shareWatch_.i);
    document.removeEventListener("visibilitychange", shareWatch_.f);
    window.removeEventListener("pageshow", shareWatch_.f);
    window.removeEventListener("focus", shareWatch_.f);
    shareWatch_ = null;
  }
  function watchShareExpiry_(s, cat, onUnlock, labelFor) {
    if (!s || !s.exp || s.mode === "vertretung") return;
    function check() {
      if (nowMs() > s.exp) {
        stopShareWatch_();
        /* Anmeldung mit Hinweis „abgelaufen“ zeigen; ist darüber eine Anmeldung (Passwort/Gast)
           vorhanden, bleibt die Seite offen. Sonst Tool/Spiel dahinter ausblenden. */
        guard(cat, onUnlock, true);
        if (document.getElementById("protect-overlay")) document.documentElement.classList.add("protect-expired");
        return;
      }
      try { showBanner(labelFor({ mode: s.mode, title: s.title, exp: s.exp })); } catch (e) {}
    }
    shareWatch_ = {
      t: setTimeout(check, Math.min(Math.max(0, s.exp - nowMs()) + 400, 2147000000)),
      i: setInterval(check, 15000),
      f: check
    };
    document.addEventListener("visibilitychange", shareWatch_.f);
    window.addEventListener("pageshow", shareWatch_.f);
    window.addEventListener("focus", shareWatch_.f);
  }

  /* cat ist optional: ohne Kategorie (z. B. die Startseite) reicht
     irgendeine Anmeldung (Passwort, Kolleg:innen-Kennwort ODER Gast);
     mit Kategorie muss diese zusätzlich für die aktuelle Zugriffs-Ebene
     erlaubt sein. */
  function guard(cat, onUnlock, skipJoin) {
    ensureStyle();
    clearBanner();

    const s = shareStatus(cat);
    stopShareWatch_();
    document.documentElement.classList.remove("protect-expired");
    if (s.active && s.valid && s.applies) {
      document.documentElement.classList.add("share-mode");
      const labelFor = function (st) {
        return st.mode === "vertretung"
          ? "Vertretungsstunde — Zugriff ohne Anmeldung."
          : st.mode === "posts"
          ? "Kursmappe" + (st.title ? " „" + st.title + "“" : "") + " — noch " + fmtRemaining(st.exp) + " gültig."
          : "Freigegeben zum Lernen — noch " + fmtRemaining(st.exp) + " gültig. Läuft danach automatisch ab.";
      };
      showBanner(labelFor(s));
      onUnlock();
      watchShareExpiry_(s, cat, onUnlock, labelFor);
      return;
    }
    if (s.active && s.valid && !s.applies) {
      showNotIncludedOverlay(s);
      return;
    }
    document.documentElement.classList.remove("share-mode");

    if (!skipJoin && isMultiplayerPage_() && !(getAccess() && categoryAllowedForAccess(cat, getAccess()))) {
      if (joinGranted()) { onUnlock(); return; }
      showJoinOverlay(onUnlock, function () { guard(cat, onUnlock, true); });
      return;
    }

    const access = getAccess();
    if (access) {
      if (categoryAllowedForAccess(cat, access)) {
        onUnlock();
      } else {
        showBlockedOverlay(cat, onUnlock);
      }
      return;
    }
    showLoginOverlay(s.active && !s.valid, function () {
      if (categoryAllowedForAccess(cat, getAccess())) {
        onUnlock();
      } else {
        showBlockedOverlay(cat, onUnlock);
      }
    });
  }

  function shareLinkFor(cat, minutes) {
    const exp = nowMs() + minutes * 60000;
    const url = new URL(location.href);
    url.searchParams.set("share", "1");
    url.searchParams.set("exp", String(exp));
    if (cat) url.searchParams.set("cat", cat);
    return url.toString();
  }

  /* Der QR-Code wird als <img> aus einem <canvas> gezeichnet, nicht (mehr)
     als per innerHTML eingefügtes <svg>. Grund: Auf Safari (iOS/iPadOS/
     macOS) blieb ein per innerHTML eingefügtes SVG innerhalb dieses
     position:fixed + backdrop-filter Fensters bei manchen Nutzenden
     unsichtbar -- ein bekannter, hartnäckiger WebKit-Darstellungsfehler,
     der sich nicht zuverlässig erzwingen ließ. Ein ganz normales <img>
     mit eingebettetem Bild kennt dieses Problem nicht -- exakt dieselbe
     Zeichenmethode (modulweise über isDark/getModuleCount) wird bereits
     erfolgreich beim iOS-Druck-Handzettel (buildHandoutCanvas) verwendet. */
  /* Statt eine fehlgeschlagene QR-Erzeugung stillschweigend leer zu lassen
     (was aus der Ferne kaum zu diagnostizieren ist), wird jetzt ein kurzer,
     dezenter Hinweis samt Fehlermeldung angezeigt und zusätzlich in die
     Konsole geloggt -- damit ein evtl. abweichendes Verhalten auf einzelnen
     Geräten (z. B. eingeschränkte/verwaltete iPads) sich beim nächsten Mal
     konkret benennen lässt, statt nur "geht nicht" zu sein. */
  function showQrFallback(container, reason) {
    try { console.error("QR-Code konnte nicht erzeugt werden:", reason); } catch (e) {}
    container.innerHTML =
      '<div style="font-size:11px;color:#a33;text-align:center;padding:6px 4px;line-height:1.4;">' +
      "QR-Code konnte hier nicht angezeigt werden" +
      (reason ? " (" + String(reason).slice(0, 120) + ")" : "") +
      ". Bitte den Link oben verwenden.</div>";
  }

  /* Rückmeldung eines Nutzenden ("QR-Bibliothek nicht geladen") zeigt: Das
     ursprüngliche <script defer src="qrcode-generator.js"> schlägt auf
     manchen Geräten/Netzwerken (z. B. schwaches Schul-WLAN) offenbar ganz
     fehl -- reines Warten (siehe retriesLeft unten) hilft dann nicht, weil
     window.qrcode nie gesetzt wird. Als letzter Versuch wird die Datei
     hier deshalb aktiv per neuem <script>-Tag (mit Cache-Buster) erneut
     angefordert, bevor endgültig aufgegeben wird. Der ursprüngliche Pfad
     wird vom bereits vorhandenen (ggf. fehlgeschlagenen) Script-Tag
     übernommen, damit das auch in Unterordnern (z. B. strafenkasse/)
     korrekt funktioniert. */
  let qrLibReloadAttempted = false;
  function reloadQrLibrary(callback) {
    try {
      const existing = document.querySelector('script[src*="qrcode-generator.js"]');
      const baseSrc = existing ? existing.src.split("?")[0] : "qrcode-generator.js";
      const script = document.createElement("script");
      script.src = baseSrc + "?retry=" + Date.now();
      script.onload = () => callback(typeof global.qrcode === "function");
      script.onerror = () => callback(false);
      document.head.appendChild(script);
    } catch (e) {
      callback(false);
    }
  }

  function renderQrCode(container, text, retriesLeft) {
    if (!container) return;
    if (typeof global.qrcode !== "function") {
      /* Sehr langsames Netzwerk kann dazu führen, dass qrcode-generator.js
         (per <script defer>) beim Öffnen des Dialogs noch nicht fertig
         geladen ist -- statt sofort aufzugeben, kurz erneut versuchen. */
      if (retriesLeft === undefined) retriesLeft = 15;
      if (retriesLeft > 0) {
        global.setTimeout(() => renderQrCode(container, text, retriesLeft - 1), 200);
        return;
      }
      if (!qrLibReloadAttempted) {
        qrLibReloadAttempted = true;
        reloadQrLibrary((ok) => {
          if (ok) {
            renderQrCode(container, text, 0);
          } else {
            showQrFallback(container, "QR-Bibliothek konnte auch beim erneuten Laden nicht abgerufen werden");
          }
        });
        return;
      }
      showQrFallback(container, "QR-Bibliothek nicht geladen");
      return;
    }
    try {
      const qr = global.qrcode(0, "M");
      qr.addData(text);
      qr.make();
      const moduleCount = qr.getModuleCount();
      const cellSize = 6;
      const margin = 8;
      const scale = 2;
      const size = moduleCount * cellSize + margin * 2;
      const canvas = document.createElement("canvas");
      canvas.width = size * scale;
      canvas.height = size * scale;
      const ctx = canvas.getContext("2d");
      ctx.scale(scale, scale);
      ctx.fillStyle = "#ffffff";
      ctx.fillRect(0, 0, size, size);
      ctx.fillStyle = "#000000";
      for (let r = 0; r < moduleCount; r += 1) {
        for (let c = 0; c < moduleCount; c += 1) {
          if (qr.isDark(r, c)) {
            ctx.fillRect(margin + c * cellSize, margin + r * cellSize, cellSize, cellSize);
          }
        }
      }
      const dataUrl = canvas.toDataURL("image/png");
      if (!dataUrl || dataUrl === "data:," || dataUrl.indexOf("data:image/png") !== 0) {
        /* Manche eingeschränkten/verwalteten Browser (z. B. Geräte-Profile
           mit deaktivierter Canvas-Auslese gegen Fingerprinting) liefern
           hier stillschweigend ein leeres oder ungültiges Ergebnis statt
           eines Fehlers -- das muss explizit geprüft werden. */
        showQrFallback(container, "Canvas liefert kein Bild (evtl. Geräte-Einschränkung)");
        return;
      }
      const img = document.createElement("img");
      img.width = size;
      img.height = size;
      img.alt = "QR-Code";
      img.onerror = () => showQrFallback(container, "Bild konnte nicht geladen werden");
      img.src = dataUrl;
      container.innerHTML = "";
      container.appendChild(img);
    } catch (e) {
      showQrFallback(container, (e && e.message) || e);
    }
  }

  /* ---------------------------------------------------------
     Handzettel drucken -- auf iOS/iPadOS als Startbildschirm-App
     (navigator.standalone === true) öffnet window.print() KEINEN Dialog:
     Es fehlt schlicht die Safari-Oberfläche, die den Druckdialog anzeigen
     würde -- eine Apple-Einschränkung, die sich seitenseitig nicht beheben
     lässt (window.print() liefert dort keinen Fehler, tut aber nichts).
     In der normalen Safari (Browser-Tab), auf dem Desktop und in
     installierten Android/Desktop-PWAs funktioniert window.print() dagegen
     ganz normal -- daher wird NUR für den iOS-Startbildschirm-Fall
     umgeschaltet: Der Handzettel wird stattdessen als Bild gezeichnet und
     über das native "Teilen"-Menü angeboten, von wo aus sich per AirPrint
     drucken oder das Bild in Fotos/Dateien sichern lässt.
  --------------------------------------------------------- */
  function isIosHomeScreenApp() {
    try {
      return global.navigator.standalone === true;
    } catch (e) {
      return false;
    }
  }

  function wrapCanvasLines(ctx, text, maxWidth) {
    const words = String(text).split(/\s+/).filter(Boolean);
    const lines = [];
    let current = "";
    for (let i = 0; i < words.length; i += 1) {
      const test = current ? current + " " + words[i] : words[i];
      if (current && ctx.measureText(test).width > maxWidth) {
        lines.push(current);
        current = words[i];
      } else {
        current = test;
      }
    }
    if (current) lines.push(current);
    return lines;
  }

  const HANDOUT_FONT_STACK = "-apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif";

  /* Zeichnet Titel, Hinweistext, Liste und QR-Code direkt als Pixel auf ein
     <canvas> -- der QR-Code wird dabei modulweise selbst gezeichnet (isDark/
     getModuleCount aus qrcode-generator.js), nicht als SVG/Bild eingefügt,
     damit keine (auf älterem WebKit bekannte) Canvas-Sicherheitsprobleme mit
     eingebetteten SVG-Bildern auftreten können. */
  function buildHandoutCanvas(opts) {
    const title = opts.title || "";
    const meta = opts.meta || "";
    const items = opts.items || [];
    const qrText = opts.qrText || "";

    const scale = 2;
    const width = 900;
    const padding = 50;
    const maxTextWidth = width - padding * 2;
    const titleFont = "700 40px " + HANDOUT_FONT_STACK;
    const metaFont = "22px " + HANDOUT_FONT_STACK;
    const itemFont = "24px " + HANDOUT_FONT_STACK;
    const titleLineHeight = 50, metaLineHeight = 30, itemLineHeight = 34, itemGap = 8;

    const measure = document.createElement("canvas").getContext("2d");
    measure.font = titleFont;
    const titleLines = wrapCanvasLines(measure, title, maxTextWidth);
    measure.font = metaFont;
    const metaLines = meta ? wrapCanvasLines(measure, meta, maxTextWidth) : [];
    measure.font = itemFont;
    const itemLineGroups = items.map((it) => wrapCanvasLines(measure, "•  " + it, maxTextWidth - 20));

    let qrProbe = null, qrModuleCount = 0, qrSize = 0;
    const qrCellSize = 8, qrMargin = 20;
    if (qrText && typeof global.qrcode === "function") {
      try {
        qrProbe = global.qrcode(0, "M");
        qrProbe.addData(qrText);
        qrProbe.make();
        qrModuleCount = qrProbe.getModuleCount();
        qrSize = qrModuleCount * qrCellSize + qrMargin * 2;
      } catch (e) {
        qrProbe = null;
      }
    }

    let contentHeight = padding + titleLines.length * titleLineHeight;
    if (metaLines.length) contentHeight += 14 + metaLines.length * metaLineHeight;
    if (itemLineGroups.length) {
      contentHeight += 26;
      itemLineGroups.forEach((lines) => { contentHeight += lines.length * itemLineHeight + itemGap; });
    }
    if (qrSize) contentHeight += 30 + qrSize;
    contentHeight += padding;

    const canvas = document.createElement("canvas");
    canvas.width = width * scale;
    canvas.height = contentHeight * scale;
    const ctx = canvas.getContext("2d");
    ctx.scale(scale, scale);
    ctx.textBaseline = "top";
    ctx.fillStyle = "#ffffff";
    ctx.fillRect(0, 0, width, contentHeight);

    let cy = padding;
    ctx.fillStyle = "#1D1D1F";
    ctx.font = titleFont;
    titleLines.forEach((line) => { ctx.fillText(line, padding, cy); cy += titleLineHeight; });

    if (metaLines.length) {
      cy += 14;
      ctx.fillStyle = "#46464b";
      ctx.font = metaFont;
      metaLines.forEach((line) => { ctx.fillText(line, padding, cy); cy += metaLineHeight; });
    }

    if (itemLineGroups.length) {
      cy += 26;
      ctx.fillStyle = "#1D1D1F";
      ctx.font = itemFont;
      itemLineGroups.forEach((lines) => {
        lines.forEach((line, idx) => { ctx.fillText(line, padding + (idx === 0 ? 0 : 20), cy); cy += itemLineHeight; });
        cy += itemGap;
      });
    }

    if (qrSize && qrProbe) {
      cy += 30;
      const qx = (width - qrSize) / 2;
      ctx.fillStyle = "#000000";
      for (let r = 0; r < qrModuleCount; r += 1) {
        for (let c = 0; c < qrModuleCount; c += 1) {
          if (qrProbe.isDark(r, c)) {
            ctx.fillRect(qx + qrMargin + c * qrCellSize, cy + qrMargin + r * qrCellSize, qrCellSize, qrCellSize);
          }
        }
      }
    }

    return canvas;
  }

  function shareOrDownloadCanvas(canvas, filename, shareTitle) {
    canvas.toBlob((blob) => {
      if (!blob) return;
      let file = null;
      try { file = new global.File([blob], filename, { type: "image/png" }); } catch (e) { file = null; }
      if (file && global.navigator.canShare && global.navigator.canShare({ files: [file] })) {
        global.navigator.share({ files: [file], title: shareTitle || "" }).catch(() => {});
        return;
      }
      const url = URL.createObjectURL(blob);
      const a = document.createElement("a");
      a.href = url;
      a.download = filename;
      document.body.appendChild(a);
      a.click();
      a.remove();
      setTimeout(() => URL.revokeObjectURL(url), 4000);
      alert('Der Handzettel wurde als Bild gespeichert. Zum Drucken: Bild öffnen und über "Teilen" → "Drucken" auswählen.');
    }, "image/png");
  }

  /* Gemeinsamer Einstiegspunkt für alle Drucken-Knöpfe: normal einfach
     window.print(), nur auf iOS-Startbildschirm-Apps stattdessen der
     Bild+Teilen-Weg (siehe Kommentar oben bei isIosHomeScreenApp). */
  function printPosterOnly() {
    const root = document.documentElement;
    root.classList.add("protect-poster-printing");
    const done = function () { root.classList.remove("protect-poster-printing"); global.removeEventListener("afterprint", done); };
    global.addEventListener("afterprint", done);
    global.print();
    /* Safari feuert afterprint nicht immer – nach dem (blockierenden) Dialog trotzdem aufräumen */
    setTimeout(done, 1500);
  }

  function printHandout(opts) {
    if (!isIosHomeScreenApp()) {
      printPosterOnly();
      return;
    }
    try {
      const canvas = buildHandoutCanvas(opts || {});
      shareOrDownloadCanvas(canvas, (opts && opts.filename) || "handzettel.png", (opts && opts.title) || "buildspace");
    } catch (e) {
      printPosterOnly();
    }
  }

  function openShareModal(cat) {
    ensureStyle();
    const wrap = document.createElement("div");
    wrap.id = "protect-share-modal";
    wrap.innerHTML =
      '<div class="protect-card">' +
        '<div class="protect-icon"><svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="18" cy="5" r="2.5"/><circle cx="6" cy="12" r="2.5"/><circle cx="18" cy="19" r="2.5"/><path d="M8.2 10.8l7.6-4.4M8.2 13.2l7.6 4.4"/></svg></div>' +
        "<h2>Für Lernende freigeben</h2>" +
        '<p class="protect-sub">Erzeuge einen Link, der diese Seite ohne Anmeldung öffnet — automatisch zeitlich begrenzt.</p>' +
        '<div class="protect-minutes-row">' +
          '<input type="number" id="protect-minutes" min="1" max="1440" step="1" value="30" inputmode="numeric" />' +
          '<span class="protect-minutes-suffix">Minuten gültig</span>' +
        "</div>" +
        '<div class="protect-minutes-presets">' +
          '<button type="button" class="protect-preset-btn" data-min="15">15</button>' +
          '<button type="button" class="protect-preset-btn" data-min="30">30</button>' +
          '<button type="button" class="protect-preset-btn" data-min="45">45</button>' +
          '<button type="button" class="protect-preset-btn" data-min="90">90</button>' +
          '<button type="button" class="protect-preset-btn" data-min="180">180</button>' +
        "</div>" +
        '<button class="protect-submit" id="protect-make-link" style="width:100%;">Link erstellen</button>' +
        '<div id="protect-link-area" style="display:none; margin-top:14px; text-align:left;">' +
          '<div class="protect-link-row">' +
            '<input type="text" id="protect-link-out" readonly />' +
            '<button class="protect-copy-btn" id="protect-copy-btn">Kopieren</button>' +
          "</div>" +
          '<div class="protect-error" id="protect-copy-msg" style="color:#2F6F4F;"></div>' +
          '<div class="protect-qr-wrap" id="protect-qr-wrap"></div>' +
          '<p class="protect-qr-hint">QR-Code scannen, um den Link direkt zu öffnen.</p>' +
        "</div>" +
        '<button class="protect-close" id="protect-close-btn">Schließen</button>' +
        legalLinksHtml() +
      "</div>";
    document.body.appendChild(wrap);
    wrap.addEventListener("click", (e) => { if (e.target === wrap) wrap.remove(); });
    wrap.querySelector("#protect-close-btn").addEventListener("click", () => wrap.remove());
    wrap.querySelectorAll(".protect-preset-btn").forEach((btn) => {
      btn.addEventListener("click", () => {
        wrap.querySelector("#protect-minutes").value = btn.dataset.min;
      });
    });
    wrap.querySelector("#protect-make-link").addEventListener("click", () => {
      const minutesInput = wrap.querySelector("#protect-minutes");
      let minutes = Math.round(Number(minutesInput.value));
      if (!minutes || minutes < 1) minutes = 30;
      if (minutes > 1440) minutes = 1440;
      minutesInput.value = String(minutes);
      const link = shareLinkFor(cat, minutes);
      const out = wrap.querySelector("#protect-link-out");
      out.value = link;
      wrap.querySelector("#protect-link-area").style.display = "block";
      out.focus(); out.select();
      wrap.querySelector("#protect-copy-msg").textContent = "";
      renderQrCode(wrap.querySelector("#protect-qr-wrap"), link);
    });
    wrap.querySelector("#protect-copy-btn").addEventListener("click", async () => {
      const out = wrap.querySelector("#protect-link-out");
      const msg = wrap.querySelector("#protect-copy-msg");
      try {
        await navigator.clipboard.writeText(out.value);
        msg.textContent = "Link kopiert!";
      } catch (e) {
        out.select();
        try { document.execCommand("copy"); msg.textContent = "Link kopiert!"; }
        catch (e2) { msg.textContent = "Bitte manuell kopieren."; }
      }
    });
  }

  /* ---------------------------------------------------------
     Gemeinsamer Rahmen für alle Tool-Seiten: Zurück-Link zur Startseite
     (oben links) und "QR-Aushang" (unten rechts über dem Freigabe-Knopf).
     Beides wird hier einmal für alle Seiten eingebaut, die protect.js mit
     data-category einbinden — einzelne Tools brauchen dafür keinen eigenen
     Code. Im Einbettungsmodus (?embed=1) und beim Drucken ausgeblendet.
  --------------------------------------------------------- */
  function toolTitle() {
    const t = (document.title || "buildspace").replace(/\s*[–—|-]\s*buildspace\s*$/i, "").trim();
    return t || "buildspace";
  }

  /* Wohin "Zurück" führt: normal auf die Startseite; innerhalb einer
     Freigabe zurück in die freigegebene Ansicht (Kursmappe, Vertretung
     oder Kategorie), samt Freigabe-Parametern — sonst würde die Freigabe
     auf der Startseite verloren gehen. */
  function backHref() {
    const s = getShareParams();
    if (s.active && s.vertretung) return HOME_HREF + "?vertretung=1#/vertretung";
    if (s.active && s.posts) return HOME_HREF + shareQueryString() + "#/kursmappe";
    if (s.active && s.cat) return HOME_HREF + shareQueryString() + "#/" + s.cat;
    return HOME_HREF;
  }

  function addBackLink() {
    if (isEmbedMode() || document.getElementById("protect-back-link")) return;
    ensureStyle();
    const a = document.createElement("a");
    a.id = "protect-back-link";
    a.className = "protect-back";
    a.href = backHref();
    a.setAttribute("aria-label", "Zurück zu buildspace");
    a.innerHTML =
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m15 6-6 6 6 6"/></svg>' +
      '<span class="protect-back-label">buildspace</span>';
    document.body.appendChild(a);
  }

  /* Impressum und Datenschutz müssen auf jeder Seite unmittelbar erreichbar sein (§ 5 DDG, Art. 13 DSGVO).
     Darum dauerhaft sichtbar (wird nicht automatisch ausgeblendet), klein unten mittig. */
  /* Impressum/Datenschutz: kein dauerhafter Balken mehr. Die Links stehen klein unten in den
     Fenstern „Für Lernende freigeben“ und „QR-Aushang“; außerdem führt der Zurück-Link mit
     einem Tipp zur Startseite, deren Fußzeile Impressum und Datenschutz enthält. */
  function legalLinksHtml() {
    const base = HOME_HREF.replace(/index\.html$/, "");
    return '<p class="protect-legal-mini"><a href="' + base + 'impressum.html">Impressum</a> · <a href="' + base + 'datenschutz.html">Datenschutz</a></p>';
  }

  function addLegalLinks() {
    if (isEmbedMode() || document.getElementById("protect-legal")) return;
    ensureStyle();
    const base = HOME_HREF.replace(/index\.html$/, "");
    const nav = document.createElement("nav");
    nav.id = "protect-legal";
    nav.setAttribute("aria-label", "Rechtliches");
    nav.innerHTML = '<a href="' + base + 'impressum.html">Impressum</a><span aria-hidden="true">·</span><a href="' + base + 'datenschutz.html">Datenschutz</a>';
    document.body.appendChild(nav);
  }

  function ensureQrLib(callback) {
    if (typeof global.qrcode === "function") { callback(); return; }
    const s = document.createElement("script");
    s.src = HOME_HREF.replace(/index\.html$/, "") + "qrcode-generator.js";
    s.onload = function () { callback(); };
    s.onerror = function () { callback(); };
    document.head.appendChild(s);
  }

  function fmtUntil(exp) {
    const d = new Date(exp);
    const pad = (n) => String(n).padStart(2, "0");
    return pad(d.getHours()) + ":" + pad(d.getMinutes()) + " Uhr, " + pad(d.getDate()) + "." + pad(d.getMonth() + 1) + "." + d.getFullYear();
  }

  function posterLinkFor(minutes) {
    const exp = nowMs() + minutes * 60000;
    const out = new URLSearchParams();
    out.set("share", "1");
    out.set("exp", String(exp));
    out.set("posts", currentPageFile());
    out.set("title", toolTitle());
    return { exp: exp, url: location.origin + location.pathname + "?" + out.toString() };
  }

  function openPosterModal() {
    ensureStyle();
    if (document.getElementById("protect-poster-modal")) return;
    const title = toolTitle();
    const wrap = document.createElement("div");
    wrap.id = "protect-poster-modal";
    wrap.setAttribute("role", "dialog");
    wrap.setAttribute("aria-modal", "true");
    wrap.setAttribute("aria-label", "QR-Aushang erstellen");
    wrap.innerHTML =
      '<div class="protect-card protect-poster-card">' +
        '<div class="protect-poster-setup">' +
          "<h2>QR-Aushang erstellen</h2>" +
          '<p class="protect-sub">Ein Blatt mit QR-Code nur für „' + escapeHtmlLocal(title) + '“ — zeitlich begrenzt, ohne Anmeldung nutzbar.</p>' +
          '<div class="protect-minutes-row">' +
            '<input type="number" id="protect-poster-minutes" min="1" max="1440" step="1" value="45" inputmode="numeric" aria-label="Gültigkeit in Minuten" />' +
            '<span class="protect-minutes-suffix">Minuten gültig</span>' +
          "</div>" +
          '<div class="protect-minutes-presets">' +
            '<button type="button" class="protect-preset-btn" data-min="15">15</button>' +
            '<button type="button" class="protect-preset-btn" data-min="45">45</button>' +
            '<button type="button" class="protect-preset-btn" data-min="90">90</button>' +
            '<button type="button" class="protect-preset-btn" data-min="180">180</button>' +
            '<button type="button" class="protect-preset-btn" data-min="1440">24 h</button>' +
          "</div>" +
          '<button type="button" class="protect-submit" id="protect-poster-make">Aushang erstellen</button>' +
        "</div>" +
        '<div class="protect-poster-out" id="protect-poster-out" hidden>' +
          '<div class="protect-poster" id="protect-poster">' +
            '<div class="protect-poster-kicker">buildspace</div>' +
            '<div class="protect-poster-title" id="protect-poster-title"></div>' +
            '<div class="protect-poster-how">QR-Code mit der Kamera scannen und loslegen</div>' +
            '<div class="protect-qr-wrap" id="protect-poster-qr"></div>' +
            '<div class="protect-poster-until" id="protect-poster-until"></div>' +
            '<div class="protect-poster-url" id="protect-poster-url"></div>' +
          "</div>" +
          '<div class="protect-poster-actions">' +
            '<button type="button" class="protect-submit" id="protect-poster-print">Drucken</button>' +
          "</div>" +
        "</div>" +
        '<button type="button" class="protect-close" id="protect-poster-close">Schließen</button>' +
        legalLinksHtml() +
      "</div>";
    document.body.appendChild(wrap);
    const close = () => { wrap.remove(); const b = document.getElementById("protect-poster-btn"); if (b) b.focus(); };
    wrap.addEventListener("click", (e) => { if (e.target === wrap) close(); });
    wrap.querySelector("#protect-poster-close").addEventListener("click", close);
    wrap.addEventListener("keydown", (e) => { if (e.key === "Escape") close(); });
    wrap.querySelectorAll(".protect-preset-btn").forEach((btn) => {
      btn.addEventListener("click", () => { wrap.querySelector("#protect-poster-minutes").value = btn.dataset.min; });
    });
    let current = null;
    wrap.querySelector("#protect-poster-make").addEventListener("click", () => {
      const input = wrap.querySelector("#protect-poster-minutes");
      let minutes = Math.round(Number(input.value));
      if (!minutes || minutes < 1) minutes = 45;
      if (minutes > 1440) minutes = 1440;
      input.value = String(minutes);
      current = posterLinkFor(minutes);
      wrap.querySelector("#protect-poster-title").textContent = title;
      wrap.querySelector("#protect-poster-until").textContent = "Gültig bis " + fmtUntil(current.exp);
      wrap.querySelector("#protect-poster-url").textContent = current.url;
      wrap.querySelector("#protect-poster-out").hidden = false;
      wrap.querySelector(".protect-poster-setup").hidden = true;
      ensureQrLib(() => renderQrCode(wrap.querySelector("#protect-poster-qr"), current.url));
      wrap.querySelector("#protect-poster-print").focus();
    });
    wrap.querySelector("#protect-poster-print").addEventListener("click", () => {
      if (!current) return;
      printHandout({
        title: title,
        meta: "QR-Code scannen und loslegen. Gültig bis " + fmtUntil(current.exp) + ".",
        items: [],
        qrText: current.url,
        filename: "aushang-" + currentPageFile().replace(/\.html$/, "") + ".png"
      });
    });
    const first = wrap.querySelector("#protect-poster-minutes");
    if (first) first.focus();
  }

  function addPosterButton() {
    if (isEmbedMode() || isShareMode() || document.getElementById("protect-poster-btn")) return;
    ensureStyle();
    const btn = document.createElement("button");
    btn.id = "protect-poster-btn";
    btn.type = "button";
    btn.setAttribute("aria-label", "QR-Aushang erstellen");
    btn.innerHTML =
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3.5" y="3.5" width="7" height="7" rx="1.2"/><rect x="13.5" y="3.5" width="7" height="7" rx="1.2"/><rect x="3.5" y="13.5" width="7" height="7" rx="1.2"/><path d="M14 14h2.5v2.5H14zM18.5 14H21M14 19v2M18 18.5h3V21"/></svg>' +
      '<span class="protect-share-label">QR-Aushang</span>';
    btn.addEventListener("click", openPosterModal);
    document.body.appendChild(btn);
  }

  function addShareButton(cat) {
    const existing = document.getElementById("protect-share-btn");
    if (isShareMode()) { if (existing) existing.remove(); return; }
    if (existing) { existing.dataset.cat = cat; return; }
    ensureStyle();
    const btn = document.createElement("button");
    btn.id = "protect-share-btn";
    btn.dataset.cat = cat;
    btn.innerHTML =
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="18" cy="5" r="2.5"/><circle cx="6" cy="12" r="2.5"/><circle cx="18" cy="19" r="2.5"/><path d="M8.2 10.8l7.6-4.4M8.2 13.2l7.6 4.4"/></svg>' +
      '<span class="protect-share-label">Für Lernende freigeben</span>';
    btn.addEventListener("click", () => openShareModal(btn.dataset.cat));
    document.body.appendChild(btn);
  }

  function removeShareButton() {
    const el = document.getElementById("protect-share-btn");
    if (el) el.remove();
  }

  /* ---------------------------------------------------------
     Firebase (lazy) — dasselbe Projekt wie die Kanban-Tools, aber nur
     für Feedback/Bestenlisten. Lädt erst beim ersten tatsächlichen
     Bedarf (Klick), damit einfache Seiten ohne dieses Skript auskommen.
  --------------------------------------------------------- */
  let firebaseReadyPromise = null;
  function loadScriptTag(src) {
    return new Promise((resolve, reject) => {
      const s = document.createElement("script");
      s.src = src;
      s.onload = resolve;
      s.onerror = reject;
      document.head.appendChild(s);
    });
  }
  function loadFirebase() {
    if (firebaseReadyPromise) return firebaseReadyPromise;
    firebaseReadyPromise = loadScriptTag("https://www.gstatic.com/firebasejs/10.13.2/firebase-app-compat.js")
      .then(() =>
        Promise.all([
          loadScriptTag("https://www.gstatic.com/firebasejs/10.13.2/firebase-firestore-compat.js"),
          loadScriptTag("https://www.gstatic.com/firebasejs/10.13.2/firebase-auth-compat.js")
        ])
      )
      .then(() => {
        if (!global.firebase.apps || !global.firebase.apps.length) {
          global.firebase.initializeApp(FIREBASE_CONFIG);
        }
        const db = global.firebase.firestore();
        const auth = global.firebase.auth();
        return new Promise((resolve, reject) => {
          if (auth.currentUser) {
            resolve({ db: db, auth: auth });
            return;
          }
          auth.signInAnonymously()
            .then(() => resolve({ db: db, auth: auth }))
            .catch(reject);
        });
      });
    return firebaseReadyPromise;
  }

  /* ---------------------------------------------------------
     Leises Feedback pro Werkzeug-Seite (👍/👎). Speichert pro Gerät,
     ob schon abgestimmt wurde, damit nicht mehrfach gezählt wird.
  --------------------------------------------------------- */
  function initFeedbackWidget(cat) {
    if (!cat || isEmbedMode()) return;
    const file = currentPageFile();
    const voteKey = "buildspace_feedback_" + file;
    let existingVote = null;
    try { existingVote = localStorage.getItem(voteKey); } catch (e) {}

    const wrap = document.createElement("div");
    wrap.className = "protect-feedback-widget";

    /* docRef ist nur gesetzt, wenn das Speichern der Stimme tatsächlich
       geklappt hat (sonst gäbe es nichts, an das ein Kommentar später per
       update() angehängt werden könnte) — der optionale Kommentar-Link
       erscheint dann still mit, ohne die schnelle 👍/👎-Abstimmung selbst
       zu verlangsamen. */
    function renderThanks(docRef) {
      wrap.innerHTML =
        '<span class="protect-feedback-thanks">Danke für dein Feedback! 🙌</span>' +
        (docRef ? '<button type="button" class="protect-feedback-comment-link" id="protect-fb-comment-link">Kommentar?</button>' : "");
      const link = wrap.querySelector("#protect-fb-comment-link");
      if (link) link.addEventListener("click", () => renderCommentBox(docRef));
    }
    function renderCommentBox(docRef) {
      wrap.innerHTML =
        '<input type="text" class="protect-feedback-comment-input" id="protect-fb-comment-input" placeholder="Kurz sagen, warum? (optional)" maxlength="140">' +
        '<button type="button" class="protect-feedback-btn" id="protect-fb-comment-send" aria-label="Absenden">➤</button>';
      const input = wrap.querySelector("#protect-fb-comment-input");
      setTimeout(() => input.focus(), 20);
      function send() {
        const val = input.value.trim().slice(0, 140);
        wrap.innerHTML = '<span class="protect-feedback-thanks">Danke! 🙌</span>';
        if (val) docRef.update({ comment: val }).catch(() => {});
      }
      wrap.querySelector("#protect-fb-comment-send").addEventListener("click", send);
      input.addEventListener("keydown", (e) => { if (e.key === "Enter") send(); });
    }
    function renderButtons() {
      wrap.innerHTML =
        '<span class="protect-feedback-label">War das hilfreich?</span>' +
        '<button type="button" class="protect-feedback-btn" data-vote="up" aria-label="Hilfreich">👍</button>' +
        '<button type="button" class="protect-feedback-btn" data-vote="down" aria-label="Nicht hilfreich">👎</button>';
      wrap.querySelectorAll(".protect-feedback-btn").forEach((btn) => {
        btn.addEventListener("click", () => {
          const vote = btn.dataset.vote;
          wrap.querySelectorAll(".protect-feedback-btn").forEach((b) => (b.disabled = true));
          loadFirebase()
            .then(({ db }) => db.collection("tool_feedback").add({ tool: file, vote: vote, ts: Date.now() }))
            .then((docRef) => {
              try { localStorage.setItem(voteKey, vote); } catch (e) {}
              renderThanks(docRef);
            })
            .catch(() => {
              /* Fail soft: Firestore-Regeln evtl. noch nicht eingerichtet — die
                 Seite soll dadurch nicht kaputt wirken. Ohne gespeicherte
                 Stimme gibt es auch keinen Kommentar-Link. */
              renderThanks(null);
            });
        });
      });
    }
    if (existingVote) renderThanks(null); else renderButtons();
    document.body.appendChild(wrap);
  }

  /* ---------------------------------------------------------
     Optionale Bestenliste (Highscore) für ausgewählte Lernspiele.
     Selbst eingetragen (Name/Kürzel + Punktzahl) statt automatisch aus
     dem jeweiligen Spiel ausgelesen.
  --------------------------------------------------------- */
  function escapeHtmlLocal(s) {
    return String(s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  }

  function openHighscorePanel(file) {
    if (document.getElementById("protect-highscore-modal")) return;
    ensureStyle();
    const wrap = document.createElement("div");
    wrap.id = "protect-highscore-modal";
    wrap.innerHTML =
      '<div class="protect-card">' +
        '<div class="protect-icon">🏆</div>' +
        "<h2>Bestenliste</h2>" +
        '<p class="protect-sub">Trag deinen Highscore ein — Kürzel reicht.</p>' +
        '<form id="protect-hs-form" autocomplete="off">' +
          '<input type="text" id="protect-hs-name" placeholder="Name/Kürzel" maxlength="16" required />' +
          '<input type="number" id="protect-hs-score" placeholder="Punkte" required />' +
          '<button type="submit" class="protect-submit">Eintragen</button>' +
        "</form>" +
        '<div class="protect-error" id="protect-hs-msg"></div>' +
        '<div id="protect-hs-list" class="protect-hs-list"><p class="protect-hs-loading">Lade Bestenliste …</p></div>' +
        '<button class="protect-close" id="protect-hs-close">Schließen</button>' +
      "</div>";
    document.body.appendChild(wrap);
    wrap.addEventListener("click", (e) => { if (e.target === wrap) wrap.remove(); });
    wrap.querySelector("#protect-hs-close").addEventListener("click", () => wrap.remove());

    function loadList() {
      const listEl = wrap.querySelector("#protect-hs-list");
      loadFirebase()
        .then(({ db }) => db.collection("highscores").where("tool", "==", file).orderBy("score", "desc").limit(10).get())
        .then((snap) => {
          if (snap.empty) {
            listEl.innerHTML = '<p class="protect-hs-loading">Noch keine Einträge — sei der/die Erste!</p>';
            return;
          }
          listEl.innerHTML =
            "<ol>" +
            snap.docs
              .map((d) => {
                const v = d.data();
                return "<li><span>" + escapeHtmlLocal(v.name) + "</span><b>" + escapeHtmlLocal(String(v.score)) + "</b></li>";
              })
              .join("") +
            "</ol>";
        })
        .catch(() => {
          listEl.innerHTML = '<p class="protect-hs-loading">Bestenliste gerade nicht verfügbar.</p>';
        });
    }
    loadList();

    wrap.querySelector("#protect-hs-form").addEventListener("submit", (e) => {
      e.preventDefault();
      const name = wrap.querySelector("#protect-hs-name").value.trim().slice(0, 16);
      const score = Number(wrap.querySelector("#protect-hs-score").value);
      const msg = wrap.querySelector("#protect-hs-msg");
      if (!name || !isFinite(score)) {
        msg.textContent = "Bitte Name und Punktzahl angeben.";
        return;
      }
      loadFirebase()
        .then(({ db }) => db.collection("highscores").add({ tool: file, name: name, score: score, ts: Date.now() }))
        .then(() => {
          msg.textContent = "";
          wrap.querySelector("#protect-hs-form").reset();
          loadList();
        })
        .catch(() => {
          msg.textContent = "Konnte nicht gespeichert werden. Bitte später erneut versuchen.";
        });
    });
  }

  function initHighscoreWidget() {
    if (isEmbedMode()) return;
    const file = currentPageFile();
    if (HIGHSCORE_FILES.indexOf(file) === -1) return;
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "protect-highscore-btn";
    btn.innerHTML = '🏆 <span class="protect-highscore-label">Bestenliste</span>';
    btn.addEventListener("click", () => openHighscorePanel(file));
    document.body.appendChild(btn);
  }

  /* ---------------------------------------------------------
     Update-Hinweis: Ein Deployment kann alte, im Hintergrund
     geladene Seiten mit neuem Code weiterlaufen lassen — ein
     dezenter Hinweis mit manuellem "Aktualisieren" ist hier
     verlässlicher als ein automatischer, überraschender Reload.
     "seenController" unterscheidet den allerersten Kontrollwechsel
     (Erstinstallation) von einem echten späteren Update.
  --------------------------------------------------------- */
  function showUpdateBanner() {
    if (document.getElementById("protect-update-banner")) return;
    const bar = document.createElement("div");
    bar.id = "protect-update-banner";
    bar.className = "protect-update-banner";
    bar.innerHTML = '<span>Neue Version verfügbar.</span><button type="button" id="protect-update-btn">Jetzt aktualisieren</button>';
    document.body.appendChild(bar);
    bar.querySelector("#protect-update-btn").addEventListener("click", () => location.reload());
  }
  function initUpdateBanner() {
    if (!("serviceWorker" in navigator)) return;
    let seenController = navigator.serviceWorker.controller;
    navigator.serviceWorker.addEventListener("controllerchange", () => {
      if (!seenController) {
        seenController = navigator.serviceWorker.controller;
        return;
      }
      showUpdateBanner();
    });
  }

  /* ---------------------------------------------------------
     Installations-Hinweis (PWA): Chrome/Edge feuern "beforeinstallprompt",
     wenn eine Seite die Installationskriterien erfüllt (Manifest + Service
     Worker, hier beides vorhanden). Ein zurückhaltender eigener Hinweis
     statt der browsereigenen (oft übersehenen) Mini-Infoleiste — mit
     "Nicht jetzt", das für 14 Tage nicht erneut nervt.
  --------------------------------------------------------- */
  let deferredInstallPrompt = null;
  function isStandaloneDisplay() {
    try {
      return (
        (global.matchMedia && global.matchMedia("(display-mode: standalone)").matches) ||
        global.navigator.standalone === true
      );
    } catch (e) {
      return false;
    }
  }
  function showInstallBanner() {
    if (document.getElementById("protect-install-banner")) return;
    ensureStyle();
    const bar = document.createElement("div");
    bar.id = "protect-install-banner";
    bar.className = "protect-install-banner";
    bar.innerHTML =
      "<span>📲 buildspace zum Startbildschirm hinzufügen?</span>" +
      '<button type="button" id="protect-install-btn">Installieren</button>' +
      '<button type="button" id="protect-install-dismiss" aria-label="Nicht jetzt">✕</button>';
    document.body.appendChild(bar);
    bar.querySelector("#protect-install-btn").addEventListener("click", () => {
      bar.remove();
      if (!deferredInstallPrompt) return;
      const promptEvent = deferredInstallPrompt;
      deferredInstallPrompt = null;
      promptEvent.prompt();
    });
    bar.querySelector("#protect-install-dismiss").addEventListener("click", () => {
      bar.remove();
      try { localStorage.setItem(INSTALL_DISMISS_KEY, String(nowMs() + 14 * 24 * 60 * 60000)); } catch (e) {}
    });
  }
  function initInstallPrompt() {
    if (isEmbedMode() || isStandaloneDisplay()) return;
    global.addEventListener("beforeinstallprompt", (e) => {
      e.preventDefault();
      let dismissedUntil = 0;
      try { dismissedUntil = Number(localStorage.getItem(INSTALL_DISMISS_KEY) || 0); } catch (e2) {}
      if (dismissedUntil && nowMs() < dismissedUntil) return;
      deferredInstallPrompt = e;
      showInstallBanner();
    });
  }

  /* Blendet die schwebenden Bedienelemente (Zurück, QR-Aushang, Freigabe, Feedback) 10 Sekunden
     nach dem Laden aus. Ein kleiner Knopf unten links blendet sie für weitere 10 Sekunden ein.
     Solange ein Fenster (Freigabe, QR-Aushang) offen ist oder ein Feld Fokus hat, bleibt alles stehen. */
  function initAutoHideUi() {
    const HIDE_MS = 10000;
    const root = document.documentElement;
    let timer = 0;
    let handle = null;
    function busy() {
      if (document.querySelector("#protect-share-modal, #protect-poster-modal, #protect-highscore-modal")) return true;
      const a = document.activeElement;
      return !!(a && a.closest && a.closest(".protect-feedback-widget"));
    }
    function schedule() {
      clearTimeout(timer);
      timer = setTimeout(function () {
        if (busy()) { schedule(); return; }
        root.classList.add("protect-ui-hidden");
      }, HIDE_MS);
    }
    function show() {
      root.classList.remove("protect-ui-hidden");
      schedule();
    }
    handle = document.createElement("button");
    handle.type = "button";
    handle.id = "protect-ui-handle";
    handle.setAttribute("aria-label", "Zurück, QR-Aushang und Feedback einblenden");
    handle.title = "Menü einblenden";
    handle.innerHTML = '<svg width="20" height="20" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><circle cx="5" cy="12" r="2"/><circle cx="12" cy="12" r="2"/><circle cx="19" cy="12" r="2"/></svg>';
    handle.addEventListener("click", show);
    document.body.appendChild(handle);
    schedule();
  }

  /* Anonymer Aufrufzähler (für das Cockpit-Widget „buildspace-Aufrufe“):
     zählt pro Tag und Seite in Firestore page_views/{JJJJ-MM-TT} hoch.
     Keine Cookies, keine Kennung, keine IP-Speicherung. Nicht gezählt wird
     bei „Do Not Track“, mit localStorage bs_nocount = "1" (Cockpit ›
     Einstellungen › Mitteilungen), bei Global Privacy Control und lokal. */
  function countView() {
    try {
      if (!/(^|\.)buildspaceos\.de$/.test(location.hostname)) return;
      if (navigator.doNotTrack === "1" || global.doNotTrack === "1" || navigator.globalPrivacyControl === true) return;
      try { if (localStorage.getItem("bs_nocount") === "1") return; } catch (e) {}
      const file = (location.pathname.split("/").pop() || "index.html").replace(/\.html?$/i, "") || "index";
      const key = "p_" + (file === "index" ? "start" : file).replace(/[^a-zA-Z0-9_]/g, "_").slice(0, 60);
      /* Bewusst KEIN Merker in sessionStorage/localStorage: Für die Reichweitenmessung darf ohne
         Einwilligung nichts auf dem Gerät gespeichert werden (§ 25 TDDDG). Gezählt wird einmal pro Seitenaufruf. */
      if (global.__bsCounted) return; global.__bsCounted = true;
      const d = new Date(), day = d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0");
      const base = "projects/" + FIREBASE_CONFIG.projectId + "/databases/(default)/documents";
      fetch("https://firestore.googleapis.com/v1/" + base + ":commit?key=" + FIREBASE_CONFIG.apiKey, {
        method: "POST", keepalive: true, headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ writes: [{ transform: { document: base + "/page_views/" + day, fieldTransforms: [
          { fieldPath: "total", increment: { integerValue: "1" } },
          { fieldPath: "pages." + key, increment: { integerValue: "1" } }
        ] } }] })
      }).catch(function () {});
    } catch (e) {}
  }

  /* Lädt verwandt.js („Passt dazu“) nach: Knopf mit den passenden Tools aus posts-data.js.
     Nicht auf der Startseite und nicht eingebettet. data-verwandt="0" am protect.js-Tag blendet
     den schwebenden Knopf aus (BuildspaceVerwandt.open() bleibt für einen eigenen Knopf nutzbar). */
  function loadVerwandt(schlicht, ohneKnopf) {
    if (isHomeApp_() || isEmbedMode() || document.getElementById("bs-verwandt-js")) return;
    const s = document.createElement("script");
    s.id = "bs-verwandt-js";
    s.src = HOME_HREF.replace(/index\.html$/, "") + "verwandt.js";
    if (schlicht) s.dataset.schlicht = "1";
    if (ohneKnopf) s.dataset.button = "0";
    /* Erst wenn das Tool selbst fertig geladen ist – der Knopf ist nebensächlich. */
    const los = () => setTimeout(() => {
      if (!document.getElementById(s.id)) document.body.appendChild(s);
    }, 1200);
    if (document.readyState === "complete") los();
    else global.addEventListener("load", los, { once: true });
  }

  function initStandalone() {
    const scriptTag = document.currentScript;
    const cat = scriptTag && scriptTag.dataset && scriptTag.dataset.category;
    /* data-offen="1": Seite ist direkt ohne Kennwort nutzbar (z. B. Strafenkasse für die
       Mannschaften). Der Bereich auf der Startseite bleibt trotzdem geschützt. */
    const offen = !!(scriptTag && scriptTag.dataset && scriptTag.dataset.offen === "1");
    ensureStyle();
    if (isEmbedMode()) document.documentElement.classList.add("embed-mode");
    setTimeout(countView, 1500);
    initUpdateBanner();
    initInstallPrompt();
    function reveal() {
      document.documentElement.classList.add("protect-ready");
      document.documentElement.classList.remove("protect-open");
      if (cat) {
        /* Handball-Anwendungen (Strafenkasse, Anwurf, Hallenplan, Anzeigetafel …) sind keine
           Unterrichts-Tools: dort kein „Für Lernende freigeben“, kein QR-Aushang, keine
           Bewertung, keine Bestenliste und kein Zurück-Link. Impressum/Datenschutz verlinkt
           jede Handball-App selbst ganz unten in ihren Einstellungen. */
        /* data-schlicht="1": eigenständige Apps außerhalb von Handball (z. B. Hitwerk) –
           ebenfalls ohne QR-Aushang, Freigabe, Bewertung, Bestenliste und Zurück-Link. */
        const schlicht = cat === "handball" || !!(scriptTag && scriptTag.dataset && scriptTag.dataset.schlicht === "1");
        if (!schlicht) addShareButton(cat);
        if (!isHomeApp_() && !schlicht) { addBackLink(); addPosterButton(); }
        if (!schlicht) { initFeedbackWidget(cat); initHighscoreWidget(); }
        if (!isHomeApp_() && !isEmbedMode() && !schlicht) initAutoHideUi();
        /* „Passt dazu“: verknüpft jedes Tool automatisch mit den passenden Tools (verwandt.js). */
        /* Nur für Schule – im Bereich Freizeit und Handball bewusst nicht. */
        if (cat !== "handball" && cat !== "freizeit") loadVerwandt(schlicht, !!(scriptTag && scriptTag.dataset && scriptTag.dataset.verwandt === "0"));
      }
      /* Auf der Startseite (app.js) sorgt das dafür, dass die Ordner-
         Kacheln sofort den richtigen Zugriffsstand (voll/Gast/Kolleg:in)
         zeigen, sobald sich jemand gerade neu angemeldet hat. Auf
         einzelnen Werkzeug-Seiten ohne app.js existiert render()
         schlicht nicht. */
      if (isHomeApp_()) global.render();
    }
    function run() { if (offen) reveal(); else guard(cat || null, reveal); }
    if (document.readyState === "loading") {
      document.addEventListener("DOMContentLoaded", run);
    } else {
      run();
    }
  }

  global.Protect = {
    guard: guard,
    getAccess: getAccess,
    isCategoryAllowed: isCategoryAllowed,
    isShareMode: isShareMode,
    isVertretungMode: isVertretungMode,
    isKursmappeMode: isKursmappeMode,
    isEmbedMode: isEmbedMode,
    kursmappeStatus: kursmappeStatus,
    isRouteAllowed: isRouteAllowed,
    shareStatus: shareStatus,
    shareQueryString: shareQueryString,
    kursmappeLinkFor: kursmappeLinkFor,
    addShareButton: addShareButton,
    removeShareButton: removeShareButton,
    openShareModal: openShareModal,
    renderQrCode: renderQrCode,
    printHandout: printHandout,
    loadFirebase: loadFirebase,
    HIGHSCORE_FILES: HIGHSCORE_FILES,
    ensureStyle: ensureStyle,
    closeOverlay: closeOverlay,
    guardClassroomManagement: guardClassroomManagement,
    initCmPasskeyButton: initCmPasskeyButton
  };

  initStandalone();
})(window);
