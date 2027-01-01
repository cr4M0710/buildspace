/* ---------------------------------------------------------
   app.js
   Steuert die Ordner-Navigation. Die Struktur (welche Ordner
   und Unterordner es gibt) steht hier fest; die Beiträge selbst
   kommen aus posts-data.js.

   "Neueste" ist kein echter Ordner mit eigenen Beiträgen,
   sondern wird bei jedem Seitenaufruf neu berechnet: alle
   Beiträge, deren Datum nicht älter als 30 Tage ist, über alle
   Kategorien hinweg, neueste zuerst.
--------------------------------------------------------- */

/* Kleines, wiederverwendetes Set an Glyphen: der Ball (Kreis + Nahtlinien)
   dient sowohl als große Kachel-Reserve als auch als Mini-Symbol, der
   Controller ebenso mit/ohne Schraubenschlüssel-Zusatz. */
const BALL_GLYPH = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><circle cx="12" cy="12" r="8"/><path d="M12 4c2.2 2.6 2.2 12.8 0 16M6.3 7c3 1.4 8.4 1.4 11.4 0M6.3 17c3-1.4 8.4-1.4 11.4 0" stroke-linecap="round"/></svg>';
const CONTROLLER_GLYPH = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="M7 10.5v3M5.5 12h3M15.3 10.8h.01M17.3 12.8h.01M15.8 14.8h.01M17.8 10.8h.01"/><path d="M7.5 7.5h9A4 4 0 0 1 20.4 12l-.6 3.7a2.3 2.3 0 0 1-4.1 1L15 15.7H9l-.7 1a2.3 2.3 0 0 1-4.1-1L3.6 12A4 4 0 0 1 7.5 7.5z"/></svg>';
const WRENCH_GLYPH = '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M20.6 8.7a4.6 4.6 0 0 1-6 5.1l-6.6 6.6-2.4-2.4 6.6-6.6a4.6 4.6 0 0 1 5.1-6l-3 3 2.3 2.3 3-3z"/></svg>';
const STAR_GLYPH = '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M12 2.5l2.97 6.19 6.83.82-5.03 4.66 1.36 6.76L12 17.77l-6.13 3.16 1.36-6.76-5.03-4.66 6.83-.82z"/></svg>';
/* Ungefüllte Variante desselben Sterns fürs Favoriten-Symbol auf jeder
   Karte — gefüllt = gemerkt, umrandet = (noch) nicht gemerkt. */
const STAR_OUTLINE_GLYPH = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linejoin="round"><path d="M12 2.5l2.97 6.19 6.83.82-5.03 4.66 1.36 6.76L12 17.77l-6.13 3.16 1.36-6.76-5.03-4.66 6.83-.82z"/></svg>';
const BOOK_GLYPH = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><path d="M12 6.2c-1.7-1.3-3.9-2-6.3-2-.9 0-1.8.1-2.7.3v12.6c.9-.2 1.8-.3 2.7-.3 2.4 0 4.6.7 6.3 2m0-12.6c1.7-1.3 3.9-2 6.3-2 .9 0 1.8.1 2.7.3v12.6c-.9-.2-1.8-.3-2.7-.3-2.4 0-4.6.7-6.3 2m0-12.6v12.6"/></svg>';
/* Schloss-Symbol für ausgegraute Ordner-Kacheln, die im Gast-Zugriff
   nicht nutzbar sind (siehe renderTopLevel). */
const LOCK_GLYPH = '<svg viewBox="0 0 24 24" width="13" height="13" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="4.5" y="10.5" width="15" height="9.5" rx="2.5"/><path d="M8 10.5V7.2a4 4 0 0 1 8 0v3.3"/></svg>';

/* Große Kachel-Icons (Startseite, Ordner-Übersicht) — anschaulich statt
   abstrakt: Stern, aufgeschlagenes Buch, das echte HSG-Wettenberg-Logo
   und Controller+Schraubenschlüssel für Gaming & Werkstatt. */
const ICONS = {
  neueste: STAR_GLYPH,
  schule: BOOK_GLYPH,
  handball: '<img src="strafenkasse/hsg-logo.png" alt="HSG Wettenberg" class="folder-icon-img">',
  freizeit: `<span class="icon-duo">${CONTROLLER_GLYPH}<span class="icon-duo-badge">${WRENCH_GLYPH}</span></span>`
};

/* Kleine Symbole neben jedem einzelnen Beitrag in den Listen — vereinfachte
   Varianten, die auch im Miniaturformat klar erkennbar bleiben. */
const MINI_ICONS = {
  neueste: STAR_GLYPH,
  schule: BOOK_GLYPH,
  handball: BALL_GLYPH,
  freizeit: CONTROLLER_GLYPH
};

const folderStructure = {
  schule: {
    color: "var(--c-schule)",
    icon: ICONS.schule,
    subfolders: [
      { id: "mathematik" },
      { id: "arbeitslehre" },
      { id: "gesellschaftslehre" },
      { id: "faecheruebergreifend" },
      { id: "weiterefaecher" },
      { id: "sonstiges" }
    ]
  },
  handball: {
    color: "var(--c-handball)",
    icon: ICONS.handball,
    subfolders: [
      { id: "verein" },
      { id: "jugend" },
      { id: "hallendienst" },
      { id: "training" }
    ]
  },
  freizeit: {
    color: "var(--c-freizeit)",
    icon: ICONS.freizeit,
    subfolders: []
  }
};

/* ---------------------------------------------------------
   Zweisprachigkeit (DE/EN) — der Sprachumschalter oben rechts.
   Übersetzt wird die Navigations-/Oberflächen-Sprache der Startseite
   sowie Titel/Beschreibung jedes Beitrags (siehe titleEn/excerptEn in
   posts-data.js, mit deutschem Text als Fallback, falls eine
   Übersetzung fehlt). Die einzelnen Spiel-/Tool-Seiten selbst bleiben
   bewusst deutsch — das wäre eine eigene, deutlich größere Aufgabe.
--------------------------------------------------------- */
const LANG_KEY = "myhome_lang";

const I18N = {
  de: {
    heroSlogan: "Wo Innovation das Lernen verändert und Spiel zum individuellen Erfolg wird.",
    greeting: { night: "Noch spät unterwegs", morning: "Guten Morgen", noon: "Schönen Mittag", day: "Guten Tag", evening: "Guten Abend" },
    statPost: (n) => (n === 1 ? "Beitrag" : "Beiträge"),
    statNew: "diesen Monat neu",
    searchPlaceholder: "Spiele & Tools durchsuchen…",
    searchLabel: "Beiträge durchsuchen",
    categoriesTitle: "Kategorien",
    newBadge: "Neu",
    home: "Start",
    promptlabLabel: "Promptlabor",
    slashLabel: "Slash-Codes",
    programsLabel: "Programme",
    newsletterLabel: "Newsletter",
    programsSub: "Programme zum Herunterladen und Web-Apps zum Installieren, die direkt auf deinem Computer oder iPad laufen.",
    programsDownload: "Herunterladen",
    programsOpen: "Öffnen",
    programsManual: "Anleitung",
    programsInstall: "In drei Schritten startklar",
    programsShare: "Teilen",
    setLook: "Aussehen",
    lookOpen: "Anpassen",
    lookTitle: "Aussehen",
    lookLead: "Stell das Glas so ein, wie es dir gefällt. Änderungen wirken sofort und gelten für dieses Gerät.",
    lookBlur: "Glas-Unschärfe",
    lookGlass: "Glas-Deckkraft",
    lookDim: "Hintergrund abdunkeln",
    lookAccent: "Akzentfarbe",
    lookRail: "Leiste am Rand",
    lookRailHint: "Schnellnavigation links, auf dem iPhone unten",
    lookStars: "Sternschnuppen",
    lookStarsHint: "Fliegen über den Hintergrund",
    lookMotion: "Bewegung reduzieren",
    lookMotionHint: "Schaltet Animationen und Übergänge ab",
    lookReset: "Auf Standard zurücksetzen",
    lookClose: "Schließen",
    railLabel: "Schnellnavigation",
    railExpand: "Menü aufklappen",
    railMenu: "Menü",
    railSearch: "Suche",
    railLook: "Aussehen",
    accentNames: { none: "Standard", blue: "Blau", violet: "Violett", magenta: "Magenta", orange: "Orange", green: "Grün", red: "Rot" },
    programsCopied: "Link kopiert",
    emptyState: "Hier gibt es noch keine Beiträge.",
    notFoundTitle: "Diesen Ordner gibt es nicht",
    notFoundText: "Der Link ist vielleicht veraltet. Hier geht es weiter:",
    filterTitle: "Filtern",
    filterReset: "Zurücksetzen",
    filterCount: (n, m) => `${n} von ${m} Beiträgen`,
    filterNone: "Zu dieser Auswahl gibt es noch keine Beiträge. Nimm einen Filter heraus.",
    filterGroups: { art: "Art", thema: "Thema", form: "Sozialform", nutzung: "Einsatz", jahrgang: "Jahrgang" },
    tagLabels: {
      spiel: "Spiel", tool: "Tool",
      zahlen: "Zahlen", bruchrechnung: "Brüche", prozent: "Prozent", gleichungen: "Gleichungen", funktionen: "Funktionen & Koordinaten", geometrie: "Geometrie", kopfrechnen: "Kopfrechnen", wahrscheinlichkeit: "Zufall & Wahrscheinlichkeit",
      berufsorientierung: "Berufsorientierung", wirtschaft: "Wirtschaft & Geld", werkstatt: "Werkstatt & Technik", ernaehrung: "Ernährung", ki: "KI", projektarbeit: "Projektarbeit",
      organisation: "Unterrichtsorganisation", raetsel: "Rätsel",
      politik: "Politik & Wirtschaft", erdkunde: "Erdkunde",
      geschichte: "Geschichte", naturwissenschaften: "Naturwissenschaften", sprachen: "Sprachen",
      einzelarbeit: "Einzelarbeit", partnerarbeit: "Partnerarbeit", gruppenarbeit: "Gruppenarbeit",
      mehrgeraete: "Mehrere Geräte", klassenquiz: "Klassenquiz mit Host", vertretung: "Ohne Lehrkraft nutzbar",
      jg5: "Jg. 5", jg6: "Jg. 6", jg7: "Jg. 7", jg8: "Jg. 8", jg9: "Jg. 9", jg10: "Jg. 10"
    },
    searchResults: (n, raw) => `${n} Treffer für „${raw}“`,
    searchEmpty: (raw) => `Keine Treffer für „${raw}“. Versuch es mit einem anderen Suchbegriff.`,
    newestTitle: "Neu dabei",
    showAllNew: "Alle neuen Tools",
    latestTitle: "Neueste Beiträge",
    latestSub: "Alle Beiträge der letzten 30 Tage, automatisch sortiert — unabhängig vom Ordner.",
    footer: "buildspace — gebaut mit HTML, CSS & JavaScript, gehostet auf GitHub Pages.",
    postCount: (n) => (n === 1 ? "1 Beitrag" : `${n} Beiträge`),
    menuOpen: "Menü öffnen",
    menuClose: "Menü schließen",
    searchOpen: "Suche öffnen",
    searchClear: "Suche leeren",
    navLabel: "Bereiche",
    navAdmin: "Verwaltung",
    kollegenLabel: "Kolleg:innen-Bereich",
    kursmappeLabel: "Kursmappe erstellen",
    expandLabel: "Unterordner ein- oder ausklappen",
    setTheme: "Darstellung",
    themeLight: "Hell",
    themeDark: "Nacht",
    setLang: "Sprache",
    dateLocale: "de-DE",
    favoritesTitle: "Favoriten",
    favAdd: "Zu Favoriten hinzufügen",
    favRemove: "Von Favoriten entfernen",
    guestLocked: "Nur mit Zugangscode",
    folders: { neueste: "Neueste", schule: "Schule", handball: "Handball", freizeit: "Freizeit" },
    subfolders: {
      mathematik: "Mathematik", arbeitslehre: "Arbeitslehre", gesellschaftslehre: "Gesellschaftslehre",
      faecheruebergreifend: "Classroom Management", weiterefaecher: "Weitere Fächer",
      sonstiges: "Sonstiges", unterrichtsmaterialien: "Unterrichtsmaterialien",
      verein: "Verein", jugend: "Jugend", maenner1: "Männer 1", maenner2: "Männer 2",
      hallendienst: "Hallendienst", training: "Training"
    }
  },
  en: {
    heroSlogan: "Where innovation transforms learning and play becomes individual success.",
    greeting: { night: "Up late", morning: "Good morning", noon: "Good midday", day: "Good afternoon", evening: "Good evening" },
    statPost: (n) => (n === 1 ? "post" : "posts"),
    statNew: "new this month",
    searchPlaceholder: "Search games & tools…",
    searchLabel: "Search posts",
    categoriesTitle: "Categories",
    newBadge: "New",
    home: "Home",
    promptlabLabel: "Prompt lab",
    slashLabel: "Slash codes",
    programsLabel: "Programs",
    newsletterLabel: "Newsletter",
    programsSub: "Programs to download and web apps to install that run right on your computer or iPad.",
    programsDownload: "Download",
    programsOpen: "Open",
    programsManual: "Manual (German)",
    programsInstall: "Ready in three steps",
    programsShare: "Share",
    setLook: "Look",
    lookOpen: "Customise",
    lookTitle: "Look",
    lookLead: "Adjust the glass to your liking. Changes apply instantly and are saved on this device.",
    lookBlur: "Glass blur",
    lookGlass: "Glass opacity",
    lookDim: "Darken background",
    lookAccent: "Accent colour",
    lookRail: "Side rail",
    lookRailHint: "Quick navigation on the left, at the bottom on iPhone",
    lookStars: "Shooting stars",
    lookStarsHint: "Fly across the background",
    lookMotion: "Reduce motion",
    lookMotionHint: "Turns off animations and transitions",
    lookReset: "Reset to default",
    lookClose: "Close",
    railLabel: "Quick navigation",
    railExpand: "Expand menu",
    railMenu: "Menu",
    railSearch: "Search",
    railLook: "Look",
    accentNames: { none: "Default", blue: "Blue", violet: "Violet", magenta: "Magenta", orange: "Orange", green: "Green", red: "Red" },
    programsCopied: "Link copied",
    emptyState: "There are no posts here yet.",
    notFoundTitle: "This folder does not exist",
    notFoundText: "The link may be outdated. Continue here:",
    filterTitle: "Filter",
    filterReset: "Reset",
    filterCount: (n, m) => `${n} of ${m} posts`,
    filterNone: "No posts match this selection yet. Remove a filter.",
    filterGroups: { art: "Type", thema: "Topic", form: "Group size", nutzung: "Use", jahrgang: "Grade" },
    tagLabels: {
      spiel: "Game", tool: "Tool",
      zahlen: "Numbers", bruchrechnung: "Fractions", prozent: "Percentages", gleichungen: "Equations", funktionen: "Functions & coordinates", geometrie: "Geometry", kopfrechnen: "Mental maths", wahrscheinlichkeit: "Chance & probability",
      berufsorientierung: "Career orientation", wirtschaft: "Economy & money", werkstatt: "Workshop & technology", ernaehrung: "Nutrition", ki: "AI", projektarbeit: "Project work",
      organisation: "Class organisation", raetsel: "Puzzles",
      politik: "Politics & economics", erdkunde: "Geography",
      geschichte: "History", naturwissenschaften: "Science", sprachen: "Languages",
      einzelarbeit: "Solo", partnerarbeit: "Pairs", gruppenarbeit: "Groups",
      mehrgeraete: "Several devices", klassenquiz: "Class quiz with host", vertretung: "No teacher needed",
      jg5: "Gr. 5", jg6: "Gr. 6", jg7: "Gr. 7", jg8: "Gr. 8", jg9: "Gr. 9", jg10: "Gr. 10"
    },
    searchResults: (n, raw) => `${n} result${n === 1 ? "" : "s"} for “${raw}”`,
    searchEmpty: (raw) => `No results for “${raw}”. Try a different search term.`,
    newestTitle: "Just added",
    showAllNew: "All new tools",
    latestTitle: "Latest posts",
    latestSub: "All posts from the last 30 days, sorted automatically — across every folder.",
    footer: "buildspace — built with HTML, CSS & JavaScript, hosted on GitHub Pages.",
    postCount: (n) => (n === 1 ? "1 post" : `${n} posts`),
    menuOpen: "Open menu",
    menuClose: "Close menu",
    searchOpen: "Open search",
    searchClear: "Clear search",
    navLabel: "Areas",
    navAdmin: "Administration",
    kollegenLabel: "Colleagues area",
    kursmappeLabel: "Create course folder",
    expandLabel: "Expand or collapse subfolders",
    setTheme: "Appearance",
    themeLight: "Light",
    themeDark: "Night",
    setLang: "Language",
    dateLocale: "en-GB",
    favoritesTitle: "Favourites",
    favAdd: "Add to favourites",
    favRemove: "Remove from favourites",
    guestLocked: "Access code required",
    folders: { neueste: "Latest", schule: "School", handball: "Handball", freizeit: "Leisure" },
    subfolders: {
      mathematik: "Mathematics", arbeitslehre: "Vocational Studies", gesellschaftslehre: "Social Studies",
      faecheruebergreifend: "Classroom Management", weiterefaecher: "Other subjects",
      sonstiges: "Miscellaneous", unterrichtsmaterialien: "Teaching materials",
      verein: "Club", jugend: "Youth", maenner1: "Men's 1", maenner2: "Men's 2",
      hallendienst: "Hall Duty", training: "Training"
    }
  }
};

function getLang() {
  try {
    const stored = localStorage.getItem(LANG_KEY);
    return stored === "en" ? "en" : "de";
  } catch (e) {
    return "de";
  }
}

function setLang(lang) {
  try {
    localStorage.setItem(LANG_KEY, lang);
  } catch (e) {}
}

function t(key) {
  const val = I18N[getLang()][key];
  return val;
}

function folderLabel(id) {
  return I18N[getLang()].folders[id] || id;
}

function subfolderLabel(id) {
  return I18N[getLang()].subfolders[id] || id;
}

/* Beitrag in der aktuell gewählten Sprache — fällt auf den deutschen
   Text zurück, solange (oder falls) keine Übersetzung hinterlegt ist. */
function localizePost(p) {
  if (getLang() === "en" && (p.titleEn || p.excerptEn)) {
    return { ...p, title: p.titleEn || p.title, excerpt: p.excerptEn || p.excerpt };
  }
  return p;
}

/* Marker für protect.js: hier läuft die Startseite (nicht ein einzelnes Tool). */
window.BUILDSPACE_HOME = true;

const content = document.getElementById("content");
const breadcrumb = document.getElementById("breadcrumb");

function parseHash() {
  const raw = location.hash.replace(/^#\/?/, "");
  return raw.length ? raw.split("/") : [];
}

function formatDate(iso) {
  const d = new Date(iso + "T00:00:00");
  return d.toLocaleDateString(t("dateLocale"), { day: "numeric", month: "long", year: "numeric" });
}

function isWithinLast30Days(iso) {
  const postDate = new Date(iso + "T00:00:00");
  const now = new Date();
  const diffDays = (now - postDate) / (1000 * 60 * 60 * 24);
  return diffDays >= 0 && diffDays <= 30;
}

/* "NEU" bekommt automatisch, was auf das jeweils aktuellste Datum im
   gesamten Bestand fällt — kein fester Tage-Schwellwert, der irgendwann
   entweder nichts mehr markiert oder (bei einem frischen Stapel wie
   diesem hier) fast alles. Dadurch bleibt der Hinweis immer knapp und
   zeigt genau das, was zuletzt hinzugekommen ist. */
/* Beiträge, die in mehreren Ordnern gelistet sind (gleiche url), zählen für
   Zähler und "Neueste" nur einmal. */
function uniqueByUrl(list) {
  const seen = new Set();
  return list.filter((p) => (seen.has(p.url) ? false : (seen.add(p.url), true)));
}

function latestPostDate(list) {
  return list.reduce((max, p) => (p.date > max ? p.date : max), "0000-00-00");
}

function escapeHtml(s) {
  return String(s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
}

const EXTERNAL_LINK_GLYPH = '<svg class="post-external-icon" viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/><path d="M15 3h6v6"/><path d="M10 14 21 3"/></svg>';

/* Escaped Text + optional Hervorhebung des Suchbegriffs (Treffer werden in
   <mark> gepackt, nachdem der Text bereits escaped wurde — verhindert, dass
   die Nutzereingabe selbst als HTML interpretiert wird). */
function highlightMatch(text, rawQuery) {
  const escaped = escapeHtml(text);
  if (!rawQuery) return escaped;
  const escapedQuery = escapeHtml(rawQuery).replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  if (!escapedQuery) return escaped;
  const re = new RegExp(escapedQuery, "ig");
  return escaped.replace(re, (m) => `<mark>${m}</mark>`);
}

/* Vorschaubild einer Karte: dieselben Bilder wie im Newsletter. Die GitHub Action
   „Newsletter – Vorschaubilder“ legt sie nach jedem Push an (Dateiname = slug() in
   tools/newsletter/previews.mjs). Fehlt eins, bleibt das Emoji des Eintrags sichtbar. */
function previewImage(p) {
  const url = String(p.url || "").split(/[?#]/)[0];
  if (!url || /^https?:/i.test(url) || p.gate) return "";
  const slug = url.replace(/\/index\.html$|\.html$|\/$/g, "").replace(/[^a-zA-Z0-9-]+/g, "-").replace(/^-+|-+$/g, "").toLowerCase();
  return `<img src="assets/newsletter/previews/${slug}.jpg" width="1200" height="750" alt="" loading="lazy" decoding="async">`;
}
document.addEventListener("error", (e) => {
  if (e.target instanceof HTMLImageElement && e.target.closest(".post-thumb")) e.target.remove();
}, true);

/* Die zuletzt eingestellten Tools als Kartenreihe (Startseite, Bereichsseiten).
   Classroom Management hat eine eigene Anmeldung und erscheint nur mit vollem Zugang. */
function renderNewest(list, title, moreHref) {
  if (document.documentElement.classList.contains("share-mode")) return "";
  const full = !window.Protect || window.Protect.getAccess() === "full";
  const newest = uniqueByUrl(list.filter((p) => isPostAllowed(p) && !p.folder && (full || p.subcategory !== "faecheruebergreifend")))
    .sort((a, b) => b.date.localeCompare(a.date))
    .slice(0, 6);
  if (newest.length < 3) return "";
  return `<div class="section-label-row section-label-row--gap"><h2 class="section-label">${title}</h2>${moreHref ? `<a class="more-link" href="${moreHref}">${t("showAllNew")}</a>` : ""}</div>${renderPostList(newest)}`;
}

function renderPostList(list, opts) {
  opts = opts || {};
  const hl = opts.headingLevel === 2 ? 2 : 3;
  if (!list.length) {
    return `<p class="empty-state">${t("emptyState")}</p>`;
  }
  // Beim Verlauf ("Zuletzt geöffnet") ist die Reihenfolge bereits die
  // gewünschte (neuestes zuerst) — dort NICHT nach Datum neu sortieren.
  const sorted = opts.preserveOrder ? list : [...list].sort((a, b) => b.date.localeCompare(a.date));
  const newestDate = latestPostDate(posts);
  // Das Fach steht nur auf der Karte, wenn die Liste mehrere Fächer mischt.
  const mixed = new Set(sorted.map((p) => p.category + "/" + (p.subcategory || ""))).size > 1;
  return (
    '<ul class="post-list">' +
    sorted
      .map((p0, i) => {
        const p = localizePost(p0);
        const isExternal = /^https?:\/\//i.test(p.url);
        const linkAttrs = isExternal ? ' target="_blank" rel="noopener noreferrer"' : "";
        const externalBadge = isExternal ? EXTERNAL_LINK_GLYPH : "";
        // Läuft gerade eine Freigabe (Kategorie, Kursmappe oder
        // Vertretungsstunde), muss deren Kennung an jeden internen Link
        // weitergereicht werden — sonst verlangt die nächste Seite erneut
        // eine Anmeldung, weil die Freigabe nur für DIESEN Seitenaufruf galt.
        const shareQS = !isExternal && window.Protect && typeof window.Protect.shareQueryString === "function"
          ? window.Protect.shareQueryString()
          : "";
        const href = p.url + shareQS;
        const isNew = p0.date === newestDate;
        const title = opts.highlight ? highlightMatch(p.title, opts.highlight) : escapeHtml(p.title);
        const excerpt = opts.highlight ? highlightMatch(p.excerpt, opts.highlight) : escapeHtml(p.excerpt);
        const fav = isFavorite(p0.url);
        const favLabel = fav ? t("favRemove") : t("favAdd");
        return `
      <li class="post-list-item" style="--i:${i}">
        <div class="post-card${opts.featured ? " post-card--featured" : ""}">
          <a class="post-card-link" href="${href}"${linkAttrs} aria-label="${escapeHtml(p.title)}"></a>
          <button type="button" class="post-fav-btn${fav ? " is-active" : ""}" data-url="${escapeHtml(p0.url)}" aria-pressed="${fav}" aria-label="${escapeHtml(favLabel)}" title="${escapeHtml(favLabel)}">${fav ? STAR_GLYPH : STAR_OUTLINE_GLYPH}</button>
          <span class="post-thumb" aria-hidden="true"><span class="post-thumb-emoji">${escapeHtml(p0.emoji || "")}</span>${previewImage(p0)}</span>
          <div class="post-card-body">
            ${mixed ? `<span class="post-tag">${escapeHtml(p0.subcategory ? subfolderLabel(p0.subcategory) : folderStructure[p0.category] ? folderLabel(p0.category) : p0.category)}</span>` : ""}
            <h${hl}>${title}${externalBadge}</h${hl}>
            <p class="post-excerpt">${excerpt}</p>
            <span class="post-meta">${isNew ? `<span class="badge-new">${t("newBadge")}</span>` : ""}${formatDate(p.date)}</span>
          </div>
        </div>
      </li>`;
      })
      .join("") +
    "</ul>"
  );
}

/* ---------------------------------------------------------
   Tag-Filter: Chips über der Beitragsliste eines Fachs/Ordners.
   Innerhalb einer Gruppe gilt ODER, zwischen Gruppen UND. Es werden nur
   Tags angeboten, die in der Liste vorkommen (und nicht bei allen
   Beiträgen gleich sind). Auswahl bleibt pro Ordner in sessionStorage.
--------------------------------------------------------- */
const TAG_GROUPS = [
  { id: "art", tags: ["spiel", "tool"] },
  { id: "thema", tags: ["zahlen", "bruchrechnung", "prozent", "gleichungen", "funktionen", "geometrie", "kopfrechnen", "wahrscheinlichkeit", "berufsorientierung", "wirtschaft", "werkstatt", "ernaehrung", "ki", "projektarbeit", "organisation", "raetsel", "politik", "erdkunde", "geschichte", "naturwissenschaften", "sprachen"] },
  { id: "form", tags: ["einzelarbeit", "partnerarbeit", "gruppenarbeit"] },
  { id: "nutzung", tags: ["mehrgeraete", "klassenquiz", "vertretung"] },
  { id: "jahrgang", tags: ["jg5", "jg6", "jg7", "jg8", "jg9", "jg10"] }
];
const FILTER_MIN_POSTS = 5;
let filterCtx = null;
/* Auf dem iPhone ist der Filter zugeklappt, damit die Beiträge sofort zu sehen sind. */
let filterOpen = false;
document.addEventListener("click", (e) => {
  const btn = e.target.closest(".tf-toggle");
  if (!btn) return;
  filterOpen = !filterOpen;
  btn.setAttribute("aria-expanded", String(filterOpen));
  btn.closest(".tag-filter").classList.toggle("is-open", filterOpen);
});

function getFilterState(key) {
  try {
    const raw = JSON.parse(sessionStorage.getItem("buildspace_filter_v1:" + key) || "[]");
    return Array.isArray(raw) ? raw : [];
  } catch (e) {
    return [];
  }
}

function setFilterState(key, arr) {
  try {
    sessionStorage.setItem("buildspace_filter_v1:" + key, JSON.stringify(arr));
  } catch (e) {}
}

function applyTagFilter(list, active) {
  return list.filter((p) =>
    TAG_GROUPS.every((g) => {
      const sel = g.tags.filter((tg) => active.includes(tg));
      return !sel.length || sel.some((tg) => (p.tags || []).includes(tg));
    })
  );
}

function renderFilterable(list, key, opts) {
  filterCtx = { list, key, opts };
  if (list.length < FILTER_MIN_POSTS) return renderPostList(list, opts);
  const counts = {};
  list.forEach((p) => (p.tags || []).forEach((tg) => (counts[tg] = (counts[tg] || 0) + 1)));
  const saved = getFilterState(key);
  const labels = I18N[getLang()].tagLabels;
  const groupLabels = I18N[getLang()].filterGroups;
  const groups = TAG_GROUPS.map((g) => ({
    id: g.id,
    tags: g.tags.filter((tg) => counts[tg] && (counts[tg] < list.length || saved.includes(tg)))
  })).filter((g) => g.tags.length);
  if (!groups.length) return renderPostList(list, opts);
  const visible = groups.reduce((a, g) => a.concat(g.tags), []);
  const active = saved.filter((tg) => visible.includes(tg));
  const shown = active.length ? applyTagFilter(list, active) : list;
  const bar = groups
    .map(
      (g) => `<div class="tf-group" role="group" aria-label="${escapeHtml(groupLabels[g.id])}"><span class="tf-label">${escapeHtml(groupLabels[g.id])}</span>${g.tags
        .map((tg) => `<button type="button" class="tf-chip${active.includes(tg) ? " is-on" : ""}" data-tag="${tg}" aria-pressed="${active.includes(tg)}">${escapeHtml(labels[tg] || tg)}<span class="tf-n">${counts[tg]}</span></button>`)
        .join("")}</div>`
    )
    .join("");
  return `<div class="filter-block">
    <div class="tag-filter${filterOpen ? " is-open" : ""}"><div class="tf-head"><span class="tf-title">${t("filterTitle")}</span><button type="button" class="tf-toggle" aria-expanded="${filterOpen}">${t("filterTitle")}${CHEVRON_GLYPH}</button>${active.length ? `<span class="tf-count" aria-live="polite">${t("filterCount")(shown.length, list.length)}</span><button type="button" class="tf-reset">${t("filterReset")}</button>` : ""}</div><div class="tf-body">${bar}</div></div>
    ${shown.length ? renderPostList(shown, opts) : `<p class="empty-state">${t("filterNone")}</p>`}
  </div>`;
}

document.addEventListener("click", (e) => {
  const chip = e.target.closest(".tf-chip, .tf-reset");
  if (!chip || !filterCtx) return;
  const cur = getFilterState(filterCtx.key);
  let next;
  if (chip.classList.contains("tf-reset")) next = [];
  else next = cur.includes(chip.dataset.tag) ? cur.filter((x) => x !== chip.dataset.tag) : cur.concat(chip.dataset.tag);
  setFilterState(filterCtx.key, next);
  const block = document.querySelector(".filter-block");
  if (!block) return;
  const tmp = document.createElement("div");
  tmp.innerHTML = renderFilterable(filterCtx.list, filterCtx.key, filterCtx.opts);
  block.replaceWith(tmp.firstElementChild);
  const again = chip.dataset.tag ? document.querySelector(`.tf-chip[data-tag="${chip.dataset.tag}"]`) : null;
  if (again) again.focus({ preventScroll: true });
});

/* ---------------------------------------------------------
   Favoriten — im Unterschied zu "Zuletzt geöffnet" eine bewusste,
   dauerhafte Auswahl per Stern-Symbol auf jeder Karte, unabhängig
   vom Verlauf. Ebenfalls rein lokal im Browser gespeichert.
--------------------------------------------------------- */
const FAVORITES_KEY = "buildspace_favorites_v1";

function getFavoriteUrls() {
  try {
    const raw = JSON.parse(localStorage.getItem(FAVORITES_KEY) || "[]");
    return Array.isArray(raw) ? raw : [];
  } catch (e) {
    return [];
  }
}

function isFavorite(url) {
  return getFavoriteUrls().includes(url);
}

function toggleFavorite(url) {
  if (!url) return;
  try {
    const current = getFavoriteUrls();
    const idx = current.indexOf(url);
    if (idx === -1) current.unshift(url);
    else current.splice(idx, 1);
    localStorage.setItem(FAVORITES_KEY, JSON.stringify(current));
  } catch (e) {
    /* Favoriten sind ein Komfortfeature, kein Muss — ein blockierter
       localStorage (z. B. privates Fenster) darf nicht die Seite stören. */
  }
}

function getFavoritePosts() {
  return getFavoriteUrls()
    .map((url) => posts.find((p) => p.url === url))
    .filter(Boolean);
}

/* Gast-Zugriff: nur Beiträge aus erlaubten Bereichen anzeigen. */
function isPostAllowed(p) {
  return window.Protect ? window.Protect.isCategoryAllowed(p.gate || p.category) : true;
}

function renderTopLevel() {
  if (window.Protect) window.Protect.removeShareButton();
  document.documentElement.classList.remove("share-mode");
  breadcrumb.innerHTML = "";
  const cards = [
    { id: "neueste", href: "#/neueste", icon: ICONS.neueste, count: uniqueByUrl(posts.filter((p) => isWithinLast30Days(p.date))).length },
    ...Object.entries(folderStructure).map(([id, f]) => ({
      id,
      href: `#/${id}`,
      icon: f.icon,
      count: uniqueByUrl(posts.filter((p) => p.category === id)).length
    }))
  ].map((c) => ({
    ...c,
    // Im Gast-Zugriff ist ausschließlich Schule nutzbar — "Neueste" mischt
    // Beiträge aller Bereiche und zählt hier bewusst mit dazu.
    locked: window.Protect ? !window.Protect.isCategoryAllowed(c.id) : false
  }));

  // Im Gast-Zugriff dürfen Favoriten aus gesperrten Bereichen (z. B. von
  // einer früheren Anmeldung mit vollem Zugriff) nicht auf der Startseite
  // auftauchen.
  const favoritePosts = getFavoritePosts().filter(isPostAllowed);

  content.innerHTML = `
    ${
      favoritePosts.length
        ? `<h2 class="section-label section-label--favorites">${t("favoritesTitle")}</h2>${renderPostList(favoritePosts, { preserveOrder: true })}`
        : ""
    }
    <h2 class="section-label">${t("categoriesTitle")}</h2>
    <div class="folder-grid">
      ${cards
        .map((c, i) =>
          c.locked
            ? `
        <a class="folder-card is-disabled" href="${c.href}" style="--i:${i}" title="${escapeHtml(t("guestLocked"))}">
          <span class="folder-icon icon-${c.id}">${c.icon}</span>
          <h2>${folderLabel(c.id)}</h2>
          <span class="folder-count folder-count--locked">${LOCK_GLYPH} ${escapeHtml(t("guestLocked"))}</span>
        </a>`
            : `
        <a class="folder-card" href="${c.href}" style="--i:${i}">
          <span class="folder-icon icon-${c.id}">${c.icon}</span>
          <h2>${folderLabel(c.id)}</h2>
          <span class="folder-count">${t("postCount")(c.count)}</span>
        </a>`
        )
        .join("")}
    </div>
    ${renderNewest(posts, t("newestTitle"), cards[0].locked ? "" : "#/neueste")}
  `;
}

function renderNeueste() {
  // "Neueste" mischt Beiträge aller Bereiche — im Gast-Zugriff (nur
  // Schule) daher genauso hinter dem Zugriffs-Check wie ein echter Ordner,
  // sonst ließe sich die Sperre einfach per Adresszeile umgehen.
  if (window.Protect) {
    window.Protect.removeShareButton();
    window.Protect.guard("neueste", () => renderNeuesteUnlocked());
  } else {
    renderNeuesteUnlocked();
  }
}

function renderNeuesteUnlocked() {
  document.documentElement.classList.remove("share-mode");
  breadcrumb.innerHTML = `<a href="#/">${t("home")}</a><span class="sep">›</span><span class="current">${folderLabel("neueste")}</span>`;
  const recent = uniqueByUrl(posts.filter((p) => isWithinLast30Days(p.date)));
  content.innerHTML = `
    <h1 class="section-label">${t("latestTitle")}</h1>
    <p class="page-lead">${t("latestSub")}</p>
    ${renderPostList(recent, { headingLevel: 2 })}
  `;
}

function renderFolder(id) {
  const folder = folderStructure[id];
  if (!folder) {
    renderTopLevel();
    return;
  }
  if (window.Protect) {
    window.Protect.removeShareButton();
    window.Protect.guard(id, () => renderFolderUnlocked(id));
  } else {
    renderFolderUnlocked(id);
  }
}

/* Symbole der Fächer-/Bereichs-Kacheln; ohne Eintrag bleibt ein schlichter Kreis. */
const SUB_ICONS = {
  mathematik: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 20V5l15 15z"/><path d="M8 16v-3l3 3z"/></svg>',
  arbeitslehre: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M14.5 6.5a4 4 0 0 1 5-3.4l-2.6 2.6 1.4 1.4L20.9 4.5a4 4 0 0 1-5.3 5l-8.5 8.5a2 2 0 0 1-2.8-2.8l8.5-8.5a4 4 0 0 1 1.7-.2z"/></svg>',
  gesellschaftslehre: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="8.5"/><path d="M3.5 12h17M12 3.5c2.6 2.5 3.6 5.3 3.6 8.5s-1 6-3.6 8.5c-2.6-2.5-3.6-5.3-3.6-8.5s1-6 3.6-8.5z"/></svg>',
  faecheruebergreifend: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3.5" y="4" width="17" height="11.5" rx="1.5"/><path d="M12 15.5V20M8 20h8M7.5 8h6M7.5 11.5h9"/></svg>',
  weiterefaecher: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 4 3.5 8 12 12l8.5-4z"/><path d="M3.5 12 12 16l8.5-4M3.5 16 12 20l8.5-4"/></svg>',
  sonstiges: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="4" y="4" width="6.5" height="6.5" rx="1.5"/><rect x="13.5" y="4" width="6.5" height="6.5" rx="1.5"/><rect x="4" y="13.5" width="6.5" height="6.5" rx="1.5"/><path d="M16.75 13.5v6.5M13.5 16.75h6.5"/></svg>',
  verein: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 3.5 5 6v5.5c0 4.3 2.9 7.4 7 9 4.1-1.6 7-4.7 7-9V6z"/><path d="m9 11.8 2.2 2.2L15.2 10"/></svg>',
  jugend: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="9" cy="8" r="3"/><path d="M3.5 19c0-3.3 2.4-5.5 5.5-5.5s5.5 2.2 5.5 5.5"/><circle cx="17" cy="10" r="2.3"/><path d="M16.5 14.7c2.4 0 4 1.7 4 4.3"/></svg>',
  hallendienst: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="4" y="5" width="16" height="15" rx="2"/><path d="M8 3v4M16 3v4M4 10h16M9 15l2 2 4-4"/></svg>',
  training: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 9.5v5M7 7v10M17 7v10M20 9.5v5M7 12h10"/></svg>'
};
const SUB_ICON_FALLBACK = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true"><circle cx="12" cy="12" r="4"/></svg>';

function renderFolderUnlocked(id) {
  const folder = folderStructure[id];
  breadcrumb.innerHTML = `<a href="#/">${t("home")}</a><span class="sep">›</span><span class="current">${folderLabel(id)}</span>`;

  if (!folder.subfolders.length) {
    const list = posts.filter((p) => p.category === id);
    content.innerHTML = `
      <h1 class="section-label">${folderLabel(id)}</h1>
      ${renderFilterable(list, id, { headingLevel: 2 })}
    `;
  } else {
    const subCards = folder.subfolders
      .map((sf) => ({
        id: sf.id,
        href: `#/${id}/${sf.id}`,
        label: subfolderLabel(sf.id),
        count: posts.filter((p) => p.category === id && p.subcategory === sf.id).length
      }))
      // Leere Unterordner blenden wir aus, statt sie als Sackgasse mit
      // "0 Beiträge" anzuzeigen — sobald der erste Beitrag eingetragen
      // wird, taucht die Kachel von selbst wieder auf.
      .filter((c) => c.count > 0);

    content.innerHTML = subCards.length
      ? `
      <h1 class="section-label">${folderLabel(id)}</h1>
      <div class="folder-grid">
        ${subCards
          .map(
            (c, i) => `
          <a class="folder-card" href="${c.href}" style="--i:${i}">
            <span class="folder-icon" style="--tile-accent:${folder.color}">
              ${SUB_ICONS[c.id] || SUB_ICON_FALLBACK}
            </span>
            <h2>${c.label}</h2>
            <span class="folder-count">${t("postCount")(c.count)}</span>
          </a>`
          )
          .join("")}
      </div>
      ${renderNewest(posts.filter((p) => p.category === id), t("newestTitle"), "")}
    `
      : `
      <h1 class="section-label">${folderLabel(id)}</h1>
      <p class="empty-state">${t("emptyState")}</p>
    `;
  }
  if (window.Protect) window.Protect.addShareButton(id);
}

/* Ordner innerhalb eines Unterordners, die nur mit dem Passwort (voller Zugang) erreichbar sind.
   Der Wert ist die Zugriffs-Kategorie (siehe LABELS in protect.js). Beiträge darin tragen
   dasselbe als "gate" in posts-data.js und data-category im protect.js-Tag der Seite. */
const GATED_FOLDERS = { unterrichtsmaterialien: "material" };

function renderSubfolder(id, subId, matId) {
  const folder = folderStructure[id];
  if (!folder) {
    renderTopLevel();
    return;
  }
  if (window.Protect) {
    window.Protect.removeShareButton();
    window.Protect.guard((matId && GATED_FOLDERS[matId]) || id, () => renderSubfolderUnlocked(id, subId, matId));
  } else {
    renderSubfolderUnlocked(id, subId, matId);
  }
}

function renderSubfolderUnlocked(id, subId, matId) {
  /* "Classroom Management" (Schule → faecheruebergreifend) sammelt Marcs
     eigene Unterrichtsorganisation statt nur allgemeine Lernwerkzeuge --
     deshalb ein eigenes, vom normalen Zugriffslevel unabhängiges Gate
     direkt vor dieser einen Unterordner-Ansicht (siehe protect.js). Gilt
     unabhängig davon, wie der/die Aufrufende die Kategorie "Schule"
     überhaupt erreicht hat (Passwort, Kolleg:innen-Kennwort, Gast oder
     Freigabe-Link) -- alle Wege laufen hier zusammen. */
  if (id === "schule" && subId === "faecheruebergreifend" && window.Protect && typeof window.Protect.guardClassroomManagement === "function") {
    window.Protect.guardClassroomManagement((cmAuthInfo) => renderSubfolderContent(id, subId, cmAuthInfo, matId));
    return;
  }
  renderSubfolderContent(id, subId, undefined, matId);
}

/* cmAuthInfo ist nur bei "schule/faecheruebergreifend" gesetzt (siehe oben)
   und enthält { user, status, isAdmin } aus der Classroom-Management-
   Anmeldung -- für den Admin (Marc) blenden wir hier zusätzlich eine
   Warteliste ein, um neu angemeldete Lehrkräfte freizuschalten. */
function renderSubfolderContent(id, subId, cmAuthInfo, matId) {
  const folder = folderStructure[id];
  const sub = folder.subfolders.find((s) => s.id === subId);
  if (!sub || (matId && !posts.some((p) => p.category === id && p.subcategory === subId && p.folder === matId))) {
    breadcrumb.innerHTML = `<a href="#/">${t("home")}</a><span class="sep">›</span><a href="#/${id}">${folderLabel(id)}</a>`;
    content.innerHTML = `
      <h1 class="section-label">${t("notFoundTitle")}</h1>
      <p class="empty-state">${t("notFoundText")} <a href="#/${id}">${folderLabel(id)}</a></p>`;
    return;
  }
  const label = subfolderLabel(subId);
  /* Dritte Ebene: Beiträge mit "folder" (z. B. "unterrichtsmaterialien") liegen in einem
     Ordner INNERHALB des Unterordners und erscheinen dort als eigene Kachel. */
  const inSub = posts.filter((p) => p.category === id && p.subcategory === subId);
  const matLabel = matId ? subfolderLabel(matId) : "";
  breadcrumb.innerHTML = `<a href="#/">${t("home")}</a><span class="sep">›</span><a href="#/${id}">${folderLabel(id)}</a><span class="sep">›</span>` +
    (matId ? `<a href="#/${id}/${subId}">${label}</a><span class="sep">›</span><span class="current">${matLabel}</span>` : `<span class="current">${label}</span>`);

  const list = matId ? inSub.filter((p) => p.folder === matId) : inSub.filter((p) => !p.folder);
  const matIds = matId ? [] : [...new Set(inSub.map((p) => p.folder).filter(Boolean))];
  const matCards = matIds.length
    ? `<div class="folder-grid">${matIds.map((m, i) => `
        <a class="folder-card" href="#/${id}/${subId}/${m}" style="--i:${i}">
          <span class="folder-icon" style="--tile-accent:${folderStructure[id].color}">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"><path d="M3 7a2 2 0 0 1 2-2h4l2 2.5h8a2 2 0 0 1 2 2V17a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/></svg>
          </span>
          <h2>${subfolderLabel(m)}</h2>
          <span class="folder-count${GATED_FOLDERS[m] && window.Protect && !window.Protect.isCategoryAllowed(GATED_FOLDERS[m]) ? " folder-count--locked" : ""}">${GATED_FOLDERS[m] && window.Protect && !window.Protect.isCategoryAllowed(GATED_FOLDERS[m]) ? LOCK_GLYPH + " " + escapeHtml(t("guestLocked")) : t("postCount")(inSub.filter((p) => p.folder === m).length)}</span>
        </a>`).join("")}</div>`
    : "";
  content.innerHTML = `
    <h1 class="section-label">${matId ? matLabel : label}</h1>
    ${cmAuthInfo ? '<div id="cm-account-bar" class="cm-account-bar"></div>' : ""}
    ${cmAuthInfo && cmAuthInfo.isAdmin ? '<div id="cm-admin-panel" class="cm-admin-panel"></div>' : ""}
    ${matCards ? matCards + (list.length ? '<div class="folder-list-gap"></div>' : "") : ""}
    ${matCards && !list.length ? "" : renderFilterable(list, id + "/" + subId + (matId ? "/" + matId : ""), { headingLevel: 2 })}
  `;
  if (window.Protect) window.Protect.addShareButton(id);
  if (cmAuthInfo) renderCmAccountBar(cmAuthInfo);
  if (cmAuthInfo && cmAuthInfo.isAdmin) renderCmAdminPanel();
}

function renderCmAccountBar(cmAuthInfo) {
  const bar = document.getElementById("cm-account-bar");
  if (!bar) return;
  bar.innerHTML =
    `<span>Angemeldet als <strong>${cmAuthInfo.user.email}</strong></span>` +
    `<span class="cm-account-actions"><button type="button" id="cm-passkey-btn" class="cm-logout-btn" hidden></button>` +
    `<button type="button" id="cm-logout-btn" class="cm-logout-btn">Abmelden</button></span>`;
  if (window.Protect && window.Protect.initCmPasskeyButton) window.Protect.initCmPasskeyButton(bar.querySelector("#cm-passkey-btn"), cmAuthInfo);
  bar.querySelector("#cm-logout-btn").addEventListener("click", () => {
    if (window.CmAuth) window.CmAuth.signOut().then(() => location.reload());
  });
}

function renderCmAdminPanel() {
  const panel = document.getElementById("cm-admin-panel");
  if (!panel || !window.CmAuth) return;
  panel.innerHTML = `<p class="muted small">Lade Warteliste…</p>`;
  window.CmAuth.listPendingTeachers().then((pending) => {
    if (!pending.length) {
      panel.innerHTML = "";
      return;
    }
    renderCmAdminPanelList(panel, pending);
  }).catch((err) => {
    panel.innerHTML =
      '<p class="muted small" style="color:#C23B3B;">Warteliste konnte nicht geladen werden (' +
      ((err && err.message) || err) +
      ').</p>';
  });
}

function renderCmAdminPanelList(panel, pending) {
  panel.innerHTML =
    `<h2 class="cm-admin-title">Warteliste (${pending.length})</h2>` +
    pending
      .map(
        (p) =>
          `<div class="cm-admin-row" data-uid="${p.uid}"><span>${p.email}</span><button type="button" class="cm-approve-btn">Freischalten</button></div>`
      )
      .join("");
  panel.querySelectorAll(".cm-approve-btn").forEach((btn) => {
    btn.addEventListener("click", () => {
      const row = btn.closest(".cm-admin-row");
      const uid = row.dataset.uid;
      btn.disabled = true;
      btn.textContent = "Wird freigeschaltet…";
      window.CmAuth.approveTeacher(uid)
        .then(() => {
          row.remove();
          const title = panel.querySelector(".cm-admin-title");
          const remaining = panel.querySelectorAll(".cm-admin-row").length;
          if (!remaining) panel.innerHTML = "";
          else if (title) title.textContent = `Warteliste (${remaining})`;
        })
        .catch((err) => {
          btn.disabled = false;
          btn.textContent = "Freischalten fehlgeschlagen -- erneut versuchen";
          try { console.error("Freischalten fehlgeschlagen:", err); } catch (e) {}
        });
    });
  });
}

/* ---------------------------------------------------------
   Vertretungsstunde — feste, dauerhaft freigegebene Auswahl an
   selbsterklärenden Lernspielen (Tag "vertretung" in posts-data.js),
   erreichbar ganz ohne Anmeldung über index.html?vertretung=1#/vertretung
   (siehe protect.js). Normal angemeldet ist die Seite ebenfalls
   einsehbar, als schnelle kuratierte Liste.
--------------------------------------------------------- */
function renderVertretung() {
  // Kein classList-Eingriff hier: Läuft gerade eine Vertretungsstunden-
  // Freigabe, hat guard() beim ersten Laden bereits "share-mode" gesetzt
  // (blendet Marken-/Navigationslinks aus) — das soll über die gesamte
  // Sitzung hinweg so bleiben, solange /#vertretung die einzig erreichbare
  // Route ist. Ruft Marc die Seite normal (voller Zugang) auf, ist die
  // Klasse ohnehin nicht gesetzt.
  breadcrumb.innerHTML = `<a href="#/">${t("home")}</a><span class="sep">›</span><span class="current">Vertretungsstunde</span>`;
  const list = uniqueByUrl(posts.filter((p) => (p.tags || []).includes("vertretung")));
  const shortLink = location.origin + "/vertretung/";
  content.innerHTML = `
    <div class="section-label-row no-print">
      <h1 class="section-label">Vertretungsstunde</h1>
      <button type="button" class="clear-recent-btn" id="vertretung-print-btn">Drucken</button>
    </div>
    <p style="color:var(--ink-soft); margin-top:-10px; margin-bottom:28px;" class="no-print">Selbsterklärende Lernspiele ohne Vorbereitung — ideal, wenn eine Vertretungskraft ohne Vorwissen eine Klasse übernimmt. Einfach den Link teilen, kein Passwort nötig.</p>
    <div class="print-sheet" id="vertretung-print-sheet">
      <h2>Vertretungsstunde</h2>
      <p>Dauerhafter Link ohne Anmeldung: ${escapeHtml(shortLink)}</p>
      <div class="protect-qr-wrap" id="vertretung-print-qr"></div>
      <ul>${list.map((p) => `<li>${escapeHtml(p.title)}</li>`).join("")}</ul>
    </div>
    <div class="no-print">${renderPostList(list, { preserveOrder: true })}</div>
  `;
  const printBtn = document.getElementById("vertretung-print-btn");
  if (printBtn) {
    printBtn.addEventListener("click", () => {
      if (window.Protect && window.Protect.renderQrCode) {
        window.Protect.renderQrCode(document.getElementById("vertretung-print-qr"), shortLink);
      }
      if (window.Protect && window.Protect.printHandout) {
        window.Protect.printHandout({
          title: "Vertretungsstunde",
          meta: "Dauerhafter Link ohne Anmeldung: " + shortLink,
          items: list.map((p) => p.title),
          qrText: shortLink,
          filename: "vertretungsstunde-handzettel.png"
        });
      } else {
        window.print();
      }
    });
  }
}

/* ---------------------------------------------------------
   Kursmappe — kuratierte Auswahl einzelner Beiträge für genau eine
   Stunde/Einheit, zeitlich begrenzt freigegeben über
   ?share=1&exp=...&posts=a.html,b.html[&title=...] (siehe protect.js).
--------------------------------------------------------- */
function renderKursmappeView() {
  // Kein classList-Eingriff hier — siehe renderVertretung() oben.
  const km = window.Protect && window.Protect.kursmappeStatus ? window.Protect.kursmappeStatus() : { active: false };
  breadcrumb.innerHTML = `<span class="current">Kursmappe</span>`;
  if (!km.active) {
    content.innerHTML = `<p class="empty-state">${t("emptyState")}</p>`;
    return;
  }
  const list = uniqueByUrl(posts.filter((p) => km.urls.indexOf(p.url) !== -1));
  content.innerHTML = `
    <h1 class="section-label">${km.title ? escapeHtml(km.title) : "Kursmappe"}</h1>
    ${renderPostList(list, { preserveOrder: true })}
  `;
}

/* ---------------------------------------------------------
   Kursmappen-Vorlagen — rein lokal im Browser gespeicherte Auswahlen
   (Titel + Gültigkeitsdauer + Beiträge), damit sich wiederkehrende
   Kombinationen (z. B. "Standardauswahl Jg. 6 Mathe") mit einem Klick
   neu laden lassen, statt die Häkchen jedes Mal von Hand zu setzen. Der
   eigentliche Freigabe-Link bleibt trotzdem wie gewohnt ein frischer,
   zeitlich begrenzter Link — gespeichert wird nur die Auswahl selbst.
--------------------------------------------------------- */
const KM_PRESETS_KEY = "buildspace_km_presets_v1";

function getKmPresets() {
  try {
    const raw = JSON.parse(localStorage.getItem(KM_PRESETS_KEY) || "[]");
    return Array.isArray(raw) ? raw : [];
  } catch (e) {
    return [];
  }
}

function saveKmPresets(list) {
  try { localStorage.setItem(KM_PRESETS_KEY, JSON.stringify(list.slice(0, 20))); } catch (e) {}
}

/* ---------------------------------------------------------
   Kursmappe erstellen — nur mit vollem Zugang (Marc) erreichbar: Beiträge
   auswählen, Titel/Gültigkeitsdauer festlegen, Link + QR-Code erzeugen.
--------------------------------------------------------- */
function renderKursmappeBuilder() {
  if (!window.Protect || window.Protect.getAccess() !== "full") {
    location.hash = "#/";
    return;
  }
  document.documentElement.classList.remove("share-mode");
  breadcrumb.innerHTML = `<a href="#/">${t("home")}</a><span class="sep">›</span><span class="current">Kursmappe erstellen</span>`;
  content.innerHTML = `
    <h1 class="section-label">Kursmappe erstellen</h1>
    <p style="color:var(--ink-soft); margin-top:-10px; margin-bottom:20px;" class="no-print">Wähle die Beiträge für diese Stunde aus. Der Link zeigt Lernenden nur genau diese Auswahl — ganz ohne Anmeldung, automatisch zeitlich begrenzt.</p>
    <div class="km-builder">
      <div class="km-form-fields no-print">
        <div class="km-presets">
          <div class="km-presets-header"><span>Meine Vorlagen</span></div>
          <div id="km-presets-list"></div>
        </div>
        <label class="km-field">Titel (optional, erscheint im Hinweisbanner)
          <input type="text" id="km-title" placeholder="z. B. Bruchrechnen – Doppelstunde" maxlength="60" />
        </label>
        <label class="km-field">Gültigkeitsdauer
          <select id="km-minutes">
            <option value="15">15 Minuten</option>
            <option value="30" selected>30 Minuten</option>
            <option value="45">45 Minuten</option>
            <option value="90">90 Minuten (Doppelstunde)</option>
            <option value="180">3 Stunden</option>
          </select>
        </label>
        <div class="km-post-list">
          ${posts
            .map(
              (p, i) => `
            <label class="km-post-item">
              <input type="checkbox" class="km-post-check" value="${escapeHtml(p.url)}" data-idx="${i}">
              <span class="km-post-title">${escapeHtml(p.title)}</span>
              <span class="km-post-meta">${folderLabel(p.category)}${p.subcategory ? " · " + subfolderLabel(p.subcategory) : ""}</span>
            </label>`
            )
            .join("")}
        </div>
        <div class="km-actions">
          <button type="button" class="protect-submit" id="km-generate" style="max-width:280px;">Link erstellen</button>
          <button type="button" class="protect-copy-btn" id="km-save-preset">Als Vorlage speichern</button>
        </div>
      </div>
      <div id="km-link-area" style="display:none; margin-top:18px;">
        <div id="km-print-sheet" class="print-sheet">
          <h2 id="km-print-title"></h2>
          <p id="km-print-meta"></p>
          <ul id="km-print-list"></ul>
        </div>
        <div class="protect-qr-wrap" id="km-qr-wrap"></div>
        <div class="protect-link-row no-print">
          <input type="text" id="km-link-out" readonly />
          <button class="protect-copy-btn" id="km-copy-btn">Kopieren</button>
        </div>
        <div class="protect-error no-print" id="km-copy-msg" style="color:#2F6F4F;"></div>
        <button type="button" class="protect-copy-btn no-print" id="km-print-btn" style="margin-top:10px;">Als Handzettel drucken</button>
      </div>
    </div>
  `;

  function renderPresetsList() {
    const el = document.getElementById("km-presets-list");
    if (!el) return;
    const presetsList = getKmPresets();
    if (!presetsList.length) {
      el.innerHTML = '<p class="km-presets-empty">Noch keine Vorlagen gespeichert.</p>';
      return;
    }
    el.innerHTML = presetsList
      .map(
        (p) => `
      <div class="km-preset-row">
        <span class="km-preset-name">${escapeHtml(p.name)}</span>
        <span class="km-preset-meta">${p.urls.length} Beiträge · ${p.minutes} Min.</span>
        <button type="button" class="km-preset-load" data-id="${escapeHtml(p.id)}">Laden</button>
        <button type="button" class="km-preset-delete" data-id="${escapeHtml(p.id)}" aria-label="Vorlage löschen">✕</button>
      </div>`
      )
      .join("");
    el.querySelectorAll(".km-preset-load").forEach((btn) => {
      btn.addEventListener("click", () => {
        const preset = getKmPresets().find((p) => p.id === btn.dataset.id);
        if (!preset) return;
        document.getElementById("km-title").value = preset.title || "";
        document.getElementById("km-minutes").value = String(preset.minutes || 30);
        document.querySelectorAll(".km-post-check").forEach((c) => {
          c.checked = preset.urls.indexOf(c.value) !== -1;
        });
      });
    });
    el.querySelectorAll(".km-preset-delete").forEach((btn) => {
      btn.addEventListener("click", () => {
        saveKmPresets(getKmPresets().filter((p) => p.id !== btn.dataset.id));
        renderPresetsList();
      });
    });
  }
  renderPresetsList();

  document.getElementById("km-save-preset").addEventListener("click", () => {
    const checked = Array.from(document.querySelectorAll(".km-post-check:checked")).map((c) => c.value);
    if (!checked.length) {
      alert("Bitte mindestens einen Beitrag auswählen.");
      return;
    }
    const titleVal = document.getElementById("km-title").value.trim();
    const name = (prompt("Name für diese Vorlage:", titleVal || "Neue Vorlage") || "").trim();
    if (!name) return;
    const minutes = Number(document.getElementById("km-minutes").value);
    const presetsList = getKmPresets();
    presetsList.unshift({ id: String(Date.now()), name: name.slice(0, 40), title: titleVal, minutes, urls: checked });
    saveKmPresets(presetsList);
    renderPresetsList();
  });

  document.getElementById("km-generate").addEventListener("click", () => {
    const checked = Array.from(document.querySelectorAll(".km-post-check:checked")).map((c) => c.value);
    if (!checked.length) {
      alert("Bitte mindestens einen Beitrag auswählen.");
      return;
    }
    const minutes = Number(document.getElementById("km-minutes").value);
    const title = document.getElementById("km-title").value.trim();
    const link = window.Protect.kursmappeLinkFor(checked, minutes, title);
    document.getElementById("km-link-out").value = link;
    document.getElementById("km-link-area").style.display = "block";
    if (window.Protect.renderQrCode) window.Protect.renderQrCode(document.getElementById("km-qr-wrap"), link);

    // Handzettel-Inhalt fürs Drucken (siehe .print-sheet in style.css) —
    // wird nur beim Drucken sichtbar, nicht am Bildschirm.
    const chosenPosts = checked.map((url) => posts.find((p) => p.url === url)).filter(Boolean);
    const expDate = new Date(Date.now() + minutes * 60000);
    const expStr = expDate.toLocaleString(t("dateLocale"), { day: "2-digit", month: "2-digit", year: "numeric", hour: "2-digit", minute: "2-digit" });
    document.getElementById("km-print-title").textContent = "" + (title || "Kursmappe");
    document.getElementById("km-print-meta").textContent = "Gültig bis " + expStr + " Uhr — kein Passwort nötig, einfach den QR-Code scannen.";
    document.getElementById("km-print-list").innerHTML = chosenPosts
      .map((p) => `<li>${escapeHtml(p.title)}</li>`)
      .join("");
  });
  document.getElementById("km-copy-btn").addEventListener("click", async () => {
    const out = document.getElementById("km-link-out");
    const msg = document.getElementById("km-copy-msg");
    try {
      await navigator.clipboard.writeText(out.value);
      msg.textContent = "Link kopiert!";
    } catch (e) {
      out.select();
      try {
        document.execCommand("copy");
        msg.textContent = "Link kopiert!";
      } catch (e2) {
        msg.textContent = "Bitte manuell kopieren.";
      }
    }
  });
  document.getElementById("km-print-btn").addEventListener("click", () => {
    if (window.Protect && window.Protect.printHandout) {
      const items = Array.from(document.querySelectorAll("#km-print-list li")).map((li) => li.textContent);
      window.Protect.printHandout({
        title: document.getElementById("km-print-title").textContent,
        meta: document.getElementById("km-print-meta").textContent,
        items: items,
        qrText: document.getElementById("km-link-out").value,
        filename: "kursmappe-handzettel.png"
      });
    } else {
      window.print();
    }
  });
}

/* ---------------------------------------------------------
   Kolleg:innen-Bereich — dritte Zugriffs-Ebene (Kolleg:innen-Kennwort,
   siehe protect.js), zusätzlich zu Schule nutzbar. Aktuell ein Grundgerüst
   mit Platz für Fortbildungsunterlagen; die Feedback-Auswertung ist bereits
   funktionsfähig.
--------------------------------------------------------- */
function renderKollegen(sub) {
  if (window.Protect) {
    window.Protect.removeShareButton();
    window.Protect.guard("kollegen", () => renderKollegenUnlocked(sub));
  } else {
    renderKollegenUnlocked(sub);
  }
}

function renderKollegenUnlocked(sub) {
  if (sub === "feedback") {
    renderKollegenFeedback();
    return;
  }
  if (sub === "bestenlisten") {
    renderKollegenBestenlisten();
    return;
  }
  breadcrumb.innerHTML = `<a href="#/">${t("home")}</a><span class="sep">›</span><span class="current">Kolleg:innen</span>`;
  content.innerHTML = `
    <h1 class="section-label">Kolleg:innen-Bereich</h1>
    <p style="color:var(--ink-soft); margin-top:-10px; margin-bottom:28px;">Interner Bereich für Kolleg:innen der GGL — Fortbildungsunterlagen, Vorlagen und Tool-Präsentationen aus dem iPad-Team. Noch im Aufbau.</p>
    <div class="folder-grid">
      <div class="folder-card is-placeholder" style="--i:0">
        <span class="folder-icon">📎</span>
        <h2>Fortbildungs-Vorlagen</h2>
        <span class="folder-count">Bald verfügbar</span>
      </div>
      <div class="folder-card is-placeholder" style="--i:1">
        <span class="folder-icon">🖥️</span>
        <h2>Tool-Präsentationen</h2>
        <span class="folder-count">Bald verfügbar</span>
      </div>
      <a class="folder-card" href="#/kollegen/feedback" style="--i:2">
        <span class="folder-icon">📊</span>
        <h2>Feedback-Auswertung</h2>
        <span class="folder-count">Rückmeldungen zu den Tools</span>
      </a>
      <a class="folder-card" href="#/kollegen/bestenlisten" style="--i:3">
        <span class="folder-icon">🏆</span>
        <h2>Bestenlisten</h2>
        <span class="folder-count">Einträge einsehen &amp; verwalten</span>
      </a>
    </div>
  `;
}

function renderKollegenFeedback() {
  const isFull = window.Protect && window.Protect.getAccess() === "full";
  breadcrumb.innerHTML = `<a href="#/">${t("home")}</a><span class="sep">›</span><a href="#/kollegen">Kolleg:innen</a><span class="sep">›</span><span class="current">Feedback-Auswertung</span>`;
  content.innerHTML = `
    <h1 class="section-label">Feedback-Auswertung</h1>
    <p style="color:var(--ink-soft); margin-top:-10px; margin-bottom:20px;">Rückmeldungen (👍/👎), die Lernende auf den einzelnen Werkzeug-Seiten abgegeben haben. „Letzte 7 Tage" zeigt nur die jüngsten Stimmen.</p>
    <div id="feedback-agg-list"><p class="empty-state">Lade Rückmeldungen …</p></div>
  `;
  if (!window.Protect || typeof window.Protect.loadFirebase !== "function") return;
  window.Protect.loadFirebase()
    .then(({ db }) => db.collection("tool_feedback").get())
    .then((snap) => {
      const agg = {};
      const sevenDaysAgo = Date.now() - 7 * 24 * 60 * 60 * 1000;
      snap.forEach((doc) => {
        const d = doc.data();
        if (!d || !d.tool) return;
        if (!agg[d.tool]) agg[d.tool] = { up: 0, down: 0, up7: 0, down7: 0, comments: [] };
        const recent = typeof d.ts === "number" && d.ts >= sevenDaysAgo;
        if (d.vote === "up") { agg[d.tool].up++; if (recent) agg[d.tool].up7++; }
        else if (d.vote === "down") { agg[d.tool].down++; if (recent) agg[d.tool].down7++; }
        if (d.comment) agg[d.tool].comments.push({ vote: d.vote, comment: d.comment });
      });
      const rows = Object.keys(agg).sort((a, b) => agg[b].up + agg[b].down - (agg[a].up + agg[a].down));
      const el = document.getElementById("feedback-agg-list");
      if (!el) return;
      if (!rows.length) {
        el.innerHTML = '<p class="empty-state">Noch keine Rückmeldungen.</p>';
        return;
      }
      const allComments = rows.flatMap((tool) => agg[tool].comments.map((c) => ({ tool, ...c })));
      el.innerHTML =
        '<table class="feedback-table"><thead><tr><th>Werkzeug</th><th>👍</th><th>👎</th><th>Letzte 7 Tage</th>' +
        (isFull ? "<th></th>" : "") +
        "</tr></thead><tbody>" +
        rows
          .map(
            (tool) => `<tr>
          <td>${escapeHtml(tool)}</td>
          <td>${agg[tool].up}</td>
          <td>${agg[tool].down}</td>
          <td>${agg[tool].up7}👍 / ${agg[tool].down7}👎</td>
          ${isFull ? `<td><button type="button" class="feedback-reset-btn" data-tool="${escapeHtml(tool)}">Zurücksetzen</button></td>` : ""}
        </tr>`
          )
          .join("") +
        "</tbody></table>" +
        (allComments.length
          ? '<h2 class="section-label" style="margin-top:32px;">Kommentare</h2><ul class="feedback-comments">' +
            allComments.map((c) => `<li><b>${escapeHtml(c.tool)}</b> ${c.vote === "up" ? "👍" : "👎"} — ${escapeHtml(c.comment)}</li>`).join("") +
            "</ul>"
          : "");
    })
    .catch(() => {
      const el = document.getElementById("feedback-agg-list");
      if (el) el.innerHTML = '<p class="empty-state">Konnte Rückmeldungen nicht laden (Firestore-Regeln prüfen).</p>';
    });
}

/* ---------------------------------------------------------
   Bestenlisten verwalten — dieselben Highscore-Daten wie das
   Bestenlisten-Widget auf den einzelnen Werkzeug-Seiten (protect.js),
   hier gebündelt einsehbar; mit vollem Zugang lassen sich einzelne
   Einträge entfernen (z. B. bei Unsinn in Name/Punktzahl).
--------------------------------------------------------- */
function loadHighscoreBlock(file, isFull) {
  const body = document.querySelector(`.hs-tool-body[data-file="${CSS.escape(file)}"]`);
  if (!body || !window.Protect || typeof window.Protect.loadFirebase !== "function") return;
  window.Protect.loadFirebase()
    .then(({ db }) => db.collection("highscores").where("tool", "==", file).orderBy("score", "desc").limit(10).get())
    .then((snap) => {
      if (!document.body.contains(body)) return;
      if (snap.empty) {
        body.innerHTML = '<p class="empty-state">Noch keine Einträge.</p>';
        return;
      }
      body.innerHTML =
        "<ol>" +
        snap.docs
          .map((d) => {
            const v = d.data();
            return `<li><span>${escapeHtml(v.name)}</span><b>${escapeHtml(String(v.score))}</b>${
              isFull ? `<button type="button" class="hs-delete-btn" data-id="${escapeHtml(d.id)}" data-file="${escapeHtml(file)}" aria-label="Eintrag löschen">✕</button>` : ""
            }</li>`;
          })
          .join("") +
        "</ol>";
    })
    .catch(() => {
      if (document.body.contains(body)) body.innerHTML = '<p class="empty-state">Bestenliste gerade nicht verfügbar.</p>';
    });
}

function renderKollegenBestenlisten() {
  const isFull = window.Protect && window.Protect.getAccess() === "full";
  breadcrumb.innerHTML = `<a href="#/">${t("home")}</a><span class="sep">›</span><a href="#/kollegen">Kolleg:innen</a><span class="sep">›</span><span class="current">Bestenlisten</span>`;
  const files = (window.Protect && window.Protect.HIGHSCORE_FILES) || [];
  content.innerHTML = `
    <h1 class="section-label">Bestenlisten</h1>
    <p style="color:var(--ink-soft); margin-top:-10px; margin-bottom:20px;">Höchste Punktzahlen pro Lernspiel.${isFull ? " Einträge lassen sich hier entfernen." : ""}</p>
    <div class="hs-tool-grid">
      ${files
        .map((f) => {
          const post = posts.find((p) => p.url === f);
          const label = post ? post.title : f;
          return `<div class="hs-tool-block">
          <h3>${escapeHtml(label)}</h3>
          <div class="hs-tool-body" data-file="${escapeHtml(f)}"><p class="empty-state">Lade …</p></div>
        </div>`;
        })
        .join("")}
    </div>
  `;
  files.forEach((f) => loadHighscoreBlock(f, isFull));
}

/* ---------------------------------------------------------
   Lebendiger Hero-Kopf: eine tageszeit-abhängige Begrüßung und ein
   paar Kennzahlen, die beim ersten Laden von 0 hochzählen. Läuft
   einmalig beim Start, unabhängig vom Router (Kopf bleibt bei jeder
   Route gleich stehen).
--------------------------------------------------------- */
function greetingForNow() {
  const h = new Date().getHours();
  const g = t("greeting");
  if (h < 5) return g.night;
  if (h < 11) return g.morning;
  if (h < 14) return g.noon;
  if (h < 18) return g.day;
  return g.evening;
}

function animateCount(el, target, duration) {
  const start = performance.now();
  function step(now) {
    const t = Math.min(1, (now - start) / duration);
    const eased = 1 - Math.pow(1 - t, 3);
    el.textContent = Math.round(eased * target);
    if (t < 1) requestAnimationFrame(step);
  }
  requestAnimationFrame(step);
}

function initHero() {
  const greetingEl = document.getElementById("hero-greeting");
  if (greetingEl) greetingEl.textContent = greetingForNow();

  const sloganEl = document.getElementById("hero-slogan");
  if (sloganEl) sloganEl.textContent = t("heroSlogan");

  const footerEl = document.getElementById("site-footer-text");
  if (footerEl) footerEl.textContent = t("footer");

  const statsEl = document.getElementById("hero-stats");
  if (!statsEl) return;
  const total = uniqueByUrl(posts).length;
  const recent = uniqueByUrl(posts.filter((p) => isWithinLast30Days(p.date))).length;
  const stats = [
    { value: total, label: t("statPost")(total) },
    { value: recent, label: t("statNew") }
  ];
  statsEl.innerHTML = stats
    .map(
      (s, i) => `
    <div class="hero-stat" style="--i:${i}">
      <span class="hero-stat-value" data-target="${s.value}">0</span>
      <span class="hero-stat-label">${s.label}</span>
    </div>`
    )
    .join("");
  statsEl.querySelectorAll(".hero-stat-value").forEach((el) => {
    animateCount(el, Number(el.dataset.target), 900);
  });
}

/* ---------------------------------------------------------
   Einstellungen in der Seitenleiste: Darstellung (Nacht/Hell)
   und Sprache (DE/EN). Standard ist "Nacht"; die Wahl wird in
   localStorage gemerkt und per data-theme auf <html> gesetzt.
--------------------------------------------------------- */
const THEME_KEY = "myhome_theme";

/* Standard ist der Nachtmodus (Weltraum-Hintergrund); "Hell" dimmt die Szene. */
function getStoredTheme() {
  try {
    return localStorage.getItem(THEME_KEY) === "light" ? "light" : "dark";
  } catch (e) {
    return "dark";
  }
}

function applyThemeAttribute(theme) {
  document.documentElement.setAttribute("data-theme", theme === "light" ? "light" : "dark");
}

function setThemeMode(mode) {
  const theme = mode === "light" ? "light" : "dark";
  try {
    localStorage.setItem(THEME_KEY, theme);
  } catch (e) {}
  applyThemeAttribute(theme);
  updateSettingsUI();
}

function updateSettingsUI() {
  const mode = getStoredTheme();
  document.querySelectorAll("[data-theme-set]").forEach((b) => {
    b.setAttribute("aria-pressed", String(b.dataset.themeSet === mode));
  });
  const lang = getLang();
  document.querySelectorAll("[data-lang-set]").forEach((b) => {
    b.setAttribute("aria-pressed", String(b.dataset.langSet === lang));
  });
  const txt = (id, key) => { const el = document.getElementById(id); if (el) el.textContent = t(key); };
  txt("set-theme-label", "setTheme");
  txt("set-lang-label", "setLang");
  if (typeof updateLookTexts === "function") updateLookTexts();
  const setBtnText = (sel, key) => { const el = document.querySelector(sel); if (el) el.textContent = t(key); };
  setBtnText('[data-theme-set="light"]', "themeLight");
  setBtnText('[data-theme-set="dark"]', "themeDark");
  const menuBtn = document.getElementById("menu-toggle");
  if (menuBtn) menuBtn.setAttribute("aria-label", t("menuOpen"));
  const closeBtn = document.getElementById("sidebar-close");
  if (closeBtn) closeBtn.setAttribute("aria-label", t("menuClose"));
  const searchFab = document.getElementById("search-fab");
  if (searchFab) searchFab.setAttribute("aria-label", t("searchOpen"));
  const clearBtn = document.getElementById("side-search-clear");
  if (clearBtn) clearBtn.setAttribute("aria-label", t("searchClear"));
  const input = document.getElementById("site-search");
  if (input) {
    input.setAttribute("placeholder", t("searchPlaceholder"));
    input.setAttribute("aria-label", t("searchLabel"));
  }
  document.documentElement.lang = lang;
}

function initSettings() {
  applyThemeAttribute(getStoredTheme());
  updateSettingsUI();
  document.querySelectorAll("[data-theme-set]").forEach((b) => {
    b.addEventListener("click", () => setThemeMode(b.dataset.themeSet));
  });
  document.querySelectorAll("[data-lang-set]").forEach((b) => {
    b.addEventListener("click", () => {
      if (b.dataset.langSet === getLang()) return;
      setLang(b.dataset.langSet);
      updateSettingsUI();
      initHero();
      renderSidebarNav();
      renderSearchResults();
      render();
    });
  });
}

/* ---------------------------------------------------------
   Aussehen: Glas-Unschärfe, Deckkraft, Abdunklung, Akzentfarbe,
   Sternschnuppen, Bewegung und die Leiste am Rand. Gespeichert pro
   Gerät unter "myhome_look". Das Skript im <head> von index.html wendet
   dieselben Werte schon vor dem ersten Bild an (gleiche Logik!).
--------------------------------------------------------- */
const LOOK_KEY = "myhome_look";
const LOOK_DEFAULT = { blur: 16, glass: 100, dim: 0, accent: "none", rail: true, stars: true, motion: true };
const LOOK_ACCENTS = { none: "", blue: "#4F7BFF", violet: "#A46BFF", magenta: "#F25FB0", orange: "#FF9A4D", green: "#34C759", red: "#E0483D" };
const LOOK_GLYPH = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 21v-7M4 10V3M12 21v-9M12 8V3M20 21v-5M20 12V3M1 14h6M9 8h6M17 16h6"/></svg>';
const SEARCH_GLYPH = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="7"/><path d="m21 21-4.3-4.3"/></svg>';

function getLook() {
  let stored = {};
  try { stored = JSON.parse(localStorage.getItem(LOOK_KEY) || "{}") || {}; } catch (e) {}
  return Object.assign({}, LOOK_DEFAULT, stored);
}

function saveLook(look) {
  const diff = {};
  Object.keys(LOOK_DEFAULT).forEach((k) => { if (look[k] !== LOOK_DEFAULT[k]) diff[k] = look[k]; });
  try {
    if (Object.keys(diff).length) localStorage.setItem(LOOK_KEY, JSON.stringify(diff));
    else localStorage.removeItem(LOOK_KEY);
  } catch (e) {}
}

function applyLook(look) {
  const root = document.documentElement;
  const st = root.style;
  const setVar = (name, val, isDefault) => (isDefault ? st.removeProperty(name) : st.setProperty(name, val));
  setVar("--look-blur", look.blur + "px", look.blur === LOOK_DEFAULT.blur);
  setVar("--glass-mul", String(look.glass / 100), look.glass === LOOK_DEFAULT.glass);
  setVar("--bg-dim", String(look.dim / 100), look.dim === LOOK_DEFAULT.dim);
  const accent = LOOK_ACCENTS[look.accent] || "";
  setVar("--accent", accent, !accent);
  root.classList.toggle("has-accent", !!accent);
  root.classList.toggle("has-rail", look.rail !== false);
  root.classList.toggle("no-stars", look.stars === false);
  root.classList.toggle("calm", look.motion === false);
}

function setLook(patch) {
  const look = Object.assign(getLook(), patch);
  saveLook(look);
  applyLook(look);
  updateLookUI(look);
}

const LOOK_RANGES = [
  { id: "look-blur", key: "blur", unit: " px" },
  { id: "look-glass", key: "glass", unit: " %" },
  { id: "look-dim", key: "dim", unit: " %" }
];

function updateLookUI(look) {
  look = look || getLook();
  LOOK_RANGES.forEach((r) => {
    const input = document.getElementById(r.id);
    const out = document.getElementById(r.id + "-out");
    if (!input) return;
    input.value = look[r.key];
    const pct = ((look[r.key] - input.min) / (input.max - input.min)) * 100;
    input.style.setProperty("--fill", pct + "%");
    if (out) out.textContent = look[r.key] + r.unit;
  });
  document.querySelectorAll("#look-swatches [data-accent]").forEach((b) => b.setAttribute("aria-pressed", String(b.dataset.accent === look.accent)));
  const sw = (id, on) => { const el = document.getElementById(id); if (el) el.setAttribute("aria-checked", String(on)); };
  sw("look-rail", look.rail !== false);
  sw("look-stars", look.stars !== false);
  sw("look-motion", look.motion === false);
}

function updateLookTexts() {
  const txt = (id, key) => { const el = document.getElementById(id); if (el) el.textContent = t(key); };
  txt("set-look-label", "setLook");
  txt("look-open", "lookOpen");
  txt("look-title", "lookTitle");
  txt("look-lead", "lookLead");
  txt("look-theme-label", "setTheme");
  txt("look-blur-label", "lookBlur");
  txt("look-glass-label", "lookGlass");
  txt("look-dim-label", "lookDim");
  txt("look-accent-label", "lookAccent");
  txt("look-rail-label", "lookRail");
  txt("look-rail-hint", "lookRailHint");
  txt("look-stars-label", "lookStars");
  txt("look-stars-hint", "lookStarsHint");
  txt("look-motion-label", "lookMotion");
  txt("look-motion-hint", "lookMotionHint");
  txt("look-reset", "lookReset");
  document.querySelectorAll('#look-panel [data-theme-set="light"]').forEach((b) => (b.textContent = t("themeLight")));
  document.querySelectorAll('#look-panel [data-theme-set="dark"]').forEach((b) => (b.textContent = t("themeDark")));
  const close = document.getElementById("look-close");
  if (close) close.setAttribute("aria-label", t("lookClose"));
  const names = t("accentNames");
  document.querySelectorAll("#look-swatches [data-accent]").forEach((b) => {
    b.setAttribute("aria-label", names[b.dataset.accent] || b.dataset.accent);
    b.title = names[b.dataset.accent] || "";
  });
  const rail = document.getElementById("rail");
  if (rail) rail.setAttribute("aria-label", t("railLabel"));
}

function isLookOpen() {
  return document.documentElement.classList.contains("look-open");
}

function openLook() {
  closeSidebar(false);
  closeSearch(false);
  document.documentElement.classList.add("look-open");
  const panel = document.getElementById("look-panel");
  panel.setAttribute("aria-hidden", "false");
  document.querySelectorAll("[aria-controls='look-panel']").forEach((b) => b.setAttribute("aria-expanded", "true"));
  updateLookUI();
  renderRail();
  setTimeout(() => panel.focus({ preventScroll: true }), 60);
}

function closeLook(returnFocus) {
  if (!isLookOpen()) return;
  document.documentElement.classList.remove("look-open");
  document.getElementById("look-panel").setAttribute("aria-hidden", "true");
  document.querySelectorAll("[aria-controls='look-panel']").forEach((b) => b.setAttribute("aria-expanded", "false"));
  renderRail();
  if (returnFocus) {
    const btn = document.querySelector(".rail [data-rail='look']");
    if (btn && document.documentElement.classList.contains("has-rail")) btn.focus({ preventScroll: true });
  }
}

function initLook() {
  const panel = document.getElementById("look-panel");
  if (!panel) return;
  const sw = document.getElementById("look-swatches");
  sw.innerHTML = Object.keys(LOOK_ACCENTS).map((k) => `<button type="button" data-accent="${k}" aria-pressed="false"${LOOK_ACCENTS[k] ? ` style="background:${LOOK_ACCENTS[k]}"` : ""}></button>`).join("");
  sw.addEventListener("click", (e) => { const b = e.target.closest("[data-accent]"); if (b) setLook({ accent: b.dataset.accent }); });
  LOOK_RANGES.forEach((r) => {
    const input = document.getElementById(r.id);
    if (input) input.addEventListener("input", () => setLook({ [r.key]: Number(input.value) }));
  });
  document.getElementById("look-rail").addEventListener("click", () => setLook({ rail: !(getLook().rail !== false) }));
  document.getElementById("look-stars").addEventListener("click", () => setLook({ stars: !(getLook().stars !== false) }));
  document.getElementById("look-motion").addEventListener("click", () => setLook({ motion: getLook().motion === false }));
  document.getElementById("look-reset").addEventListener("click", () => setLook(Object.assign({}, LOOK_DEFAULT)));
  document.getElementById("look-close").addEventListener("click", () => closeLook(true));
  document.getElementById("look-backdrop").addEventListener("click", () => closeLook(false));
  const openBtn = document.getElementById("look-open");
  if (openBtn) openBtn.addEventListener("click", openLook);
  document.addEventListener("keydown", (e) => { if (e.key === "Escape" && isLookOpen()) closeLook(true); });
  applyLook(getLook());
  updateLookUI();
  updateLookTexts();
}

/* ---------------------------------------------------------
   Minimierte Leiste am Rand: Symbole für alle Bereiche, Suche und
   Aussehen. Der oberste Knopf klappt die volle Seitenleiste auf.
--------------------------------------------------------- */
function renderRail() {
  const rail = document.getElementById("rail");
  if (!rail || typeof folderStructure === "undefined") return;
  const seg = currentSegments();
  const route = seg.join("/");
  const lockOf = (id) => (window.Protect ? !window.Protect.isCategoryAllowed(id) : false);
  const item = (href, icon, label, active, extra) =>
    `<a class="rail-btn${active ? " is-active" : ""}${extra || ""}" href="${href}"${active ? ' aria-current="page"' : ""} aria-label="${escapeHtml(label)}">${icon}<span class="rail-name" aria-hidden="true">${escapeHtml(label)}</span><span class="rail-tip" aria-hidden="true">${escapeHtml(label)}</span></a>`;
  let html = `<button type="button" class="rail-btn rail-brand" data-rail="expand" aria-controls="sidebar" aria-expanded="${isSidebarOpen()}" aria-label="${escapeHtml(t("railExpand"))}"><img src="assets/app-icon-v3-96.png" alt=""><span class="rail-more" aria-hidden="true">${CHEVRON_GLYPH}</span><span class="rail-name" aria-hidden="true">${escapeHtml(t("railMenu"))}</span><span class="rail-tip" aria-hidden="true">${escapeHtml(t("railExpand"))}</span></button>`;
  html += '<span class="rail-sep" aria-hidden="true"></span>';
  html += item("#/", sideIcon("home"), t("home"), route === "");
  html += item("#/neueste", sideIcon("neueste"), folderLabel("neueste"), seg[0] === "neueste", (lockOf("neueste") ? " is-locked" : "") + " rail-opt");
  Object.keys(folderStructure).forEach((id) => {
    html += item(`#/${id}`, sideIcon(id), folderLabel(id), seg[0] === id, lockOf(id) ? " is-locked" : "");
  });
  html += item("#/promptlabor", sideIcon("prompt"), t("promptlabLabel"), seg[0] === "promptlabor", " rail-opt");
  html += item("#/programme", sideIcon("programs"), t("programsLabel"), seg[0] === "programme", " rail-opt");
  html += item("newsletter.html", sideIcon("newsletter"), t("newsletterLabel"), false, " rail-opt");
  html += '<span class="rail-sep" aria-hidden="true"></span>';
  html += `<button type="button" class="rail-btn${isSearchOpen() ? " is-active" : ""}" data-rail="search" aria-label="${escapeHtml(t("railSearch"))}">${SEARCH_GLYPH}<span class="rail-name" aria-hidden="true">${escapeHtml(t("railSearch"))}</span><span class="rail-tip" aria-hidden="true">${escapeHtml(t("railSearch"))}</span></button>`;
  html += `<button type="button" class="rail-btn rail-opt${isLookOpen() ? " is-active" : ""}" data-rail="look" aria-controls="look-panel" aria-expanded="${isLookOpen()}" aria-label="${escapeHtml(t("railLook"))}">${LOOK_GLYPH}<span class="rail-tip" aria-hidden="true">${escapeHtml(t("railLook"))}</span></button>`;
  rail.innerHTML = html;
}

function initRail() {
  const rail = document.getElementById("rail");
  if (!rail) return;
  /* Liquid-Glass-Bewegung wie im Referenzvideo (liquid-nav.js): Glas-Kapsel gleitet als Tropfen
     zum aktiven Eintrag, ein Hinweisschild folgt dem Zeiger, die Seitenleiste wächst aus der Leiste. */
  if (window.GlasLinse) GlasLinse.anbringen(rail, { item: ".rail-btn", aktiv: ".is-active" });
  if (window.LiquidNav) {
    const html = document.documentElement;
    LiquidNav.attach(rail, {
      item: ".rail-btn", active: ".lens-uebernimmt", hover: false, collapsed: () => true,
      tip: (el) => (el.querySelector(".rail-tip") || {}).textContent || el.getAttribute("aria-label") || ""
    });
    LiquidNav.attach(document.getElementById("sidebar-nav"), {
      item: ".side-link, .side-sublink", active: ".side-link.is-active, .side-sublink.is-active"
    });
    LiquidNav.morph(document.getElementById("sidebar"), rail, "sidebar-open", {
      when: () => html.classList.contains("has-rail") && window.innerWidth > 760,
      items: ".side-head, .side-search, .side-link, .side-sublink, .side-settings"
    });
  }
  rail.addEventListener("click", (e) => {
    const b = e.target.closest("[data-rail]");
    if (!b) { closeLook(false); return; }
    const what = b.dataset.rail;
    if (what === "expand") openSidebar();
    else if (what === "search") { closeLook(false); isSearchOpen() ? closeSearch(true) : openSearch(); renderRail(); }
    else if (what === "look") isLookOpen() ? closeLook(true) : openLook();
  });
}

/* ---------------------------------------------------------
   Seitenleiste: Menü über alle Bereiche, Suche, Einstellungen.
   Gleitet als Glas-Fläche über die Inhalte (Schließen per Esc, Klick
   daneben, Schließen-Knopf oder Navigation). "/" öffnet sie mit
   fokussierter Suche.
--------------------------------------------------------- */
const PROMPT_GLYPH = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 5.5h16v10H9.5L5.5 19v-3.5H4z"/><path d="m8.5 9.5 2 1.5-2 1.5M12.5 12.5h3"/></svg>';
const PROGRAM_GLYPH = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="12.5" rx="2"/><path d="M8.5 20h7M12 16.5V20"/><path d="M12 7v5.5m-2.3-2.2L12 12.6l2.3-2.3"/></svg>';
const NEWSLETTER_GLYPH = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="5" width="18" height="14" rx="2.2"/><path d="m3.8 6.8 8.2 6.2 8.2-6.2"/></svg>';
const HOME_GLYPH = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3.5 11.2 12 4l8.5 7.2"/><path d="M5.5 10v9.5h4.6v-5.2h3.8v5.2h4.6V10"/></svg>';
const ADMIN_GLYPH = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.7 1.7 0 0 0 .3 1.9l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.9-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 1.7 1.7 0 0 0-1.9.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.9 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1.1 1.7 1.7 0 0 0-.3-1.9l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.9.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.9-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.9V9a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z"/></svg>';
const CHEVRON_GLYPH = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="m9 6 6 6-6 6"/></svg>';

const sidebarEl = document.getElementById("sidebar");
const sidebarNavEl = document.getElementById("sidebar-nav");
const sideResultsEl = document.getElementById("side-results");
const searchInputEl = document.getElementById("site-search");
const searchClearEl = document.getElementById("side-search-clear");
const openGroups = new Set();

function isSidebarOpen() {
  return document.documentElement.classList.contains("sidebar-open");
}

function openSidebar() {
  closeSearch(false);
  document.documentElement.classList.add("sidebar-open");
  sidebarEl.setAttribute("aria-hidden", "false");
  const toggle = document.getElementById("menu-toggle");
  if (toggle) toggle.setAttribute("aria-expanded", "true");
  renderSidebarNav();
  setTimeout(() => sidebarEl.focus({ preventScroll: true }), 60);
  /* Kapsel erst nach dem Aufklappen genau ausrichten (vorher ist die Leiste noch skaliert). */
  setTimeout(() => sidebarNavEl._lq && sidebarNavEl._lq.sync(false), 720);
}

function closeSidebar(returnFocus) {
  if (!isSidebarOpen()) return;
  document.documentElement.classList.remove("sidebar-open");
  sidebarEl.setAttribute("aria-hidden", "true");
  const toggle = document.getElementById("menu-toggle");
  if (toggle) {
    toggle.setAttribute("aria-expanded", "false");
    if (returnFocus) {
      const railBrand = document.querySelector(".rail [data-rail='expand']");
      (toggle.offsetParent === null && railBrand ? railBrand : toggle).focus({ preventScroll: true });
    }
  }
}

function isSearchOpen() {
  return document.documentElement.classList.contains("search-open");
}

function openSearch() {
  closeSidebar(false);
  document.documentElement.classList.add("search-open");
  const panel = document.getElementById("search-panel");
  const fab = document.getElementById("search-fab");
  if (panel) panel.setAttribute("aria-hidden", "false");
  if (fab) fab.setAttribute("aria-expanded", "true");
  renderRail();
  setTimeout(() => searchInputEl && searchInputEl.focus(), 60);
}

function closeSearch(returnFocus) {
  if (!isSearchOpen()) return;
  document.documentElement.classList.remove("search-open");
  const panel = document.getElementById("search-panel");
  const fab = document.getElementById("search-fab");
  if (panel) panel.setAttribute("aria-hidden", "true");
  if (fab) {
    fab.setAttribute("aria-expanded", "false");
  }
  renderRail();
  if (returnFocus) {
    const railBtn = document.querySelector(".rail [data-rail='search']");
    const back = fab && fab.offsetParent !== null ? fab : railBtn;
    if (back) back.focus({ preventScroll: true });
  }
}

function currentSegments() {
  return parseHash();
}

function sideIcon(id) {
  const glyph = id === "home" ? HOME_GLYPH : id === "admin" ? ADMIN_GLYPH : id === "prompt" ? PROMPT_GLYPH : id === "programs" ? PROGRAM_GLYPH : id === "newsletter" ? NEWSLETTER_GLYPH : MINI_ICONS[id] || "";
  return `<span class="side-ico side-ico--${id}" aria-hidden="true">${glyph}</span>`;
}

function renderSidebarNav() {
  if (!sidebarNavEl) return;
  const seg = currentSegments();
  const route = seg.join("/");
  const lockOf = (id) => (window.Protect ? !window.Protect.isCategoryAllowed(id) : false);
  const lockMark = (id) => (lockOf(id) ? `<span class="side-lock" aria-hidden="true">${LOCK_GLYPH}</span>` : "");
  const cls = (active, locked) => "side-link" + (active ? " is-active" : "") + (locked ? " is-locked" : "");
  const cur = (active) => (active ? ' aria-current="page"' : "");

  let html = "";
  html += `<div class="side-row"><a class="${cls(route === "", false)}" href="#/"${cur(route === "")}>${sideIcon("home")}<span class="side-text">${escapeHtml(t("home"))}</span></a></div>`;
  const newCount = uniqueByUrl(posts.filter((p) => isWithinLast30Days(p.date))).length;
  html += `<div class="side-row"><a class="${cls(route === "neueste", lockOf("neueste"))}" href="#/neueste"${cur(route === "neueste")}>${sideIcon("neueste")}<span class="side-text">${escapeHtml(folderLabel("neueste"))}</span>${lockMark("neueste")}<span class="side-count">${newCount}</span></a></div>`;

  Object.entries(folderStructure).forEach(([id, f]) => {
    const subs = f.subfolders
      .map((sf) => ({ id: sf.id, count: posts.filter((p) => p.category === id && p.subcategory === sf.id).length }))
      .filter((s2) => s2.count > 0);
    const total = uniqueByUrl(posts.filter((p) => p.category === id)).length;
    const active = seg[0] === id;
    if (active) openGroups.add(id);
    const open = openGroups.has(id);
    const locked = lockOf(id);
    html += `<div class="side-group${open ? " is-open" : ""}" data-group="${id}">
      <div class="side-row">
        <a class="${cls(active && seg.length === 1, locked)}" href="#/${id}"${cur(active && seg.length === 1)}>${sideIcon(id)}<span class="side-text">${escapeHtml(folderLabel(id))}</span>${lockMark(id)}<span class="side-count">${total}</span></a>
        ${subs.length ? `<button type="button" class="side-expand" data-expand="${id}" aria-expanded="${open}" aria-label="${escapeHtml(t("expandLabel"))}">${CHEVRON_GLYPH}</button>` : ""}
      </div>
      ${subs.length ? `<div class="side-sub"><div>${subs.map((s2) => {
        const a2 = active && seg[1] === s2.id;
        return `<a class="side-sublink${a2 ? " is-active" : ""}" href="#/${id}/${s2.id}"${cur(a2)}><span class="side-text">${escapeHtml(subfolderLabel(s2.id))}</span><span class="side-count">${s2.count}</span></a>`;
      }).join("")}</div></div>` : ""}
    </div>`;
  });

  html += `<div class="side-label">${escapeHtml(t("promptlabLabel"))}</div>`;
  html += `<div class="side-row"><a class="${cls(route === "promptlabor", false)}" href="#/promptlabor"${cur(route === "promptlabor")}>${sideIcon("prompt")}<span class="side-text">${escapeHtml(t("promptlabLabel"))}</span></a></div>`;
  html += `<div class="side-row"><a class="${cls(route === "promptlabor/slash-codes", false)}" href="#/promptlabor/slash-codes"${cur(route === "promptlabor/slash-codes")}>${sideIcon("prompt")}<span class="side-text">${escapeHtml(t("slashLabel"))}</span></a></div>`;

  html += `<div class="side-label">${escapeHtml(t("programsLabel"))}</div>`;
  html += `<div class="side-row"><a class="${cls(seg[0] === "programme", false)}" href="#/programme"${cur(seg[0] === "programme")}>${sideIcon("programs")}<span class="side-text">${escapeHtml(t("programsLabel"))}</span><span class="side-count">${PROGRAMS.length}</span></a></div>`;
  html += `<div class="side-row"><a class="${cls(false, false)}" href="newsletter.html">${sideIcon("newsletter")}<span class="side-text">${escapeHtml(t("newsletterLabel"))}</span></a></div>`;

  html += `<div class="side-label" id="side-admin-label" style="display:none">${escapeHtml(t("navAdmin"))}</div>`;
  html += `<div class="side-row"><a class="${cls(route === "kollegen" || route.startsWith("kollegen/"), false)}" href="#/kollegen" id="kollegen-nav-link" style="display:none">${sideIcon("admin")}<span class="side-text">${escapeHtml(t("kollegenLabel"))}</span></a></div>`;
  html += `<div class="side-row"><a class="${cls(route === "kursmappe-erstellen", false)}" href="#/kursmappe-erstellen" id="kursmappe-nav-link" style="display:none">${sideIcon("admin")}<span class="side-text">${escapeHtml(t("kursmappeLabel"))}</span></a></div>`;
  sidebarNavEl.innerHTML = html;
  updateAdminNavLinks();
  renderRail();
}

function renderSearchResults() {
  if (!sideResultsEl || !searchInputEl) return;
  const raw = searchInputEl.value.trim();
  const q = raw.toLowerCase();
  if (searchClearEl) searchClearEl.hidden = !searchInputEl.value;
  if (!q) {
    sideResultsEl.hidden = true;
    sideResultsEl.innerHTML = "";
    return;
  }
  sideResultsEl.hidden = false;
  // Suche läuft über den gerade angezeigten (lokalisierten) Text, damit
  // Treffer und sichtbarer Titel/Beschreibung immer zusammenpassen.
  const matches = uniqueByUrl(posts
    .filter((p0) => {
      if (!isPostAllowed(p0)) return false;
      const p = localizePost(p0);
      return p.title.toLowerCase().includes(q) || p.excerpt.toLowerCase().includes(q);
    })
    .sort((a, b) => b.date.localeCompare(a.date)));
  if (!matches.length) {
    sideResultsEl.innerHTML = `<p class="side-empty">${t("searchEmpty")(escapeHtml(raw))}</p>`;
    return;
  }
  sideResultsEl.innerHTML =
    `<p class="side-result-count">${t("searchResults")(matches.length, escapeHtml(raw))}</p>` +
    matches
      .map((p0) => {
        const p = localizePost(p0);
        const isExternal = /^https?:\/\//i.test(p.url);
        const attrs = isExternal ? ' target="_blank" rel="noopener noreferrer"' : "";
        const where = [folderStructure[p.category] ? folderLabel(p.category) : p.category, p.subcategory ? subfolderLabel(p.subcategory) : ""].filter(Boolean).join(" · ");
        return `<a class="side-result" href="${escapeHtml(p.url)}"${attrs}>
          <span class="side-result-emoji" aria-hidden="true"><span class="icon-badge icon-badge--${p.category}">${MINI_ICONS[p.category] || ""}</span></span>
          <span><b>${highlightMatch(p.title, raw)}</b><small>${escapeHtml(where)}</small></span>
        </a>`;
      })
      .join("");
}

function initSidebar() {
  const toggle = document.getElementById("menu-toggle");
  const searchFab = document.getElementById("search-fab");
  const closeBtn = document.getElementById("sidebar-close");
  const backdrop = document.getElementById("sidebar-backdrop");
  if (!sidebarEl) return;

  toggle.addEventListener("click", () => (isSidebarOpen() ? closeSidebar(true) : openSidebar()));
  searchFab.addEventListener("click", () => (isSearchOpen() ? closeSearch(true) : openSearch()));
  document.getElementById("search-backdrop").addEventListener("click", () => closeSearch(false));
  closeBtn.addEventListener("click", () => closeSidebar(true));
  backdrop.addEventListener("click", () => closeSidebar(false));

  // Navigation (innere Links) schließt die Leiste — auch wenn nur der
  // Hash gleich bleibt (z. B. erneuter Klick auf "Start").
  sidebarEl.addEventListener("click", (e) => {
    const expand = e.target.closest("[data-expand]");
    if (expand) {
      const id = expand.dataset.expand;
      const grp = expand.closest(".side-group");
      const open = !grp.classList.contains("is-open");
      grp.classList.toggle("is-open", open);
      expand.setAttribute("aria-expanded", String(open));
      if (open) openGroups.add(id);
      else openGroups.delete(id);
      return;
    }
    const link = e.target.closest("a[href]");
    if (link) closeSidebar(false);
  });

  searchInputEl.addEventListener("input", renderSearchResults);
  searchInputEl.addEventListener("keydown", (e) => {
    if (e.key === "Enter") {
      const first = sideResultsEl.querySelector("a.side-result");
      if (first) first.click();
    }
  });
  searchClearEl.addEventListener("click", () => {
    searchInputEl.value = "";
    renderSearchResults();
    searchInputEl.focus();
  });

  // buildspaceos.de/?q=Begriff öffnet direkt die Suche (z. B. aus dem Cockpit).
  try {
    const q0 = new URLSearchParams(location.search).get("q");
    if (q0) {
      searchInputEl.value = q0.slice(0, 80);
      setTimeout(() => { openSearch(); renderSearchResults(); }, 120);
    }
  } catch (e) {}

  // Klick auf ein Suchergebnis schließt die Suche.
  sideResultsEl.addEventListener("click", (e) => {
    if (e.target.closest("a[href]")) closeSearch(false);
  });

  document.addEventListener("keydown", (e) => {
    if (e.key !== "Escape") return;
    if (isSearchOpen()) closeSearch(true);
    else if (isSidebarOpen()) closeSidebar(true);
  });

  // Tastatur-Fokus bleibt im geöffneten Menü bzw. in der Suche.
  document.addEventListener("keydown", (e) => {
    if (e.key !== "Tab") return;
    const box = isSearchOpen() ? document.getElementById("search-panel") : isSidebarOpen() ? sidebarEl : null;
    if (!box) return;
    const items = Array.from(box.querySelectorAll('a[href], button:not([disabled]), input, [tabindex]:not([tabindex="-1"])')).filter((el) => el.offsetParent !== null || el === document.activeElement);
    if (!items.length) return;
    const first = items[0], last = items[items.length - 1];
    if (e.shiftKey && (document.activeElement === first || document.activeElement === box)) { e.preventDefault(); last.focus(); }
    else if (!e.shiftKey && document.activeElement === last) { e.preventDefault(); first.focus(); }
    else if (!box.contains(document.activeElement)) { e.preventDefault(); first.focus(); }
  });

  // "Zum Inhalt springen": nicht über den Hash (der würde den Router auslösen).
  const skip = document.getElementById("skip-link");
  if (skip) skip.addEventListener("click", (e) => {
    e.preventDefault();
    const m = document.getElementById("main");
    if (m) { m.focus({ preventScroll: false }); m.scrollIntoView(); }
  });
}

document.addEventListener("DOMContentLoaded", () => {
  initSettings();
  initLook();
  initSidebar();
  initRail();
  renderSidebarNav();
  initHero();
});

/* ---------------------------------------------------------
   Service Worker — macht buildspace installierbar (siehe
   buildspace-v3.webmanifest) und auch offline nutzbar, z. B. bei schwachem
   Schul-WLAN oder nach dem Hinzufügen zum iPad-Homescreen. Registrierung
   schlägt in nicht unterstützenden Kontexten einfach folgenlos fehl.
--------------------------------------------------------- */
if ("serviceWorker" in navigator) {
  window.addEventListener("load", () => {
    navigator.serviceWorker.register("sw.js").catch(() => {});
    /* Tools erst in Ruhe vorab laden, wenn die Startseite fertig ist – nicht im Datensparmodus. */
    const c = navigator.connection;
    if (c && (c.saveData || /2g/.test(c.effectiveType || ""))) return;
    setTimeout(() => {
      navigator.serviceWorker.ready.then((r) => r.active && r.active.postMessage("vorladen")).catch(() => {});
    }, 8000);
  });
}

/* Schon beim Berühren einer Karte das Tool holen: Bis der Finger losgelassen ist,
   ist die Seite oft da. Der Service Worker gibt sie dann direkt weiter. */
if ("serviceWorker" in navigator) {
  const vorab = (e) => {
    const a = e.target.closest && e.target.closest(".post-card-link, a.side-result");
    if (!a || !navigator.serviceWorker.controller || a.origin !== location.origin || a.dataset.vorab) return;
    if (!/\.html$|\/$/.test(a.pathname) || a.pathname === location.pathname) return;
    a.dataset.vorab = "1";
    setTimeout(() => delete a.dataset.vorab, 8000);
    fetch(a.href).catch(() => {});
  };
  document.addEventListener("pointerdown", vorab, { passive: true });
  document.addEventListener("pointerover", (e) => { if (e.pointerType === "mouse") vorab(e); }, { passive: true });
}

/* Bei einer aktiven "Für Lernende freigeben"-Freigabe merken wir uns den
   Hash, mit dem die Seite geöffnet wurde — das ist die einzige Route, die
   während der Freigabe erreichbar sein soll. Start, "Neueste" und andere
   Kategorien werden dann kommentarlos (ohne Passwortabfrage) dorthin
   zurückgeleitet, statt angezeigt zu werden. */
let shareHomeHash = null;
let shareHomeCaptured = false;

function ensureShareHomeHash() {
  if (shareHomeCaptured) return;
  shareHomeCaptured = true;
  if (window.Protect && window.Protect.isShareMode()) {
    shareHomeHash = location.hash || "#/";
  }
}

function isAllowedRoute(segments) {
  if (window.Protect && window.Protect.isVertretungMode && window.Protect.isVertretungMode()) {
    return segments[0] === "vertretung";
  }
  if (window.Protect && window.Protect.isKursmappeMode && window.Protect.isKursmappeMode()) {
    return segments[0] === "kursmappe";
  }
  if (!(window.Protect && window.Protect.isShareMode())) return true;
  if (segments.length === 0) return false;
  if (segments[0] === "neueste") return false;
  return window.Protect.isRouteAllowed(segments[0]);
}

/* Blendet die beiden Verwaltungs-Links oben in der Navigation je nach
   Zugriffs-Ebene ein/aus: "Kolleg:innen" für volle und Kolleg:innen-
   Zugänge, "Kursmappe erstellen" nur für den vollen Zugang (Marc). */
/* Kolleg:innen-Bereich: vorübergehend ausgeblendet (Menü-Eintrag und Seite #/kollegen).
   Zum Wieder-Einschalten hier UND in protect.js (KOLLEGEN_AKTIV) auf true setzen. */
const KOLLEGEN_AKTIV = false;

function updateAdminNavLinks() {
  const access = window.Protect ? window.Protect.getAccess() : null;
  const kollegenLink = document.getElementById("kollegen-nav-link");
  const kursmappeLink = document.getElementById("kursmappe-nav-link");
  const showKollegen = KOLLEGEN_AKTIV && (access === "full" || access === "kollegen");
  const showKursmappe = access === "full";
  const row = (el) => el && el.parentElement;
  if (row(kollegenLink)) row(kollegenLink).style.display = showKollegen ? "" : "none";
  if (row(kursmappeLink)) row(kursmappeLink).style.display = showKursmappe ? "" : "none";
  if (kollegenLink) kollegenLink.style.display = showKollegen ? "" : "none";
  if (kursmappeLink) kursmappeLink.style.display = showKursmappe ? "" : "none";
  const label = document.getElementById("side-admin-label");
  if (label) label.style.display = showKollegen || showKursmappe ? "" : "none";
}

/* Promptlabor und Slash-Codes: eigene Ansicht, die nur den Abschnitt aus index.html zeigt
   (#/promptlabor, #/promptlabor/slash-codes springt zur Karte der Slash-Codes). */
function renderPromptlabor() {
  breadcrumb.innerHTML = `<a href="#/">${t("home")}</a><span class="sep">›</span><span class="current">${t("promptlabLabel")}</span>`;
  content.innerHTML = `<h1 class="sr-only">${t("promptlabLabel")}</h1>`;
}

/* Programme zum Herunterladen (#/programme). Neue Programme hier anhängen;
   Dateien liegen in downloads/, Vorschaubilder in assets/programme/. */
const PROGRAMS = [
  {
    id: "heft2pdf",
    title: "Heft2PDF",
    version: "2.3",
    platform: "macOS 11 oder neuer",
    platformEn: "macOS 11 or later",
    icon: "assets/programme/heft2pdf-icon.png",
    shot: "assets/programme/heft2pdf-vorschau.jpg",
    text: "Blättert ein digitales Heft automatisch durch, fotografiert jede Seite in voller Retina-Auflösung und speichert alles als eine PDF. Du markierst die Seite einmal mit einem Rahmen, wählst, wie umgeblättert wird, und die App erledigt den Rest. Auf Wunsch erkennt sie auch den Text: Die PDF wird durchsuchbar, Aufgaben lassen sich markieren und kopieren.",
    textEn: "Automatically pages through a digital workbook, captures every page in full Retina resolution and saves everything as one PDF. Mark the page once with a frame, choose how to turn the page, and the app does the rest. It can also recognise the text, so the PDF becomes searchable and tasks can be selected and copied.",
    steps: [
      "ZIP herunterladen und mit Doppelklick entpacken.",
      "Im Ordner <b>Installieren.command</b> doppelklicken. Meldet macOS „nicht verifizierter Entwickler“: Systemeinstellungen › Datenschutz &amp; Sicherheit › <b>Dennoch öffnen</b>.",
      "Heft2PDF startet von selbst und zeigt, welche zwei Freigaben es braucht."
    ],
    stepsEn: [
      "Download the ZIP and double-click to unpack it.",
      "Double-click <b>Installieren.command</b> in the folder. If macOS reports an “unidentified developer”: System Settings › Privacy &amp; Security › <b>Open Anyway</b>.",
      "Heft2PDF starts by itself and shows the two permissions it needs."
    ],
    note: "Bitte nur für Hefte nutzen, die du speichern darfst (eigenes Material oder passende Lizenz).",
    noteEn: "Please only use it for workbooks you are allowed to save (your own material or a suitable licence).",
    download: { href: "downloads/heft2pdf-mac.zip", name: "Heft2PDF-Mac.zip", size: "0,5 MB", type: "ZIP" },
    share: "programme/heft2pdf.html",
    manual: { href: "downloads/heft2pdf-anleitung.pdf", name: "Heft2PDF-Anleitung.pdf", size: "1,2 MB", type: "PDF" }
  },
  {
    id: "cockpit",
    title: "Cockpit",
    version: "3.2",
    platform: "macOS 11 oder neuer · iPad als Web-App",
    platformEn: "macOS 11 or later · iPad as web app",
    icon: "assets/programme/cockpit-icon.png",
    shot: "assets/programme/cockpit-vorschau.jpg",
    text: "Die Startzentrale für den Schulalltag: IServ, WebUntis, iDoceo, Edumaps, Mail, Kalender, Erinnerungen, Jamf und Apple School Manager mit einem Klick öffnen, in der Mac-App dazu deine WhatsApp-Chats direkt im Fenster. Eine KI-Schnellzeile schickt Text samt Vorlage an Claude, ChatGPT, DeepL Write oder WhatsApp. Dazu ein Kalender mit Tagesplan und Abos (WebUntis, IServ), Projekte & To-dos (In Planung, In Bearbeitung, Fertig), Lesezeichen, ein Whiteboard für Stift und Finger und PDFs, die du mit Stift oder Textfeld beschriftest. Mitteilungen erinnern an Termine und Fälliges, die Suche findet auch alle buildspace-Tools, ein Widget zeigt die Aufrufe der Webseite. Die Startseite funktioniert wie Widgets auf iPhone und iPad: Widgets und einzelne Apps frei verschieben und in der Größe ändern. Mit dem Google-Konto ist überall dasselbe Cockpit da – auf Mac, iPad und im Browser, samt PDFs und Bildern. Deine Mac-Termine und Abos erscheinen so auch auf iPad und iPhone. Internetseiten öffnen auf Wunsch als Tabs direkt im Cockpit – mit deinen Chrome-Lesezeichen. Kalender mit Tag, Woche, Monat und Jahr. Erinnerungen und Wetter als Widgets, eine frei anordenbare Startseite mit Lücken und ein Timer, den du mit einem Tipp startest.",
    textEn: "A launchpad for the school day: open IServ, WebUntis, iDoceo, Edumaps, Mail, Calendar, Reminders, Jamf and Apple School Manager with one click; the Mac app also shows your WhatsApp chats right in the window. A quick AI bar sends text with a template to Claude, ChatGPT, DeepL Write or WhatsApp. Plus a calendar with a day plan and subscriptions (WebUntis, IServ), projects & to-dos (planned, in progress, done), bookmarks, a whiteboard for pen and finger, and PDFs you can annotate with a pen or text boxes. Notifications remind you of appointments and due tasks, search also finds every buildspace tool, and a widget shows the site's page views. The start page works like widgets on iPhone and iPad: move and resize widgets and individual apps freely. Sign in with Google to get the same Cockpit everywhere – Mac, iPad and browser, PDFs and images included. Your Mac calendar and subscriptions then show up on iPad and iPhone too. Web pages can open as tabs right inside Cockpit – with your Chrome bookmarks. Calendar with day, week, month and year views. Reminders and weather widgets, a freely arranged home screen with gaps, and a one-tap timer.",
    steps: [
      "ZIP herunterladen und mit Doppelklick entpacken.",
      "Im Ordner <b>Installieren.command</b> doppelklicken. Meldet macOS „nicht verifizierter Entwickler“: Systemeinstellungen › Datenschutz &amp; Sicherheit › <b>Dennoch öffnen</b>.",
      "Cockpit startet von selbst. Namen eintippen, unter <b>Kalender › Quellen</b> verbinden und die Adressen mit orangem Punkt (IServ, Jamf) eintragen. Fürs iPad: <b>Öffnen</b> › Teilen › Zum Home-Bildschirm."
    ],
    stepsEn: [
      "Download the ZIP and double-click to unpack it.",
      "Double-click <b>Installieren.command</b> in the folder. If macOS reports an “unidentified developer”: System Settings › Privacy &amp; Security › <b>Open Anyway</b>.",
      "Cockpit starts by itself. Enter your name, connect under <b>Calendar › Sources</b> and fill in the addresses with an orange dot (IServ, Jamf). For the iPad: <b>Open</b> › Share › Add to Home Screen."
    ],
    note: "Alles bleibt auf deinem Gerät. Cockpit speichert keine Zugangsdaten und liest Termine nur, ohne sie zu ändern. Von Version 1.x einfach drüber installieren, deine Daten bleiben.",
    noteEn: "Everything stays on your device. Cockpit stores no login details and only reads appointments without changing them. Install over version 1.x; your data is kept.",
    open: { href: "cockpit/" },
    download: { href: "downloads/cockpit-mac.zip", name: "Cockpit-Mac.zip", size: "2,9 MB", type: "ZIP" },
    manual: { href: "downloads/cockpit-anleitung.pdf", name: "Cockpit-Anleitung.pdf", size: "4,0 MB", type: "PDF" },
    share: "programme/cockpit.html"
  },
  {
    id: "padwerk",
    title: "Padwerk",
    version: "1.0",
    platform: "macOS 14 oder neuer · MacBook-Trackpad oder Magic Trackpad",
    platformEn: "macOS 14 or later · MacBook trackpad or Magic Trackpad",
    icon: "assets/programme/padwerk-icon.png",
    shot: "assets/programme/padwerk-vorschau.jpg",
    text: "Macht dein Trackpad zum Bedienfeld. Halte die rechte ⌘-Taste, und die Ränder werden zu Reglern für Lautstärke, Helligkeit, Zoom oder Tabs. Oben liegen bis zu acht Tasten, in der Mitte zeichnest du Formen oder nutzt ein Tastenfeld. Lässt du los, ist das Trackpad wieder normal. Alles lässt sich frei belegen, auch für jede App anders: Apps, Dateien und Webseiten öffnen, Tastenkürzel, Kurzbefehle, fertige Texte, Fenster anordnen. Mit Vorlagen für Unterricht am Beamer, Korrigieren, PowerPoint, Safari und mehr.",
    textEn: "Turns your trackpad into a control pad. Hold the right ⌘ key and the edges become sliders for volume, brightness, zoom or tabs. Up to eight buttons sit along the top, and in the middle you draw shapes or use a button grid. Let go and the trackpad is back to normal. Everything can be customised, even per app: open apps, files and websites, keyboard shortcuts, Shortcuts, text snippets, window layouts. Includes templates for teaching with a projector, marking, PowerPoint, Safari and more. The app itself is in German.",
    steps: [
      "ZIP herunterladen und mit Doppelklick entpacken.",
      "<b>Padwerk</b> in den Ordner <b>Programme</b> ziehen und öffnen. Beim ersten Mal blockiert macOS den Start: Systemeinstellungen › Datenschutz &amp; Sicherheit › <b>Dennoch öffnen</b>.",
      "Padwerk führt dich zur Freigabe <b>Bedienungshilfen</b>. Einschalten, rechte ⌘-Taste halten, am Rand streichen."
    ],
    stepsEn: [
      "Download the ZIP and double-click to unpack it.",
      "Drag <b>Padwerk</b> into the <b>Applications</b> folder and open it. macOS blocks the first launch: System Settings › Privacy &amp; Security › <b>Open Anyway</b>.",
      "Padwerk takes you to the <b>Accessibility</b> permission. Turn it on, hold the right ⌘ key and slide along an edge."
    ],
    note: "Padwerk speichert keine Berührungen und geht nicht ins Internet. Deine Belegungen liegen nur auf deinem Mac.",
    noteEn: "Padwerk records no touches and never goes online. Your layouts stay on your Mac.",
    download: { href: "downloads/padwerk-mac.zip", name: "Padwerk-Mac.zip", size: "0,9 MB", type: "ZIP" },
    manual: { href: "downloads/padwerk-anleitung.pdf", name: "Padwerk-Anleitung.pdf", size: "0,4 MB", type: "PDF" },
    share: "programme/padwerk.html"
  },
  {
    id: "randnotiz",
    title: "Randnotiz",
    version: "1.1",
    platform: "macOS 14 oder neuer",
    platformEn: "macOS 14 or later",
    icon: "assets/programme/randnotiz-icon.png",
    shot: "assets/programme/randnotiz-vorschau.jpg",
    text: "Notizen und Aufgaben als farbige Reiter am Bildschirmrand. Maus an den Rand, und die Notiz fährt über jede App aus. Maus weg, und sie ist wieder verschwunden. Mit Checklisten, Diktat, Suche und Vorlagen für Stunde, Elterngespräch und Konferenz. Schreibst du „morgen 7:15“ in eine Aufgabe, leuchtet der Reiter zur passenden Zeit. Ein Timer zeigt die Restzeit am Rand, und „24*3,50=“ rechnet sich selbst aus. Wird der Bildschirm auf den Beamer gespiegelt, blendet Randnotiz die Notizen aus. Auf Wunsch gleicht die App mit Apple Notizen und Erinnerungen auf dem iPhone ab.",
    textEn: "Notes and tasks as coloured tabs at the edge of your screen. Move the mouse to the edge and the note slides out over any app. Move away and it is gone again. Includes checklists, dictation, search and templates for lessons, parent meetings and staff meetings. Write a time into a task and its tab glows when it is due. A timer shows the remaining time at the edge, and “24*3,50=” works itself out. When the screen is mirrored to a projector, Randnotiz hides your notes. It can also sync with Apple Notes and Reminders on your iPhone. The app itself is in German.",
    steps: [
      "ZIP herunterladen und mit Doppelklick entpacken.",
      "<b>Randnotiz</b> in den Ordner <b>Programme</b> ziehen und öffnen. Beim ersten Mal blockiert macOS den Start: Systemeinstellungen › Datenschutz &amp; Sicherheit › <b>Dennoch öffnen</b>.",
      "Maus an den rechten Bildschirmrand bewegen und auf einen Namen zeigen."
    ],
    stepsEn: [
      "Download the ZIP and double-click to unpack it.",
      "Drag <b>Randnotiz</b> into the <b>Applications</b> folder and open it. macOS blocks the first launch: System Settings › Privacy &amp; Security › <b>Open Anyway</b>.",
      "Move the mouse to the right edge of the screen and point at a name."
    ],
    note: "Die Notizen liegen verschlüsselt auf deinem Mac, ohne Konto. Der iPhone-Abgleich ist anfangs aus und läuft über deine iCloud. Bei erweitertem Bildschirm bleiben die Notizen sichtbar, ⌃⌥H blendet sie aus.",
    noteEn: "Your notes are stored encrypted on your Mac, with no account. iPhone sync is off at first and uses your own iCloud. On an extended display your notes stay visible; ⌃⌥H hides them.",
    download: { href: "downloads/randnotiz-mac.zip", name: "Randnotiz-Mac.zip", size: "1,5 MB", type: "ZIP" },
    manual: { href: "downloads/randnotiz-anleitung.pdf", name: "Randnotiz-Anleitung.pdf", size: "0,5 MB", type: "PDF" },
    share: "programme/randnotiz.html"
  },
  {
    id: "lichtsprung",
    title: "Lichtsprung",
    version: "1.0",
    platform: "macOS 14 oder neuer · iPhone ohne App",
    platformEn: "macOS 14 or later · no iPhone app needed",
    icon: "assets/programme/lichtsprung-icon.png",
    shot: "assets/programme/lichtsprung-vorschau.jpg",
    text: "Wirf Fotos vom iPhone auf den Mac. Halte das iPhone neben den Bildschirm und zieh ein Foto über den Rand: Es fliegt mit einem Lichteffekt hinüber und liegt als Datei auf dem Schreibtisch. Zur Wahl stehen Regenbogen, Portal mit Rakete, Vulkan und ein Handballtor mit Torwart. Auch Videos, PDFs und ganze Stapel gehen. Auf dem iPhone brauchst du keine App, ein QR-Code verbindet beide Geräte im selben WLAN. Auf Wunsch liegt das Foto gleich in der Zwischenablage.",
    textEn: "Throw photos from your iPhone onto your Mac. Hold the iPhone next to the screen and drag a photo over the edge: it flies across with a light effect and lands as a file on your desktop. Choose between a rainbow, a portal with a rocket, a volcano and a handball goal with a keeper. Videos, PDFs and whole stacks work too. There is no app to install on the iPhone; a QR code connects both devices on the same Wi-Fi. If you like, the photo also goes straight to the clipboard. The app itself is in German.",
    steps: [
      "ZIP herunterladen und mit Doppelklick entpacken.",
      "<b>Lichtsprung</b> in den Ordner <b>Programme</b> ziehen und öffnen. Beim ersten Mal blockiert macOS den Start: Systemeinstellungen › Datenschutz &amp; Sicherheit › <b>Dennoch öffnen</b>.",
      "QR-Code mit der iPhone-Kamera scannen, Fotos auswählen und zum Rand ziehen."
    ],
    stepsEn: [
      "Download the ZIP and double-click to unpack it.",
      "Drag <b>Lichtsprung</b> into the <b>Applications</b> folder and open it. macOS blocks the first launch: System Settings › Privacy &amp; Security › <b>Open Anyway</b>.",
      "Scan the QR code with the iPhone camera, choose photos and drag them to the edge."
    ],
    note: "Die Dateien gehen direkt vom iPhone zum Mac, nicht über das Internet. Die Übertragung ist mit einem Code geschützt, aber nicht verschlüsselt: Im Schul-WLAN bitte keine Fotos von Schülerinnen und Schülern senden.",
    noteEn: "Files go straight from the iPhone to the Mac, not over the internet. The transfer is protected by a code but not encrypted, so please don't send photos of students over a school network.",
    download: { href: "downloads/lichtsprung-mac.zip", name: "Lichtsprung-Mac.zip", size: "1,2 MB", type: "ZIP" },
    manual: { href: "downloads/lichtsprung-anleitung.pdf", name: "Lichtsprung-Anleitung.pdf", size: "0,2 MB", type: "PDF" },
    share: "programme/lichtsprung.html"
  },
  {
    id: "dockwerk",
    title: "Dockwerk",
    version: "1.1",
    platform: "macOS 14 oder neuer",
    platformEn: "macOS 14 or later",
    icon: "assets/programme/dockwerk-icon.png",
    shot: "assets/programme/dockwerk-vorschau.jpg",
    text: "Ein eigenes Dock mit kleinen Widgets. Neben deinen Apps liegen Uhr, Wetter, Termine, Erinnerungen, Musik, Fokus-Timer, Klänge und die Werte deines Macs. Ein Klick öffnet bei den meisten eine Karte mit mehr. Für die Schule zeigt Dockwerk, wie lange die Stunde noch dauert. Kleine Widgets passen auch oben in die Menüleiste, und minimierte Fenster liegen wie gewohnt im Dock. Verschiedene Leisten für Alltag, Schule und Fokus wechselst du mit zwei Fingern oder automatisch nach Uhrzeit. Farben, Größe und Lupe stellst du selbst ein. Dockwerk ersetzt Apples Dock oder läuft daneben, und beim Beenden kommt Apples Dock wieder zurück.",
    textEn: "Your own Dock with small widgets. Next to your apps you get a clock, weather, events, reminders, music, a focus timer, sounds and your Mac's stats. Clicking most of them opens a card with more. For school, Dockwerk shows how much of the lesson is left. Small widgets also fit in the menu bar at the top, and minimised windows sit in the Dock as usual. Switch between different bars for everyday life, school and focus with two fingers, or automatically by time of day. Colours, size and magnification are up to you. Dockwerk replaces Apple's Dock or runs next to it, and Apple's Dock comes back when you quit. The app itself is in German.",
    steps: [
      "ZIP herunterladen und mit Doppelklick entpacken.",
      "<b>Dockwerk</b> in den Ordner <b>Programme</b> ziehen und öffnen. Beim ersten Mal blockiert macOS den Start: Systemeinstellungen › Datenschutz &amp; Sicherheit › <b>Dennoch öffnen</b>.",
      "Wählen, ob Dockwerk Apples Dock ersetzt. Dann unter Einstellungen › <b>Inhalte</b> deinen Ort und deine Stundenzeiten eintragen."
    ],
    stepsEn: [
      "Download the ZIP and double-click to unpack it.",
      "Drag <b>Dockwerk</b> into the <b>Applications</b> folder and open it. macOS blocks the first launch: System Settings › Privacy &amp; Security › <b>Open Anyway</b>.",
      "Choose whether Dockwerk replaces Apple's Dock. Then set your town and lesson times under Einstellungen › <b>Inhalte</b>."
    ],
    note: "Dockwerk sammelt nichts. Ins Internet gehen nur die Wetterabfrage und Ortssuche bei Open-Meteo und das Laden des Albumbilds von Spotify. Termine und Erinnerungen bleiben auf deinem Mac.",
    noteEn: "Dockwerk collects nothing. It only goes online for weather and town search at Open-Meteo and to load album covers from Spotify. Events and reminders stay on your Mac.",
    download: { href: "downloads/dockwerk-mac.zip", name: "Dockwerk-Mac.zip", size: "2,8 MB", type: "ZIP" },
    manual: { href: "downloads/dockwerk-anleitung.pdf", name: "Dockwerk-Anleitung.pdf", size: "1,2 MB", type: "PDF" },
    share: "programme/dockwerk.html"
  },
  {
    id: "kachelfeld",
    title: "Kachelfeld",
    version: "1.0",
    platform: "macOS 14 oder neuer",
    platformEn: "macOS 14 or later",
    icon: "assets/programme/kachelfeld-icon.png",
    shot: "assets/programme/kachelfeld-vorschau.jpg",
    text: "Alle deine Apps im Vollbild, so wie früher im Launchpad. Du blätterst durch Seiten, legst Ordner an und findest jede App, sobald du lostippst. Ein Klick auf „Ordnen“ sortiert alles nach Zweck in Ordner, mit Vorschau und Rückgängig. Das Suchfeld rechnet auch und gibt Fragen ans Web oder an Claude weiter. Symbole zeigt Kachelfeld auf Wunsch einheitlich in Rauch, als Punktraster oder in einer Farbe. Öffnen kannst du es mit einer Fingergeste, einem Tastenkürzel, einer Bildschirmecke oder aus dem Dock.",
    textEn: "All your apps in full screen, the way Launchpad used to show them. Flip through pages, make folders and find any app as soon as you start typing. One click on “Ordnen” sorts everything into folders by purpose, with preview and undo. The search field also does sums and passes questions on to the web or Claude. If you like, icons appear in one matching style: smoke, dot matrix or a single colour. Open it with a trackpad gesture, a keyboard shortcut, a screen corner or from the Dock. The app itself is in German.",
    steps: [
      "ZIP herunterladen und mit Doppelklick entpacken.",
      "<b>Kachelfeld</b> in den Ordner <b>Programme</b> ziehen und öffnen. Beim ersten Mal blockiert macOS den Start: Systemeinstellungen › Datenschutz &amp; Sicherheit › <b>Dennoch öffnen</b>.",
      "Mit <b>ctrl + alt + K</b> öffnen. Für die Trackpad-Geste Apples eigene App-Geste ausschalten: Systemeinstellungen › Trackpad › <b>Weitere Gesten</b>."
    ],
    stepsEn: [
      "Download the ZIP and double-click to unpack it.",
      "Drag <b>Kachelfeld</b> into the <b>Applications</b> folder and open it. macOS blocks the first launch: System Settings › Privacy &amp; Security › <b>Open Anyway</b>.",
      "Open it with <b>ctrl + alt + K</b>. To use the trackpad gesture, turn off Apple's own apps gesture: System Settings › Trackpad › <b>More Gestures</b>."
    ],
    note: "Kachelfeld sammelt nichts und geht selbst nicht ins Internet. Nur „Im Web suchen“ und „Claude fragen“ geben deinen Suchtext an DuckDuckGo oder Claude in deinem Browser weiter.",
    noteEn: "Kachelfeld collects nothing and does not go online itself. Only “Im Web suchen” and “Claude fragen” pass your search text to DuckDuckGo or Claude in your browser.",
    download: { href: "downloads/kachelfeld-mac.zip", name: "Kachelfeld-Mac.zip", size: "979 KB", type: "ZIP" },
    manual: { href: "downloads/kachelfeld-anleitung.pdf", name: "Kachelfeld-Anleitung.pdf", size: "263 KB", type: "PDF" },
    share: "programme/kachelfeld.html"
  },
  {
    id: "dockinseln",
    title: "Dockinseln",
    version: "1.0",
    platform: "macOS 14 oder neuer",
    platformEn: "macOS 14 or later",
    icon: "assets/programme/dockinseln-icon.png",
    shot: "assets/programme/dockinseln-vorschau.jpg",
    text: "Beliebig viele kleine Docks, genau da, wo du sie brauchst. Jede Insel bekommt eigene Apps, Ordner, Dateien und Webseiten, liegt waagerecht oder senkrecht und lässt sich frei verschieben und einklappen. Du wählst, auf welchem Bildschirm sie liegt und ob sie über den Fenstern bleibt, auf dem Schreibtisch liegt oder sich am Rand versteckt. Liquid Glass, Farben, Rand, Lupe und Symbole stellst du für jede Insel selbst ein, dazu gibt es Schnee, Strahlen und Feuerwerk. Apples Dock bleibt, wie es ist.",
    textEn: "As many small docks as you like, exactly where you need them. Each island gets its own apps, folders, files and websites, sits horizontally or vertically, and can be moved freely and collapsed. You choose which screen it is on and whether it stays above windows, rests on the desktop or hides at the edge. Liquid Glass, colours, border, magnification and icons are set per island, plus snow, rays and fireworks. Apple's Dock stays as it is. The app itself is in German.",
    steps: [
      "ZIP herunterladen und mit Doppelklick entpacken.",
      "<b>Dockinseln</b> in den Ordner <b>Programme</b> ziehen und öffnen. Beim ersten Mal blockiert macOS den Start: Systemeinstellungen › Datenschutz &amp; Sicherheit › <b>Dennoch öffnen</b>.",
      "Drei Inseln sind schon da. Am Griff ziehen verschiebt sie, ein Rechtsklick öffnet die Einstellungen, <b>ctrl + alt + I</b> blendet alle aus und ein."
    ],
    stepsEn: [
      "Download the ZIP and double-click to unpack it.",
      "Drag <b>Dockinseln</b> into the <b>Applications</b> folder and open it. macOS blocks the first launch: System Settings › Privacy &amp; Security › <b>Open Anyway</b>.",
      "Three islands are already there. Drag the handle to move them, right-click for settings, and press <b>ctrl + alt + I</b> to hide or show them all."
    ],
    note: "Dockinseln geht nicht ins Internet und sammelt nichts.",
    noteEn: "Dockinseln does not go online and collects nothing.",
    download: { href: "downloads/dockinseln-mac.zip", name: "Dockinseln-Mac.zip", size: "940 KB", type: "ZIP" },
    manual: { href: "downloads/dockinseln-anleitung.pdf", name: "Dockinseln-Anleitung.pdf", size: "896 KB", type: "PDF" },
    share: "programme/dockinseln.html"
  }
];

function renderPrograms() {
  const en = getLang() === "en";
  breadcrumb.innerHTML = `<a href="#/">${t("home")}</a><span class="sep">›</span><span class="current">${t("programsLabel")}</span>`;
  const file = (f) => `${f.type}, ${en ? f.size.replace(",", ".") : f.size}`;
  content.innerHTML = `
    <h1 class="section-label">${escapeHtml(t("programsLabel"))}</h1>
    <p class="prog-intro">${escapeHtml(t("programsSub"))}</p>
    ${PROGRAMS.map((p) => `
    <article class="mp-card prog-card" id="${p.id}" aria-labelledby="prog-${p.id}">
      <div class="prog-head">
        <img class="prog-icon" src="${p.icon}" alt="" width="64" height="64">
        <div>
          <h2 id="prog-${p.id}">${escapeHtml(p.title)}</h2>
          <p class="prog-meta">Version ${escapeHtml(p.version)} · ${escapeHtml(en ? p.platformEn : p.platform)}</p>
        </div>
      </div>
      <p class="prog-text">${escapeHtml(en ? p.textEn : p.text)}</p>
      <div class="prog-actions">
        ${p.open ? `<a class="mp-copy prog-dl" href="${p.open.href}" target="_blank" rel="noopener">${OPEN_GLYPH}<span>${escapeHtml(t("programsOpen"))}</span></a>` : ""}
        ${p.download ? `<a class="mp-copy prog-dl" href="${p.download.href}" download="${p.download.name}">${DOWNLOAD_GLYPH}<span>${escapeHtml(t("programsDownload"))}</span><small>${file(p.download)}</small></a>` : ""}
        ${p.manual ? `<a class="mp-example prog-dl" href="${p.manual.href}" download="${p.manual.name}">${DOC_GLYPH}<span>${escapeHtml(t("programsManual"))}</span><small>${file(p.manual)}</small></a>` : ""}
        ${p.share ? `<button type="button" class="mp-example prog-dl prog-share" data-share="${p.share}" data-title="${escapeHtml(p.title)}">${SHARE_GLYPH}<span>${escapeHtml(t("programsShare"))}</span></button>` : ""}
        <span class="mp-status prog-status" role="status" aria-live="polite"></span>
      </div>
      <img class="prog-shot" src="${p.shot}" alt="${escapeHtml(p.title)}" loading="lazy" width="1600" height="1067">
      <h3 class="prog-sub">${escapeHtml(t("programsInstall"))}</h3>
      <ol class="mp-steps prog-steps">${(en ? p.stepsEn : p.steps).map((x) => `<li>${x}</li>`).join("")}</ol>
      <p class="prog-note">${escapeHtml(en ? p.noteEn : p.note)}</p>
    </article>`).join("")}
  `;
}

/* Teilen: eigene Seite mit Vorschaubild (programme/<id>.html), damit WhatsApp,
   iMessage & Co. eine passende Karte zeigen. Teilen-Menü des Geräts, sonst Link kopieren. */
async function shareProgram(btn) {
  const url = new URL(btn.dataset.share, location.href).href;
  const status = btn.parentElement.querySelector(".prog-status");
  const say = (m) => { if (status) { status.textContent = m; setTimeout(() => { status.textContent = ""; }, 3000); } };
  if (navigator.share) {
    try { await navigator.share({ title: btn.dataset.title, url }); return; }
    catch (e) { if (e && e.name === "AbortError") return; }
  }
  try { await navigator.clipboard.writeText(url); say(t("programsCopied")); }
  catch (e) { window.prompt(t("programsShare"), url); }
}
document.addEventListener("click", (e) => {
  const b = e.target.closest && e.target.closest(".prog-share");
  if (b) shareProgram(b);
});

const SHARE_GLYPH = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 15V4m-4 4 4-4 4 4"/><path d="M7 11H6a1.5 1.5 0 0 0-1.5 1.5v6A1.5 1.5 0 0 0 6 20h12a1.5 1.5 0 0 0 1.5-1.5v-6A1.5 1.5 0 0 0 18 11h-1"/></svg>';
const OPEN_GLYPH = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M7 17 17 7M8 7h9v9"/></svg>';
const DOWNLOAD_GLYPH = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 4v11m-4.5-4.5L12 15l4.5-4.5"/><path d="M5 19.5h14"/></svg>';
const DOC_GLYPH = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M14 3.5H7a1.5 1.5 0 0 0-1.5 1.5v14A1.5 1.5 0 0 0 7 20.5h10a1.5 1.5 0 0 0 1.5-1.5V8z"/><path d="M14 3.5V8h4.5M9 12.5h6M9 16h6"/></svg>';

function render() {
  if (isSearchOpen() && searchInputEl && searchInputEl.value) setTimeout(renderSearchResults, 0);
  ensureShareHomeHash();
  /* Falls noch ein Passwort-Fenster von der vorherigen Route offen ist (z. B.
     wenn per Zurück-Button aus einem geschützten, noch nicht entsperrten
     Bereich navigiert wird), erst schließen — führt die neue Route wieder in
     einen geschützten, gesperrten Bereich, öffnet guard() es sofort neu.
     Ausnahme: die einmalige Anmeldung ganz am Anfang (noch kein Zugriff
     vergeben) ist NICHT an eine Route gebunden — der automatische
     DOMContentLoaded-Render darf dieses Anmeldefenster nicht wegschließen,
     bevor sich jemand für Passwort oder Gast entschieden hat. */
  if (window.Protect && window.Protect.getAccess()) window.Protect.closeOverlay();
  const segments = parseHash();
  document.documentElement.classList.toggle("is-home", segments.length === 0);
  document.documentElement.classList.toggle("is-promptlabor", segments[0] === "promptlabor");
  renderSidebarNav();
  if (!isAllowedRoute(segments)) {
    if (window.Protect && window.Protect.isVertretungMode && window.Protect.isVertretungMode()) {
      location.hash = "#/vertretung";
    } else if (window.Protect && window.Protect.isKursmappeMode && window.Protect.isKursmappeMode()) {
      location.hash = "#/kursmappe";
    } else {
      location.hash = shareHomeHash || "#/";
    }
    return;
  }
  if (segments.length === 0) {
    renderTopLevel();
  } else if (segments[0] === "neueste") {
    renderNeueste();
  } else if (segments[0] === "promptlabor") {
    renderPromptlabor();
  } else if (segments[0] === "programme") {
    renderPrograms();
  } else if (segments[0] === "vertretung") {
    renderVertretung();
  } else if (segments[0] === "kursmappe") {
    renderKursmappeView();
  } else if (segments[0] === "kursmappe-erstellen") {
    renderKursmappeBuilder();
  } else if (segments[0] === "kollegen" && KOLLEGEN_AKTIV) {
    renderKollegen(segments[1]);
  } else if (segments.length === 1) {
    renderFolder(segments[0]);
  } else {
    renderSubfolder(segments[0], segments[1], segments[2]);
  }
  updateDocumentTitle();
  setTimeout(updateDocumentTitle, 400);
}

/* Seitentitel pro Ansicht (für Screenreader, Tab-Leiste und Verlauf). */
function updateDocumentTitle() {
  const h1 = content.querySelector("h1");
  const name = h1 ? h1.textContent.replace(/\s+/g, " ").trim() : "";
  document.title = name ? name + " – buildspace" : "buildspace";
}

/* ---------------------------------------------------------
   Scrollposition je Verlaufseintrag: Neu geöffnete Ansichten beginnen
   immer ganz oben. Zurück/Vorwärts und Neu laden landen dagegen wieder an
   der Stelle, an der man war. Der Browser kann das hier nicht selbst, weil
   beim Ordnerwechsel nur der Hash wechselt und die Seite dieselbe bleibt.
--------------------------------------------------------- */
const SCROLL_KEY = "bs_scroll_v1";
let scrollPos = {};
let scrollEntry = null;
let scrollStop = null;
try { scrollPos = JSON.parse(sessionStorage.getItem(SCROLL_KEY)) || {}; } catch (e) { scrollPos = {}; }
if ("scrollRestoration" in history) history.scrollRestoration = "manual";

function saveScrollPos() {
  const keys = Object.keys(scrollPos);
  if (keys.length > 60) keys.sort().slice(0, keys.length - 60).forEach((k) => delete scrollPos[k]);
  try { sessionStorage.setItem(SCROLL_KEY, JSON.stringify(scrollPos)); } catch (e) {}
}

/* Ohne die weiche Scroll-Animation aus style.css – sonst sähe man das Rutschen. */
function jumpTo(y) {
  window.scrollTo({ top: y, behavior: "instant" });
}

/* Springt zu einer Position und hält sie kurz, falls Inhalte erst nachträglich
   erscheinen (z. B. nach der Anmeldung). Eigenes Scrollen/Tippen bricht sofort ab. */
function holdScroll(getY) {
  if (scrollStop) scrollStop();
  const until = Date.now() + 1500;
  const evs = ["wheel", "touchstart", "pointerdown", "keydown"];
  let timer = 0;
  const stop = () => {
    clearTimeout(timer);
    evs.forEach((n) => window.removeEventListener(n, stop, true));
    scrollStop = null;
  };
  evs.forEach((n) => window.addEventListener(n, stop, { capture: true, passive: true }));
  scrollStop = stop;
  (function step() {
    const y = getY();
    if (y !== null && Math.abs(window.scrollY - y) > 1) jumpTo(y);
    if (Date.now() > until) stop();
    else timer = setTimeout(step, 100);
  })();
}

/* Direktlinks innerhalb einer Ansicht: #/programme/cockpit, #/promptlabor/slash-codes */
function deepTarget(segments) {
  if (segments[0] === "programme" && segments[1]) return document.getElementById(segments[1]);
  if (segments[0] === "promptlabor" && segments[1] === "slash-codes") return document.getElementById("slashcodes");
  return null;
}

function navigate(isFirst) {
  const known = history.state && history.state.bsScroll;
  const y = known ? scrollPos[known] : undefined;
  const back = typeof y === "number";
  if (known) scrollEntry = known;
  else {
    scrollEntry = Date.now().toString(36) + Math.random().toString(36).slice(2, 6);
    try { history.replaceState(Object.assign({}, history.state, { bsScroll: scrollEntry }), ""); } catch (e) {}
  }
  /* Beim Zurückgehen steht die Liste sofort da, ohne die Karten neu einzublenden. */
  document.documentElement.classList.toggle("no-card-anim", back);
  render();
  const target = back ? null : deepTarget(parseHash());
  if (back) holdScroll(() => y);
  else if (target) holdScroll(() => {
    const max = document.documentElement.scrollHeight - window.innerHeight;
    return Math.max(0, Math.min(max, Math.round(window.scrollY + target.getBoundingClientRect().top - 84)));
  });
  else {
    if (scrollStop) scrollStop();
    jumpTo(0);
  }
  /* Tastatur und Screenreader starten in der neuen Ansicht statt im Nichts. */
  if (!isFirst && document.activeElement === document.body) {
    const m = document.getElementById("main");
    if (m) m.focus({ preventScroll: true });
  }
}

window.addEventListener("scroll", () => {
  if (scrollEntry) scrollPos[scrollEntry] = Math.round(window.scrollY);
}, { passive: true });
window.addEventListener("pagehide", saveScrollPos);
window.addEventListener("hashchange", () => { saveScrollPos(); navigate(false); });
window.addEventListener("DOMContentLoaded", () => navigate(true));

/* Tipp auf den Menüpunkt der Ansicht, in der man schon ist: zurück nach oben. */
document.addEventListener("click", (e) => {
  const a = e.target.closest && e.target.closest('a[href^="#/"]');
  if (!a || e.defaultPrevented || a.getAttribute("href") !== (location.hash || "#/")) return;
  if (scrollStop) scrollStop();
  if (location.hash) e.preventDefault();
  window.scrollTo({ top: 0, behavior: document.documentElement.classList.contains("calm") || matchMedia("(prefers-reduced-motion: reduce)").matches ? "instant" : "smooth" });
});

/* Liquid-Glass-Glanzlicht: folgt der Maus-/Fingerposition auf Karten,
   per Event-Delegation, damit es auch nach jedem Neu-Rendern (Routing)
   ohne erneutes Binden funktioniert. */
function updateGlassHighlight(x, y, target) {
  const el = target.closest(".folder-card, .post-card, .mp-card, .ct-card, .hero-inner, .sidebar, .side-link, .side-result");
  if (!el) return;
  const r = el.getBoundingClientRect();
  el.style.setProperty("--mx", ((x - r.left) / r.width) * 100 + "%");
  el.style.setProperty("--my", ((y - r.top) / r.height) * 100 + "%");
}

document.addEventListener("pointermove", (e) => updateGlassHighlight(e.clientX, e.clientY, e.target));
document.addEventListener(
  "touchstart",
  (e) => {
    const t = e.touches[0];
    if (t) updateGlassHighlight(t.clientX, t.clientY, e.target);
  },
  { passive: true }
);

/* Stern-Symbol auf jeder Karte: Favorit an/aus. Liegt als eigenständiges
   Element NEBEN dem Karten-Link (nicht darin verschachtelt), daher ohne
   Navigations-Konflikt — ein kompletter Re-Render der aktuellen Route
   reicht, um Favoriten-Abschnitt/-Zustand überall aufzufrischen. */
document.addEventListener("click", (e) => {
  const btn = e.target.closest(".post-fav-btn");
  if (!btn) return;
  e.preventDefault();
  const url = btn.dataset.url;
  const inFavs = (b) => !!b.closest(".post-list") && b.closest(".post-list").previousElementSibling === content.querySelector(".section-label--favorites");
  const wasFav = inFavs(btn);
  const top = btn.getBoundingClientRect().top;
  const y = window.scrollY;
  toggleFavorite(url);
  document.documentElement.classList.add("no-card-anim");
  render();
  /* Die Liste wird neu gezeichnet: Position und Fokus bleiben trotzdem auf der Karte. */
  const again = [...content.querySelectorAll(".post-fav-btn")].find((b) => b.dataset.url === url && inFavs(b) === wasFav);
  jumpTo(again ? window.scrollY + again.getBoundingClientRect().top - top : y);
  if (again) again.focus({ preventScroll: true });
});

/* Moderation im Kolleg:innen-Bereich (nur mit vollem Zugang sichtbar
   gerendert, hier zusätzlich noch einmal geprüft): einzelne Bestenlisten-
   Einträge löschen oder alle Rückmeldungen zu einem Werkzeug zurücksetzen. */
document.addEventListener("click", (e) => {
  const btn = e.target.closest(".hs-delete-btn");
  if (!btn) return;
  if (!window.Protect || window.Protect.getAccess() !== "full") return;
  if (!confirm("Diesen Eintrag wirklich löschen?")) return;
  window.Protect.loadFirebase()
    .then(({ db }) => db.collection("highscores").doc(btn.dataset.id).delete())
    .then(() => loadHighscoreBlock(btn.dataset.file, true))
    .catch(() => alert("Löschen fehlgeschlagen — bitte später erneut versuchen."));
});

document.addEventListener("click", (e) => {
  const btn = e.target.closest(".feedback-reset-btn");
  if (!btn) return;
  if (!window.Protect || window.Protect.getAccess() !== "full") return;
  if (!confirm(`Alle Rückmeldungen zu "${btn.dataset.tool}" wirklich löschen?`)) return;
  window.Protect.loadFirebase()
    .then(({ db }) => db.collection("tool_feedback").where("tool", "==", btn.dataset.tool).get())
    .then((snap) => {
      const batch = db.batch();
      snap.forEach((doc) => batch.delete(doc.ref));
      return batch.commit();
    })
    .then(() => renderKollegenFeedback())
    .catch(() => alert("Zurücksetzen fehlgeschlagen — bitte später erneut versuchen."));
});

/* Tastaturkürzel "/" öffnet die Seitenleiste mit fokussierter Suche — nur
   wenn gerade nicht ohnehin in einem Eingabefeld getippt wird. */
document.addEventListener("keydown", (e) => {
  if (e.key !== "/" || e.metaKey || e.ctrlKey || e.altKey) return;
  const active = document.activeElement;
  const isTyping = active && (active.tagName === "INPUT" || active.tagName === "TEXTAREA" || active.isContentEditable);
  if (isTyping) return;
  if (document.documentElement.classList.contains("share-mode") || document.documentElement.classList.contains("embed-mode")) return;
  e.preventDefault();
  openSearch();
});
