/* Padwerk – Aktionen, Regler, Formen, Vorlagen und Standardbelegung.
   Läuft im Einstellungsfenster und in Node (test/daten.mjs). [id, Name, Lucide-Symbol, SF Symbol] */
(function (W) {
"use strict";
const GRUPPEN = [
  ["Musik und Ton", [
    ["playpause", "Wiedergabe / Pause", "play", "playpause.fill"], ["next", "Nächster Titel", "skip-forward", "forward.fill"],
    ["prev", "Voriger Titel", "skip-back", "backward.fill"], ["mute", "Ton aus / an", "volume-x", "speaker.slash.fill"],
    ["volup", "Lauter", "volume-2", "speaker.plus.fill"], ["voldown", "Leiser", "volume-1", "speaker.minus.fill"]]],
  ["Bildschirm", [
    ["shotarea", "Bildschirmfoto: Ausschnitt", "crop", "crop"], ["shotfull", "Bildschirmfoto: alles", "camera", "camera.fill"],
    ["shottool", "Bildschirmfoto: Werkzeug", "scan", "camera.viewfinder"], ["brup", "Heller", "sun", "sun.max.fill"],
    ["brdown", "Dunkler", "sun-dim", "sun.min.fill"], ["lock", "Bildschirm sperren", "lock", "lock.fill"],
    ["sleepdisplay", "Bildschirm ausschalten", "monitor-off", "moon.fill"]]],
  ["Mac", [
    ["mission", "Mission Control", "layout-grid", "rectangle.3.group"], ["appwindows", "Fenster dieser App", "app-window", "macwindow.on.rectangle"],
    ["desktop", "Schreibtisch zeigen", "monitor", "menubar.dock.rectangle"], ["spotlight", "Spotlight-Suche", "search", "magnifyingglass"],
    ["lastapp", "Zur letzten App", "arrow-left-right", "arrow.left.arrow.right"], ["spaceleft", "Schreibtisch links", "panel-left", "arrow.left.square"],
    ["spaceright", "Schreibtisch rechts", "panel-right", "arrow.right.square"], ["emoji", "Emoji und Symbole", "smile", "face.smiling"]]],
  ["Bearbeiten", [
    ["copy", "Kopieren", "copy", "doc.on.doc"], ["paste", "Einsetzen", "clipboard-paste", "doc.on.clipboard"], ["cut", "Ausschneiden", "scissors", "scissors"],
    ["undo", "Widerrufen", "undo-2", "arrow.uturn.backward"], ["redo", "Wiederholen", "redo-2", "arrow.uturn.forward"],
    ["selall", "Alles auswählen", "square-dashed-mouse-pointer", "selection.pin.in.out"], ["save", "Sichern", "save", "square.and.arrow.down"],
    ["find", "Suchen", "text-search", "doc.text.magnifyingglass"], ["print", "Drucken", "printer", "printer.fill"]]],
  ["Tabs und Ansicht", [
    ["newtab", "Neuer Tab", "plus", "plus.square.on.square"], ["closetab", "Tab schließen", "x", "xmark.square"],
    ["reopentab", "Tab wieder öffnen", "history", "clock.arrow.circlepath"], ["nexttab", "Nächster Tab", "chevron-right", "chevron.right.square"],
    ["prevtab", "Voriger Tab", "chevron-left", "chevron.left.square"], ["back", "Zurück", "arrow-left", "arrow.left"], ["forward", "Vorwärts", "arrow-right", "arrow.right"],
    ["reload", "Neu laden", "rotate-cw", "arrow.clockwise"], ["zoomin", "Vergrößern", "zoom-in", "plus.magnifyingglass"],
    ["zoomout", "Verkleinern", "zoom-out", "minus.magnifyingglass"], ["zoomreset", "Originalgröße", "ratio", "1.magnifyingglass"]]],
  ["Fenster", [
    ["winleft", "Linke Hälfte", "panel-left-close", "rectangle.lefthalf.filled"], ["winright", "Rechte Hälfte", "panel-right-close", "rectangle.righthalf.filled"],
    ["winmax", "Ganz groß", "maximize", "rectangle.fill"], ["wincenter", "In die Mitte", "picture-in-picture-2", "rectangle.center.inset.filled"],
    ["fullscreen", "Vollbild an / aus", "expand", "arrow.up.left.and.arrow.down.right"], ["minimize", "Ins Dock legen", "minimize-2", "dock.arrow.down.rectangle"],
    ["hide", "App ausblenden", "eye-off", "eye.slash"]]],
  ["Eigenes", [
    ["app", "App öffnen", "rocket", "app.fill"], ["datei", "Datei oder Ordner öffnen", "folder-open", "folder.fill"], ["link", "Webseite öffnen", "globe", "globe"],
    ["tasten", "Tastenkürzel", "keyboard", "command"], ["text", "Text eintippen", "type", "text.cursor"], ["kurzbefehl", "Kurzbefehl starten", "workflow", "square.stack.3d.up.fill"]]]
];
const AKTIONEN = { nichts: { id: "nichts", name: "Nichts", ic: "circle-dashed", sf: "circle.dashed" } };
GRUPPEN.forEach(([g, l]) => l.forEach(([id, name, ic, sf]) => { AKTIONEN[id] = { id, name, ic, sf, gruppe: g }; }));

const REGLER = {};
[["volume", "Lautstärke", "volume-2", "speaker.wave.2.fill"], ["brightness", "Helligkeit", "sun", "sun.max.fill"],
 ["keylight", "Tastaturlicht", "keyboard", "light.max"], ["scroll", "Scrollen", "mouse", "arrow.up.and.down"],
 ["scrollh", "Seitlich scrollen", "move-horizontal", "arrow.left.and.right"], ["zoom", "Zoom", "zoom-in", "plus.magnifyingglass"],
 ["pages", "Seiten blättern", "book-open", "book.fill"], ["tabs", "Tabs wechseln", "panel-top", "rectangle.topthird.inset.filled"],
 ["apps", "Apps wechseln", "layers", "square.stack.fill"], ["spaces", "Schreibtische wechseln", "layout-panel-left", "rectangle.split.3x1.fill"],
 ["undo", "Widerrufen / Wiederholen", "undo-2", "arrow.uturn.backward"], ["seek", "Spulen (Pfeiltasten)", "fast-forward", "forward.fill"],
 ["custom", "Zwei eigene Aktionen", "sliders-horizontal", "slider.horizontal.3"]
].forEach(([id, name, ic, sf]) => { REGLER[id] = { id, name, ic, sf }; });

/* ---------- Aktionen bauen und prüfen ---------- */
const MODS = ["ctrl", "alt", "shift", "cmd"], MODZ = { ctrl: "⌃", alt: "⌥", shift: "⇧", cmd: "⌘", fn: "fn" };
const kurz = (s, n) => String(s == null ? "" : s).slice(0, n);
const kuerzel = (a) => MODS.filter((m) => (a.m || []).includes(m)).map((m) => MODZ[m]).join("") + (a.c ? a.c.toUpperCase() : (a.label || ""));
function aktion(a) {
  if (typeof a === "string") a = { k: a };
  a = a && typeof a === "object" ? a : {};
  const d = Object.prototype.hasOwnProperty.call(AKTIONEN, a.k) ? AKTIONEN[a.k] : AKTIONEN.nichts;
  const r = { k: d.id, n: d.name, s: d.sf };
  const titel = kurz(a.titel, 40);
  if (titel) r.titel = titel;
  if (d.id === "app") { r.bundle = kurz(a.bundle, 200); r.app = kurz(a.app, 80); r.n = r.app ? r.app + " öffnen" : d.name; }
  if (d.id === "datei") { r.path = kurz(a.path, 1000); r.datei = kurz(a.datei, 200); r.n = r.datei || d.name; }
  if (d.id === "link") { r.url = kurz(a.url, 2000); r.n = r.url.replace(/^https?:\/\/(www\.)?/, "").replace(/[/?#].*$/, "") || d.name; }
  if (d.id === "text") { r.text = kurz(a.text, 5000); r.n = r.text ? "„" + r.text.slice(0, 24).replace(/\s+/g, " ") + (r.text.length > 24 ? " …" : "") + "“" : d.name; }
  if (d.id === "kurzbefehl") { r.short = kurz(a.short, 200); r.n = r.short || d.name; }
  if (d.id === "tasten") {
    r.m = MODS.filter((m) => Array.isArray(a.m) && a.m.includes(m));
    if (typeof a.c === "string" && a.c) r.c = a.c.slice(0, 1);
    else if (Number.isInteger(a.code) && a.code >= 0 && a.code < 128) { r.code = a.code; r.label = kurz(a.label, 12); }
    r.n = kuerzel(r) || d.name;
  }
  if (titel) r.n = titel;
  return r;
}
const T = (titel, c, ...m) => ({ k: "tasten", titel, c, m });
const K = (titel, code, label, ...m) => ({ k: "tasten", titel, code, label, m });

const zahl = (v, d, a, b) => { v = Number(v); return Number.isFinite(v) ? Math.min(b, Math.max(a, v)) : d; };
function regler(r, f, w) {
  if (typeof r === "string") r = { on: true, f: r };
  r = r && typeof r === "object" ? r : { on: false };
  const d = Object.prototype.hasOwnProperty.call(REGLER, r.f) ? REGLER[r.f] : REGLER[f];
  const o = { on: !!r.on, f: d.id, n: d.name, s: d.sf, w: zahl(r.w, w, 0.06, 0.28), sens: zahl(r.sens, 1, 0.25, 3), inv: !!r.inv, a: aktion(r.a), b: aktion(r.b) };
  if (d.id === "custom" && r.titel) { o.titel = kurz(r.titel, 40); o.n = o.titel; }
  return o;
}
let zaehler = 0;
const neueId = (p) => p + Date.now().toString(36) + (zaehler++).toString(36) + Math.random().toString(36).slice(2, 5);
function belegung(l) {
  l = l && typeof l === "object" ? l : {};
  const o = l.top || {}, m = l.middle || {};
  const knoepfe = (Array.isArray(o.buttons) ? o.buttons : []).slice(0, 8).map((b) => ({ act: aktion(b && b.act ? b.act : b), w: zahl(b && b.w, 1, 0.3, 4) }));
  const rows = Math.round(zahl(m.rows, 2, 1, 4)), cols = Math.round(zahl(m.cols, 3, 1, 5));
  const cells = Array.from({ length: rows * cols }, (_, i) => aktion((m.cells || [])[i]));
  const shapes = {};
  for (const [k, v] of Object.entries(m.shapes && typeof m.shapes === "object" ? m.shapes : {})) if (/^[\w-]{1,40}$/.test(k)) shapes[k] = aktion(v);
  return {
    id: typeof l.id === "string" && /^[\w-]{1,40}$/.test(l.id) ? l.id : neueId("b"), name: kurz(l.name, 60) || "Belegung",
    app: l.app && l.app.bundle ? { bundle: kurz(l.app.bundle, 200), name: kurz(l.app.name, 80) } : null,
    left: regler(l.left, "brightness", 0.12), right: regler(l.right, "volume", 0.12), bottom: regler(l.bottom, "scrollh", 0.16),
    top: { on: !!o.on && knoepfe.length > 0, h: zahl(o.h, 0.24, 0.12, 0.42), buttons: knoepfe },
    middle: { mode: ["aus", "zeichnen", "raster"].includes(m.mode) ? m.mode : "aus", rows, cols, cells, shapes }
  };
}

/* ---------- Formen ---------- */
const strecke = (...p) => { const r = []; for (let i = 0; i + 1 < p.length; i++) for (let t = 0; t < 14; t++) r.push([p[i][0] + (p[i + 1][0] - p[i][0]) * t / 14, p[i][1] + (p[i + 1][1] - p[i][1]) * t / 14]); r.push(p[p.length - 1]); return r.map((q) => q.map((v) => Math.round(v * 1000) / 1000)); };
const bogen = (cx, cy, r, a, b) => Array.from({ length: 33 }, (_, i) => { const w = (a + (b - a) * i / 32) * Math.PI / 180; return [Math.round((cx + r * Math.cos(w)) * 1000) / 1000, Math.round((cy + r * Math.sin(w)) * 1000) / 1000]; });
const FORMEN = [
  ["rechts", "Strich nach rechts", [strecke([0, 0.5], [1, 0.5])]], ["links", "Strich nach links", [strecke([1, 0.5], [0, 0.5])]],
  ["hoch", "Strich nach oben", [strecke([0.5, 1], [0.5, 0])]], ["runter", "Strich nach unten", [strecke([0.5, 0], [0.5, 1])]],
  ["kreis", "Kreis", [bogen(0.5, 0.5, 0.5, -90, 270), bogen(0.5, 0.5, 0.5, 270, -90)]],
  ["haken", "Haken", [strecke([0, 0.5], [0.33, 0.9], [1, 0])]], ["dach", "Dach", [strecke([0, 1], [0.5, 0], [1, 1])]], ["vau", "V", [strecke([0, 0], [0.5, 1], [1, 0])]],
  ["el", "L", [strecke([0.1, 0], [0.1, 1], [0.8, 1])]], ["zet", "Z", [strecke([0, 0], [1, 0], [0, 1], [1, 1])]],
  ["ce", "C", [bogen(0.5, 0.5, 0.5, -50, -310)]], ["welle", "S", [bogen(0.5, 0.26, 0.26, -30, -270).concat(bogen(0.5, 0.78, 0.26, -90, 150))]]
].map(([id, name, samples]) => ({ id, name, samples, fest: true }));
function form(f) {
  if (!f || typeof f !== "object" || !/^[\w-]{1,40}$/.test(f.id || "")) return null;
  const samples = (Array.isArray(f.samples) ? f.samples : []).slice(0, 6)
    .map((s) => (Array.isArray(s) ? s : []).slice(0, 600).filter((p) => Array.isArray(p) && p.length === 2 && p.every(Number.isFinite))).filter((s) => s.length > 3);
  return samples.length ? { id: f.id, name: kurz(f.name, 40) || "Form", samples, fest: !!f.fest } : null;
}

/* ---------- Vorlagen ---------- */
const oben = (...b) => ({ on: true, buttons: b.map((x) => (x && x.act ? x : { act: x, w: 1 })) });
const zeichnen = (shapes) => ({ mode: "zeichnen", shapes });
const raster = (rows, cols, ...cells) => ({ mode: "raster", rows, cols, cells });
const NAV = { rechts: "forward", links: "back", hoch: "mission", runter: "desktop", kreis: "spotlight" };
const VORLAGEN = [
  { id: "alltag", name: "Alltag", text: "Musik oben, Helligkeit links, Lautstärke rechts, Formen in der Mitte.", ic: "house",
    l: { left: "brightness", right: "volume", top: oben("prev", { act: "playpause", w: 1.5 }, "next"), middle: zeichnen({ ...NAV, haken: "copy", vau: "paste", ce: "closetab", el: "lock", dach: "newtab", zet: "undo", welle: "shotarea" }) } },
  { id: "unterricht", name: "Unterricht am Beamer", text: "Blättern, zoomen, Ton aus und Bildschirm schwarz mit einem Finger.", ic: "presentation",
    l: { left: "zoom", right: "volume", top: oben("mute", "fullscreen", "sleepdisplay"), middle: raster(1, 2, K("Zurückblättern", 123, "←"), K("Weiterblättern", 124, "→")) } },
  { id: "korrigieren", name: "Lesen und Korrigieren", text: "Seiten blättern, zoomen, widerrufen und schnell markieren.", ic: "spell-check",
    l: { left: "zoom", right: "scroll", bottom: "pages", top: oben("undo", "redo", "find", "print"), middle: zeichnen({ haken: "save", kreis: "find", rechts: "nexttab", links: "prevtab", ce: "copy", vau: "paste" }) } },
  { id: "schreiben", name: "Texte schreiben", text: "Fett, kursiv, kopieren und einsetzen, ohne die Hand zu heben.", ic: "pen-line",
    l: { left: "undo", right: "scroll", top: oben(T("Fett", "b", "cmd"), T("Kursiv", "i", "cmd"), T("Unterstrichen", "u", "cmd"), "save"), middle: raster(2, 3, "copy", "cut", "paste", "undo", "redo", "selall") } },
  { id: "fenster", name: "Fenster ordnen", text: "Fenster links, rechts, groß oder in die Mitte legen.", ic: "layout-panel-left",
    l: { left: "spaces", right: "apps", top: oben("mission", "appwindows", "desktop"), middle: raster(2, 3, "winleft", "winmax", "winright", "hide", "wincenter", "minimize") } },
  { id: "video", name: "Filme und Videos", text: "Unten spulen, rechts Ton, links Helligkeit.", ic: "clapperboard",
    l: { left: "brightness", right: "volume", bottom: "seek", top: oben("fullscreen", "mute"), middle: raster(1, 1, K("Abspielen / Pause", 49, "Leertaste")) } },
  { id: "starter", name: "App-Starter", text: "Sechs große Felder für deine meistgenutzten Apps und Webseiten.", ic: "rocket",
    l: { left: "brightness", right: "volume", top: oben("spotlight", "lastapp", "mission"), middle: raster(2, 3, { k: "app", bundle: "com.apple.finder", app: "Finder" }, { k: "app", bundle: "com.apple.Safari", app: "Safari" }, { k: "app", bundle: "com.apple.mail", app: "Mail" }, { k: "app", bundle: "com.apple.iCal", app: "Kalender" }, { k: "app", bundle: "com.apple.Notes", app: "Notizen" }, { k: "link", url: "https://buildspaceos.de" }) } },
  { id: "safari", name: "Safari", app: ["com.apple.Safari"], text: "Tabs wechseln, zurück und vor, zoomen.",
    l: { left: "zoom", right: "volume", bottom: "tabs", top: oben("newtab", "closetab", "reopentab"), middle: zeichnen({ rechts: "forward", links: "back", hoch: K("Seitenanfang", 126, "↑", "cmd"), runter: K("Seitenende", 125, "↓", "cmd"), kreis: "reload", dach: "newtab", ce: "closetab", haken: "copy", vau: "paste" }) } },
  { id: "chrome", name: "Google Chrome", app: ["com.google.Chrome"], text: "Tabs wechseln, zurück und vor, zoomen.",
    l: { left: "zoom", right: "volume", bottom: "tabs", top: oben("newtab", "closetab", "reopentab"), middle: zeichnen({ rechts: "forward", links: "back", hoch: K("Seitenanfang", 126, "↑", "cmd"), runter: K("Seitenende", 125, "↓", "cmd"), kreis: "reload", dach: "newtab", ce: "closetab", haken: "copy", vau: "paste" }) } },
  { id: "finder", name: "Finder", app: ["com.apple.finder"], text: "Ordner öffnen, neue Ordner, Vorschau und AirDrop.",
    l: { left: "brightness", right: "scroll", top: oben("back", "forward", T("Neuer Ordner", "n", "shift", "cmd")), middle: raster(2, 3, K("Übergeordneter Ordner", 126, "↑", "cmd"), K("Vorschau", 49, "Leertaste"), K("Öffnen", 125, "↓", "cmd"), T("Downloads", "l", "alt", "cmd"), T("AirDrop", "r", "shift", "cmd"), T("Schreibtisch", "d", "shift", "cmd")) } },
  { id: "powerpoint", name: "PowerPoint", app: ["com.microsoft.Powerpoint"], text: "Präsentieren: blättern, schwarze Folie, starten und beenden.",
    l: { left: "zoom", right: "volume", top: oben(K("Präsentation starten", 36, "↩", "shift", "cmd"), T("Schwarze Folie", "b"), K("Beenden", 53, "esc")), middle: raster(1, 2, K("Vorige Folie", 123, "←"), K("Nächste Folie", 124, "→")) } },
  { id: "keynote", name: "Keynote", app: ["com.apple.iWork.Keynote", "com.apple.Keynote"], text: "Präsentieren: blättern, schwarze Folie, starten und beenden.",
    l: { left: "zoom", right: "volume", top: oben(T("Präsentation starten", "p", "alt", "cmd"), T("Schwarze Folie", "b"), K("Beenden", 53, "esc")), middle: raster(1, 2, K("Vorige Folie", 123, "←"), K("Nächste Folie", 124, "→")) } },
  { id: "word", name: "Word", app: ["com.microsoft.Word"], text: "Formatieren, blättern und widerrufen.",
    l: { left: "undo", right: "scroll", top: oben(T("Fett", "b", "cmd"), T("Kursiv", "i", "cmd"), T("Unterstrichen", "u", "cmd"), "save"), middle: raster(2, 3, "copy", "cut", "paste", "find", "print", "selall") } },
  { id: "excel", name: "Excel", app: ["com.microsoft.Excel"], text: "Kopieren, Zelle bearbeiten, seitlich scrollen.",
    l: { left: "undo", right: "scroll", bottom: "scrollh", top: oben(T("Fett", "b", "cmd"), "find", "save"), middle: raster(2, 3, "copy", "cut", "paste", K("Zelle bearbeiten", 120, "F2"), T("Nach unten ausfüllen", "d", "ctrl"), T("Nach rechts ausfüllen", "r", "ctrl")) } },
  { id: "goodnotes", name: "Goodnotes", app: ["com.goodnotesapp.x"], text: "Heft durchblättern, zoomen, widerrufen.",
    l: { left: "zoom", right: "scroll", top: oben("undo", "redo", "find"), middle: zeichnen({ rechts: "nexttab", links: "prevtab", ce: "copy", vau: "paste", zet: "undo" }) } },
  { id: "vorschau", name: "Vorschau", app: ["com.apple.Preview"], text: "PDFs lesen: blättern, zoomen, Text hervorheben.",
    l: { left: "zoom", right: "scroll", bottom: "pages", top: oben(T("Hervorheben", "h", "ctrl", "cmd"), "find", "print"), middle: zeichnen({ haken: "save", ce: "copy", zet: "undo", kreis: "find" }) } },
  { id: "spotify", name: "Spotify", app: ["com.spotify.client"], text: "Große Tasten für Titel, dazu Zufall und Wiederholen.",
    l: { left: "brightness", right: "volume", top: oben(T("Zufall", "s", "cmd"), T("Wiederholen", "r", "cmd"), "find"), middle: raster(1, 3, "prev", "playpause", "next") } },
  { id: "vscode", name: "VS Code", app: ["com.microsoft.VSCode"], text: "Befehle, Dateien, Terminal und Seitenleiste.",
    l: { left: "undo", right: "scroll", bottom: "tabs", top: oben("save", T("Datei öffnen", "p", "cmd"), T("Befehle", "p", "shift", "cmd"), T("Seitenleiste", "b", "cmd")), middle: zeichnen({ kreis: "find", haken: "copy", vau: "paste", zet: "undo", ce: "closetab" }) } }
];

/* ---------- Gesamte Konfiguration ---------- */
const TASTEN = { rcmd: ["⌘", "rechts"], lcmd: ["⌘", "links"], cmd: ["⌘", "egal welche"], ralt: ["⌥", "rechts"], lalt: ["⌥", "links"], alt: ["⌥", "egal welche"], lctrl: ["⌃", "links"], ctrl: ["⌃", "egal welche"], rshift: ["⇧", "rechts"], lshift: ["⇧", "links"], shift: ["⇧", "egal welche"], fn: ["fn", ""] };
function pruefen(c) {
  c = c && typeof c === "object" ? c : {};
  const t = c.trigger || {}, f = c.feedback || {};
  let keys = (Array.isArray(t.keys) ? t.keys : []).filter((k) => Object.prototype.hasOwnProperty.call(TASTEN, k)).slice(0, 2);
  if (!keys.length) keys = ["rcmd"];
  const eigene = (Array.isArray(c.shapes) ? c.shapes : []).map(form).filter(Boolean);
  const shapes = [...eigene]; for (const s of FORMEN) if (!shapes.some((x) => x.id === s.id)) shapes.push(form(s));
  const ids = new Set(), apps = new Set(); let layouts = [];
  for (const roh of Array.isArray(c.layouts) ? c.layouts.slice(0, 200) : []) {
    const l = belegung(roh), a = l.app ? l.app.bundle : "";
    if (apps.has(a)) continue; apps.add(a);
    if (ids.has(l.id)) l.id = neueId("b"); ids.add(l.id);
    layouts.push(l);
  }
  if (!apps.has("")) layouts.unshift(belegung({ ...VORLAGEN[0].l, id: "standard", name: "Standard" }));
  layouts = [...layouts.filter((l) => !l.app), ...layouts.filter((l) => l.app)];
  return {
    version: 1, enabled: c.enabled !== false,
    trigger: { keys, mode: t.mode === "doppelt" ? "doppelt" : "halten" },
    feedback: { haptic: f.haptic !== false, strength: Math.round(zahl(f.strength, 2, 1, 3)), hud: ["element", "pad", "aus"].includes(f.hud) ? f.hud : "element", position: f.position === "zeiger" ? "zeiger" : "unten" },
    look: c.look === "dunkel" ? "dunkel" : "hell", layouts, shapes
  };
}
W.PadDaten = { GRUPPEN, AKTIONEN, REGLER, FORMEN, VORLAGEN, TASTEN, MODS, MODZ, aktion, regler, belegung, form, pruefen, kuerzel, neueId };
})(typeof window === "undefined" ? globalThis : window);
