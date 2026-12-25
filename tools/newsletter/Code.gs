/* =========================================================
   buildspace – Newsletter-Backend (Google Apps Script)
   ---------------------------------------------------------
   Läuft in Marcs Google-Konto. Speichert Abonnent:innen in einer
   privaten Google-Tabelle, verschickt Bestätigungs-Mails
   (Double-Opt-in) und jeden Sonntag den Wochen-Newsletter mit den
   neuen Tools aus posts-data.js.

   Einrichtung: siehe tools/newsletter/ANLEITUNG.md
   Funktionen zum Ausführen im Editor:
     setup()              – einmalig: Tabelle + Wochen-Zeitplan anlegen
     sendTestDigest()     – Vorschau des Newsletters an dich selbst
     sendWeeklyDigest()   – Versand jetzt auslösen (läuft sonst automatisch)
     resendLastDigest()   – letzte Ausgabe noch einmal an alle Abos senden
     status()             – Überblick im Protokoll
   ========================================================= */

var CONFIG = {
  SITE_URL: "https://buildspaceos.de",
  PAGE: "newsletter.html",
  SENDER_NAME: "buildspace Newsletter",
  SEND_DAY: ScriptApp.WeekDay.SUNDAY,
  SEND_HOUR: 18,
  SKIP_IF_EMPTY: true,          // keine Mail, wenn es nichts Neues gibt
  CONFIRM_COOLDOWN_MIN: 10,     // Bestätigungs-Mail höchstens alle 10 Minuten pro Adresse
  MAX_CONFIRM_PER_DAY: 40,      // Schutz des Tageskontingents
  PENDING_DAYS: 7,              // unbestätigte Anmeldungen danach löschen
  KEEP_MAIL_QUOTA: 5,           // so viele Mails bleiben als Reserve übrig
  GITHUB_REPO: "cr4M0710/buildspace",  // Commit-Nachrichten = „Was ist neu“ bei Updates
  MAX_UPDATES: 10,              // höchstens so viele Updates pro Ausgabe
  CATEGORIES: ["schule"]        // nur diese Bereiche kommen in den Newsletter (kein Freizeit, kein Handball)
};

var HEAD = ["email", "status", "token", "angemeldet", "bestaetigt"];
var SHEET_SUBS = "Abonnenten";
var SHEET_SEEN = "Tools";
var SHEET_STAND = "Stand";       // Fingerabdruck jeder Tool-Seite, um Updates zu erkennen

/* ---------------- Web-App ---------------- */

function doGet(e) { return handle_(e && e.parameter ? e.parameter : {}); }

function doPost(e) {
  var p = {};
  var src = e && e.parameter ? e.parameter : {};
  for (var k in src) p[k] = src[k];
  // Body als JSON (fetch mit text/plain) oder Formular
  if (e && e.postData && e.postData.contents) {
    try {
      var body = JSON.parse(e.postData.contents);
      for (var b in body) p[b] = body[b];
    } catch (err) { /* Formular-Daten stecken schon in e.parameter */ }
  }
  return handle_(p);
}

function handle_(p) {
  var res;
  try {
    var a = String(p.action || "");
    if (a === "subscribe") res = subscribe_(p.email, p.website);
    else if (a === "confirm") res = confirm_(p.token);
    else if (a === "unsubscribe") res = unsubscribe_(p.token);
    else if (a === "ping") res = { ok: true, code: "pong" };
    else res = { ok: false, code: "unknown_action" };
  } catch (err) {
    console.error(err);
    res = { ok: false, code: "server_error" };
  }
  return ContentService.createTextOutput(JSON.stringify(res)).setMimeType(ContentService.MimeType.JSON);
}

/* ---------------- Anmelden / Bestätigen / Abmelden ---------------- */

function normEmail_(email) {
  return String(email || "").trim().toLowerCase();
}

function validEmail_(email) {
  // Streng: beginnt mit Buchstabe/Ziffer (verhindert u. a. Formeln wie "=…" in der Tabelle)
  return email.length <= 254
    && /^[a-z0-9_][a-z0-9._%+-]{0,63}@[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)*\.[a-z]{2,24}$/i.test(email);
}

function subscribe_(rawEmail, honeypot) {
  if (honeypot) return { ok: true, code: "pending" };  // Bot: freundlich ignorieren
  var email = normEmail_(rawEmail);
  if (!validEmail_(email)) return { ok: false, code: "invalid_email" };

  return withLock_(function () {
    var sh = subsSheet_();
    var row = findRow_(sh, 0, email);
    var now = new Date();
    if (row) {
      var status = sh.getRange(row, 2).getValue();
      // Nicht verraten, ob eine Adresse schon angemeldet ist (Datenschutz)
      if (status === "active") return { ok: true, code: "pending" };
      var last = new Date(sh.getRange(row, 4).getValue());
      if (now - last < CONFIG.CONFIRM_COOLDOWN_MIN * 60000) return { ok: true, code: "pending" };
      if (!confirmBudgetOk_()) return { ok: false, code: "busy" };
      var token = sh.getRange(row, 3).getValue();
      sh.getRange(row, 4).setValue(now);
      sendConfirmMail_(email, token);
      return { ok: true, code: "pending" };
    }
    if (!confirmBudgetOk_()) return { ok: false, code: "busy" };
    var t = newToken_();
    sh.appendRow([email, "pending", t, now, ""]);
    sendConfirmMail_(email, t);
    return { ok: true, code: "pending" };
  });
}

function confirm_(token) {
  token = String(token || "");
  if (!/^[a-f0-9]{32}$/.test(token)) return { ok: false, code: "invalid_token" };
  return withLock_(function () {
    var sh = subsSheet_();
    var row = findRow_(sh, 2, token);
    if (!row) return { ok: false, code: "invalid_token" };
    if (sh.getRange(row, 2).getValue() === "active") return { ok: true, code: "already_active" };
    sh.getRange(row, 2).setValue("active");
    sh.getRange(row, 5).setValue(new Date());
    return { ok: true, code: "confirmed" };
  });
}

function unsubscribe_(token) {
  token = String(token || "");
  if (!/^[a-f0-9]{32}$/.test(token)) return { ok: false, code: "invalid_token" };
  return withLock_(function () {
    var sh = subsSheet_();
    var row = findRow_(sh, 2, token);
    // Schon weg? Dann trotzdem „abgemeldet“ – Ziel ist erreicht.
    if (!row) return { ok: true, code: "unsubscribed" };
    sh.deleteRow(row);  // Daten sofort löschen (Datensparsamkeit)
    return { ok: true, code: "unsubscribed" };
  });
}

/* ---------------- Wochen-Newsletter ---------------- */

function sendWeeklyDigest() {
  return withLock_(function () {
    cleanupPending_();
    var posts = loadPosts_();
    var seenSh = seenSheet_();
    var seen = {};
    var seenVals = seenSh.getLastRow() > 1 ? seenSh.getRange(2, 1, seenSh.getLastRow() - 1, 1).getValues() : [];
    seenVals.forEach(function (r) { seen[r[0]] = true; });
    var firstRun = seenVals.length === 0;

    var fresh = posts.filter(function (p) { return !seen[p.url]; });
    var now = new Date();
    if (fresh.length) {
      seenSh.getRange(seenSh.getLastRow() + 1, 1, fresh.length, 2)
        .setValues(fresh.map(function (p) { return [p.url, now]; }));
    }
    var props = PropertiesService.getScriptProperties();
    var since = props.getProperty("LAST_RUN") ? new Date(props.getProperty("LAST_RUN")) : new Date(now.getTime() - 7 * 86400000);
    var updates = findUpdates_(posts, fresh, since);
    props.setProperty("LAST_RUN", now.toISOString());

    if (firstRun) {
      console.log("Erster Lauf: " + fresh.length + " bestehende Tools gemerkt, nichts verschickt.");
      return { sent: 0, tools: 0, updates: 0, firstRun: true };
    }
    if (!fresh.length && !updates.length && CONFIG.SKIP_IF_EMPTY) {
      console.log("Keine neuen Tools und keine Updates – kein Versand.");
      return { sent: 0, tools: 0, updates: 0 };
    }
    saveEdition_(fresh, updates, now);

    var subs = activeSubs_();
    var sent = 0, failed = [];
    subs.forEach(function (s) {
      if (MailApp.getRemainingDailyQuota() <= CONFIG.KEEP_MAIL_QUOTA) { failed.push(s.email); return; }
      try {
        var mail = buildDigest_(fresh, s.token, now, updates);
        MailApp.sendEmail({ to: s.email, subject: mail.subject, htmlBody: mail.html, body: mail.text, name: CONFIG.SENDER_NAME });
        sent++;
      } catch (err) {
        console.error("Versand an " + s.email + " fehlgeschlagen: " + err);
        failed.push(s.email);
      }
    });
    if (failed.length) {
      // Was heute nicht rausging, beim nächsten Lauf erneut versuchen
      var urls = {};
      fresh.forEach(function (p) { urls[p.url] = true; });
      removeSeen_(seenSh, urls);
      props.setProperty("LAST_RUN", since.toISOString());
      console.warn(failed.length + " Empfänger:innen nicht erreicht – Inhalte bleiben für den nächsten Lauf vorgemerkt.");
    }
    console.log("Newsletter mit " + fresh.length + " neuen Tools und " + updates.length + " Updates an " + sent + " Abonnent:innen verschickt.");
    return { sent: sent, tools: fresh.length, updates: updates.length, failed: failed.length };
  });
}

/* ---------------- Updates bestehender Tools ----------------
   1. Welche Seiten sich geändert haben, zeigt ein Fingerabdruck (MD5) jeder Tool-Seite
      (Blatt „Stand“). Beim allerersten Mal gibt es noch keinen Fingerabdruck – dann
      zählen alle Tools als Kandidaten.
   2. „Was ist neu“ kommt aus den Commit-Nachrichten auf GitHub („Scanwerk: bessere
      Randerkennung“). Nachrichten von Bots, „Neues Tool: …“ und solche mit [still]
      werden ignoriert.
   3. Gelistet wird nur, was sich geändert hat UND eine passende Nachricht hat – so
      tauchen technische Sammel-Änderungen über viele Seiten nicht auf. Ist GitHub nicht
      erreichbar, werden geänderte Seiten ohne Beschreibung gelistet. */
function findUpdates_(posts, fresh, since) {
  var freshUrl = {};
  fresh.forEach(function (p) { freshUrl[pagePath_(p.url)] = true; });
  var byPath = {}, list = [];
  posts.forEach(function (p) {
    var path = pagePath_(p.url);
    if (!path || freshUrl[path] || byPath[path]) return;
    byPath[path] = p; list.push(path);
  });
  var changed;
  try { changed = changedPages_(list); } catch (err) { console.warn("Fingerabdrücke nicht prüfbar: " + err); changed = null; }
  var notes = commitNotes_(since);   // null, wenn keine Quelle erreichbar
  var known = allKeys_(posts.concat(LEFT_OUT));
  var out = [];
  list.forEach(function (path) {
    var p = byPath[path];
    if (changed && !changed.baseline && !changed.paths[path]) return;
    var mine = notes ? notesFor_(notes, p, path, known) : [];
    if (notes && !mine.length) return;
    if (!notes && (!changed || changed.baseline)) return;
    out.push({ url: p.url, title: p.title, excerpt: p.excerpt, icon: p.icon, preview: p.preview, areas: p.areas, notes: mine });
  });
  return out.slice(0, CONFIG.MAX_UPDATES);
}

function pagePath_(url) {
  if (!url || /^https?:\/\//.test(url)) return "";   // externe Links nicht prüfen
  return url.replace(/^\.?\//, "").replace(/[?#].*$/, "") || "";
}

function changedPages_(paths) {
  var sh = standSheet_();
  var old = {}, baseline = sh.getLastRow() < 2;
  if (!baseline) sh.getRange(2, 1, sh.getLastRow() - 1, 2).getValues().forEach(function (r) { old[r[0]] = r[1]; });
  var reqs = paths.map(function (path) {
    return { url: CONFIG.SITE_URL + "/" + path + (path.indexOf("?") < 0 ? "?nocache=" : "&nocache=") + Date.now(), muteHttpExceptions: true };
  });
  var resps = [];
  for (var i = 0; i < reqs.length; i += 25) resps = resps.concat(UrlFetchApp.fetchAll(reqs.slice(i, i + 25)));
  var now = new Date(), result = {}, rows = [];
  paths.forEach(function (path, i) {
    var r = resps[i];
    if (!r || r.getResponseCode() !== 200) { if (old[path]) rows.push([path, old[path], ""]); return; }
    var h = hex_(Utilities.computeDigest(Utilities.DigestAlgorithm.MD5, r.getContentText()));
    if (old[path] && old[path] !== h) result[path] = true;
    rows.push([path, h, old[path] && old[path] === h ? "" : now]);
  });
  if (sh.getLastRow() > 1) sh.getRange(2, 1, sh.getLastRow() - 1, 3).clearContent();
  if (rows.length) sh.getRange(2, 1, rows.length, 3).setValues(rows);
  return { baseline: baseline, paths: result };
}

/* Commit-Nachrichten seit `since` als „Was ist neu“-Notizen.
   Quelle 1: assets/newsletter/changes.json auf buildspaceos.de (schreibt die GitHub
   Action nach jedem Push – zuverlässig, ohne Abfragegrenze).
   Quelle 2 (Notlösung): GitHub-API – die lehnt Anfragen von Google-Servern oft ab. */
function commitNotes_(since) {
  var notes = changesFile_(since);
  if (notes) return notes;
  return githubNotes_(since);
}

function noteFrom_(msg, files) {
  msg = String(msg || "").split("\n")[0].trim();
  if (!msg || /\[still\]/i.test(msg) || /^(Merge|Revert)\b/.test(msg) || /^Neues (Tool|Programm)\b/i.test(msg)) return null;
  var m = /^([^:]{2,60}):\s*(.+)$/.exec(msg);
  if (!m) return null;
  files = files || [];
  var pages = files.filter(function (f) { return /\.html$/.test(f); }).length;
  return { names: m[1].split(/\s*[\/,]\s*/).map(norm_), text: m[2], files: files, pages: pages };
}

function changesFile_(since) {
  try {
    var r = UrlFetchApp.fetch(CONFIG.SITE_URL + "/assets/newsletter/changes.json?nocache=" + Date.now(), { muteHttpExceptions: true });
    if (r.getResponseCode() !== 200) { console.warn("changes.json nicht erreichbar (" + r.getResponseCode() + ")"); return null; }
    var data = JSON.parse(r.getContentText()), out = [];
    (data.commits || []).forEach(function (c) {
      if (new Date(c.date).getTime() < since.getTime()) return;
      var n = noteFrom_(c.msg, c.files);
      if (n) out.push(n);
    });
    return out;
  } catch (err) { console.warn("changes.json unlesbar: " + err); return null; }
}

function githubNotes_(since) {
  if (!CONFIG.GITHUB_REPO) return null;
  var notes = [];
  try {
    for (var page = 1; page <= 3; page++) {
      var r = UrlFetchApp.fetch("https://api.github.com/repos/" + CONFIG.GITHUB_REPO + "/commits?per_page=100&page=" + page +
        "&since=" + encodeURIComponent(since.toISOString()), { muteHttpExceptions: true, headers: { Accept: "application/vnd.github+json" } });
      if (r.getResponseCode() !== 200) { console.warn("GitHub-API antwortet " + r.getResponseCode()); return page === 1 ? null : notes; }
      var arr = JSON.parse(r.getContentText());
      arr.forEach(function (c) {
        var login = (c.author && c.author.login) || "";
        if (/\[bot\]$/.test(login) || /bot$/i.test((c.commit && c.commit.author && c.commit.author.name) || "")) return;
        var n = noteFrom_(c.commit && c.commit.message, []);
        if (n) notes.push(n);
      });
      if (arr.length < 100) break;
    }
  } catch (err) { console.warn("GitHub nicht erreichbar: " + err); return null; }
  return notes;
}

function norm_(s) {
  return String(s || "").toLowerCase().replace(/ä/g, "ae").replace(/ö/g, "oe").replace(/ü/g, "ue").replace(/ß/g, "ss").replace(/[^a-z0-9]/g, "");
}

/* Namen, unter denen ein Tool in Commit-Nachrichten auftaucht: ganzer Titel,
   Titel vor „–“/„(“ oder Dateiname („Handball: …“ passt nicht zu „Handball-Anzeigetafel“) */
function keysFor_(p, path) {
  var keys = {};
  keys[norm_(p.title)] = 1;
  keys[norm_(String(p.title).split(/\s+[–—-]\s+|\s*\(/)[0])] = 1;
  keys[norm_(path.replace(/\/index\.html$|\.html$|\/$/g, "").split("/")[0])] = 1;
  return keys;
}

function allKeys_(posts) {
  var all = {};
  posts.forEach(function (p) {
    var path = pagePath_(p.url);
    if (!path) return;
    var k = keysFor_(p, path);
    for (var x in k) all[x] = 1;
  });
  return all;
}

function notesFor_(notes, p, path, known) {
  var keys = keysFor_(p, path);
  // Zusätzlich: Die Änderung hat genau diese Seite angefasst (nicht bei Sammel-Änderungen über viele Seiten)
  var dir = path.indexOf("/") > 0 ? path.split("/")[0] + "/" : "";
  function touches(n) {
    if (!n.files || !n.files.length || n.pages > 6) return false;
    // Nennt die Nachricht ein ANDERES Tool („Hallendienst: …“), gehört sie dorthin
    if (known && n.names.some(function (x) { return known[x] && !keys[x]; })) return false;
    return n.files.some(function (f) { return dir ? f.indexOf(dir) === 0 : f === path; });
  }
  var seen = {}, out = [];
  notes.forEach(function (n) {
    var hit = n.names.some(function (x) { return x.length >= 4 && keys[x]; }) || touches(n);
    if (!hit || /\.(js|html|css|json)\b/i.test(n.text)) return;   // rein technische Notizen weglassen
    var t = n.text.length > 140 ? n.text.slice(0, 137).replace(/\s+\S*$/, "") + " …" : n.text;
    if (seen[t]) return;
    seen[t] = true; out.push(t);
  });
  return out.slice(0, 3);
}

function hex_(bytes) {
  return bytes.map(function (b) { return ((b + 256) % 256).toString(16).padStart(2, "0"); }).join("");
}

function saveEdition_(tools, updates, date) {
  try {
    var json = JSON.stringify({ date: date.toISOString(), tools: tools, updates: updates });
    if (json.length < 8500) PropertiesService.getScriptProperties().setProperty("LAST_EDITION", json);
  } catch (err) { /* nur für resendLastDigest */ }
}

/* Die zuletzt verschickte Ausgabe noch einmal an alle bestätigten Abos senden
   (z. B. nach einer Design-Änderung). Nimmt die Tools des jüngsten Laufs. */
function resendLastDigest() {
  var saved = PropertiesService.getScriptProperties().getProperty("LAST_EDITION");
  if (saved) {
    var ed = JSON.parse(saved), d = new Date(ed.date), n = 0;
    activeSubs_().forEach(function (s) {
      if (MailApp.getRemainingDailyQuota() <= CONFIG.KEEP_MAIL_QUOTA) return;
      var mail = buildDigest_(ed.tools, s.token, d, ed.updates);
      MailApp.sendEmail({ to: s.email, subject: mail.subject, htmlBody: mail.html, body: mail.text, name: CONFIG.SENDER_NAME });
      n++;
    });
    console.log("Ausgabe vom " + Utilities.formatDate(d, "Europe/Berlin", "dd.MM.yyyy") + " erneut an " + n + " Abonnent:innen verschickt.");
    return { sent: n, tools: ed.tools.length, updates: ed.updates.length };
  }
  var sh = seenSheet_();
  if (sh.getLastRow() < 2) { console.log("Noch keine Ausgabe verschickt."); return { sent: 0 }; }
  var rows = sh.getRange(2, 1, sh.getLastRow() - 1, 2).getValues();
  var latest = 0;
  rows.forEach(function (r) { var t = new Date(r[1]).getTime(); if (t > latest) latest = t; });
  var urls = {};
  rows.forEach(function (r) { if (new Date(r[1]).getTime() === latest) urls[r[0]] = true; });
  var tools = loadPosts_().filter(function (p) { return urls[p.url]; });
  if (!tools.length || tools.length > 30) { console.log("Keine passende letzte Ausgabe gefunden (" + tools.length + ")."); return { sent: 0 }; }
  var subs = activeSubs_(), sent = 0, date = new Date(latest);
  subs.forEach(function (s) {
    if (MailApp.getRemainingDailyQuota() <= CONFIG.KEEP_MAIL_QUOTA) return;
    var mail = buildDigest_(tools, s.token, date);
    MailApp.sendEmail({ to: s.email, subject: mail.subject, htmlBody: mail.html, body: mail.text, name: CONFIG.SENDER_NAME });
    sent++;
  });
  console.log("Ausgabe vom " + Utilities.formatDate(date, "Europe/Berlin", "dd.MM.yyyy HH:mm") + " mit " + tools.length + " Tools erneut an " + sent + " Abonnent:innen verschickt.");
  return { sent: sent, tools: tools.length };
}

/* Vorschau an die eigene Adresse: Tools der letzten 7 Tage (sonst die 4 neuesten),
   ohne etwas zu verändern */
function sendTestDigest() {
  var all = loadPosts_().slice().sort(function (a, b) { return a.date < b.date ? 1 : -1; });
  var since = Utilities.formatDate(new Date(Date.now() - 7 * 86400000), "Europe/Berlin", "yyyy-MM-dd");
  var posts = all.filter(function (p) { return p.date >= since; });
  if (!posts.length) posts = all.slice(0, 4);
  var notes = commitNotes_(new Date(Date.now() - 7 * 86400000)) || [];
  var newPaths = {};
  posts.forEach(function (p) { newPaths[pagePath_(p.url)] = true; });
  var updates = [], used = {}, known = allKeys_(all.concat(LEFT_OUT));
  all.forEach(function (p) {
    var path = pagePath_(p.url);
    if (!path || newPaths[path] || used[path]) return;
    var mine = notesFor_(notes, p, path, known);
    if (mine.length) { used[path] = true; updates.push({ url: p.url, title: p.title, excerpt: p.excerpt, icon: p.icon, preview: p.preview, areas: p.areas, notes: mine }); }
  });
  var mail = buildDigest_(posts, "0123456789abcdef0123456789abcdef", new Date(), updates.slice(0, CONFIG.MAX_UPDATES));
  var me = Session.getEffectiveUser().getEmail();
  MailApp.sendEmail({ to: me, subject: "[Test] " + mail.subject, htmlBody: mail.html, body: mail.text, name: CONFIG.SENDER_NAME });
  console.log("Test-Newsletter an " + me + " verschickt.");
}

/* Vorschaubilder (Screenshots der Tool-Seiten), erstellt von der GitHub Action
   „Newsletter – Vorschaubilder“; index.json ordnet Seite → Bilddatei zu */
function loadPreviews_() {
  try {
    var r = UrlFetchApp.fetch(CONFIG.SITE_URL + "/assets/newsletter/previews/index.json?nocache=" + Date.now(), { muteHttpExceptions: true });
    return r.getResponseCode() === 200 ? JSON.parse(r.getContentText()) : {};
  } catch (err) { return {}; }
}

function previewFor_(previews, url) {
  if (!url || /^https?:\/\//.test(url)) return "";
  var m = previews[url.replace(/^\.?\//, "").replace(/[?#].*$/, "")];
  return m && m.file ? CONFIG.SITE_URL + "/assets/newsletter/previews/" + m.file + (m.v ? "?v=" + m.v : "") : "";
}

/* Weggelassene Tools (Freizeit, Handball): ihre Namen bleiben bekannt, damit ihre
   Commit-Nachrichten nicht versehentlich einem Schul-Tool zugeordnet werden */
var LEFT_OUT = [];

function loadPosts_() {
  var previews = loadPreviews_();
  var resp = UrlFetchApp.fetch(CONFIG.SITE_URL + "/posts-data.js?nocache=" + Date.now(), { muteHttpExceptions: true });
  if (resp.getResponseCode() !== 200) throw new Error("posts-data.js nicht erreichbar (" + resp.getResponseCode() + ")");
  var list = new Function(resp.getContentText() + "; return posts;")();
  var byUrl = {}, out = [];
  LEFT_OUT = [];
  list.forEach(function (p) {
    if (!p || !p.url || p.gate) return;            // geschützte Unterrichtsmaterialien nicht verlinken
    if (CONFIG.CATEGORIES.indexOf(p.category) === -1) { LEFT_OUT.push({ url: p.url, title: p.title }); return; }
    if (byUrl[p.url]) { byUrl[p.url].areas.push(area_(p)); return; }
    var item = { url: p.url, title: p.title, excerpt: short_(p.excerpt), icon: icon_(p), preview: previewFor_(previews, p.url), date: p.date || "", areas: [area_(p)] };
    byUrl[p.url] = item;
    out.push(item);
  });
  return out;
}

var AREAS = {
  schule: "Schule", handball: "Handball", freizeit: "Freizeit",
  mathematik: "Mathematik", arbeitslehre: "Arbeitslehre", faecheruebergreifend: "Classroom Management",
  weiterefaecher: "Weitere Fächer", sonstiges: "Sonstiges", jugend: "Jugend", maenner1: "Männer 1",
  maenner2: "Männer 2", hallendienst: "Hallendienst", training: "Training"
};
function area_(p) {
  var a = AREAS[p.category] || p.category || "";
  return p.subcategory ? a + " · " + (AREAS[p.subcategory] || p.subcategory) : a;
}

/* Piktogramm je Bereich (SVG-Vorlage + PNG in assets/newsletter/; Mail-Programme
   zeigen SVG nicht an, deshalb wird das PNG in doppelter Auflösung eingebunden) */
var ICONS = { mathematik: 1, arbeitslehre: 1, faecheruebergreifend: 1, weiterefaecher: 1, sonstiges: 1, handball: 1, freizeit: 1 };
function icon_(p) {
  var id = p.category === "schule" && ICONS[p.subcategory] ? p.subcategory : (ICONS[p.category] ? p.category : "sonstiges");
  return CONFIG.SITE_URL + "/assets/newsletter/" + id + ".png";
}

function toolLink_(url) {
  return /^https?:\/\//.test(url) ? url : CONFIG.SITE_URL + "/" + url.replace(/^\.?\//, "");
}

/* Kurze Erklärung: lange Beschreibungen nach ca. 200 Zeichen an einer Wortgrenze kürzen */
function short_(s) {
  s = String(s || "").trim();
  if (s.length <= 200) return s;
  var cut = s.slice(0, 200);
  var dot = cut.lastIndexOf(". ");
  if (dot > 110) return cut.slice(0, dot + 1);
  return cut.replace(/[\s,;:–-]+\S*$/, "") + " …";
}

function esc_(s) {
  return String(s).replace(/[&<>"']/g, function (c) {
    return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c];
  });
}

function buildDigest_(tools, token, date, updates) {
  updates = updates || [];
  var n = tools.length, u = updates.length;
  var dateStr = Utilities.formatDate(date, "Europe/Berlin", "dd.MM.yyyy");
  var subject = n === 0 && u === 0 ? "buildspace – diese Woche nichts Neues"
    : n === 0 ? (u <= 2 ? "Verbessert auf buildspace: " + updates.map(function (x) { return x.title; }).join(" und ")
                        : u + " Tools auf buildspace verbessert")
    : (n === 1 ? "Neu auf buildspace: " + tools[0].title : n + " neue Tools auf buildspace") +
      (u ? " + " + u + (u === 1 ? " Update" : " Updates") : "");
  var unsub = CONFIG.SITE_URL + "/" + CONFIG.PAGE + "?abmelden=" + token;
  var intro = n === 0 && u === 0 ? "Diese Woche ist kein neues Tool dazugekommen."
    : n === 0 ? "Diese Woche gibt es kein neues Tool – dafür " + (u === 1 ? "wurde ein Tool" : "wurden " + u + " Tools") + " verbessert:"
    : n === 1 ? "Diese Woche ist ein neues Tool dazugekommen:"
    : "Diese Woche sind " + n + " neue Tools dazugekommen:";

  var updRows = updates.map(function (t, i) {
    var link = toolLink_(t.url);
    var what = t.notes && t.notes.length ? t.notes.join(" · ") : t.excerpt;
    var pad = (i ? '14px' : '0') + ' 0 ' + (i < u - 1 ? '14px' : '0');
    return '<tr><td style="padding:' + pad + ';' + (i ? 'border-top:1px solid #eef0f3' : '') + '">' +
      '<a href="' + esc_(link) + '" style="display:block;text-decoration:none;color:#111827">' +
      '<table role="presentation" width="100%" cellpadding="0" cellspacing="0"><tr>' +
      '<td width="32" valign="top" style="width:32px;padding:0 12px 0 0">' +
      '<img src="' + esc_(t.icon) + '" width="32" height="32" alt="" style="display:block;width:32px;height:32px;border:0;border-radius:8px"></td>' +
      '<td valign="top">' +
      '<div style="font-size:15px;font-weight:700;line-height:1.3;color:#111827">' + esc_(t.title) + '</div>' +
      '<div style="font-size:14px;line-height:1.45;color:#4b5563;margin-top:2px">' + esc_(what) + '</div>' +
      '</td>' +
      (t.preview ? '<td width="112" valign="top" style="width:112px;padding:2px 0 0 12px">' +
        '<img src="' + esc_(t.preview) + '" width="112" height="70" alt="" style="display:block;width:112px;height:70px;object-fit:cover;border:1px solid #e5e7eb;border-radius:8px"></td>' : '') +
      '</tr></table></a></td></tr>';
  }).join("");
  var updBlock = !u ? "" :
    '<tr><td style="padding:' + (n ? '8px' : '0') + ' 4px 8px;font-size:13px;font-weight:700;letter-spacing:.06em;text-transform:uppercase;color:#6b7280">' +
    (n ? 'Außerdem verbessert' : 'Verbessert') + '</td></tr>' +
    '<tr><td style="padding:0 0 12px"><table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#ffffff;border:1px solid #e5e7eb;border-radius:16px">' +
    '<tr><td style="padding:16px"><table role="presentation" width="100%" cellpadding="0" cellspacing="0">' + updRows + '</table></td></tr></table></td></tr>';

  var cards = tools.map(function (t) {
    var link = toolLink_(t.url);
    return '<tr><td style="padding:0 0 12px">' +
      '<a href="' + esc_(link) + '" style="display:block;text-decoration:none;color:#111827;background:#ffffff;border:1px solid #e5e7eb;border-radius:16px;padding:16px">' +
      (t.preview ? '<img src="' + esc_(t.preview) + '" width="526" alt="Vorschau: ' + esc_(t.title) + '" style="display:block;width:100%;max-width:526px;height:auto;border:1px solid #e5e7eb;border-radius:10px;margin:0 0 14px">' : '') +
      '<table role="presentation" width="100%" cellpadding="0" cellspacing="0"><tr>' +
      '<td width="48" valign="top" style="width:48px;padding:2px 14px 0 0">' +
      '<img src="' + esc_(t.icon) + '" width="48" height="48" alt="" style="display:block;width:48px;height:48px;border:0;border-radius:12px"></td>' +
      '<td valign="top">' +
      '<div style="font-size:12px;color:#6b7280;letter-spacing:.02em;margin-bottom:3px">' + esc_(t.areas.join(" | ")) + '</div>' +
      '<div style="font-size:17px;font-weight:700;line-height:1.3;margin-bottom:4px;color:#111827">' + esc_(t.title) + '</div>' +
      '<div style="font-size:15px;line-height:1.45;color:#374151">' + esc_(t.excerpt) + '</div>' +
      '<div style="font-size:14px;color:#4f46e5;font-weight:600;margin-top:8px">Öffnen →</div>' +
      '</td></tr></table></a></td></tr>';
  }).join("");

  var html = '<!doctype html><html lang="de"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">' +
    '<title>' + esc_(subject) + '</title></head>' +
    '<body style="margin:0;padding:0;background:#f3f4f6;font-family:-apple-system,BlinkMacSystemFont,Segoe UI,Roboto,Helvetica,Arial,sans-serif">' +
    '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#f3f4f6"><tr><td align="center" style="padding:24px 12px">' +
    '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:560px">' +
    '<tr><td style="background:linear-gradient(135deg,#1e1b4b,#4338ca);background-color:#312e81;border-radius:18px;padding:24px 22px;color:#ffffff">' +
    '<div style="font-size:13px;opacity:.8">Wochen-Newsletter · ' + dateStr + '</div>' +
    '<table role="presentation" cellpadding="0" cellspacing="0" style="margin-top:8px"><tr>' +
    '<td valign="middle" style="padding-right:12px"><img src="' + CONFIG.SITE_URL + '/assets/app-icon-v3-96.png" width="40" height="40" alt="" style="display:block;width:40px;height:40px;border:0;border-radius:10px"></td>' +
    '<td valign="middle" style="font-size:26px;font-weight:800;color:#ffffff">buildspace</td></tr></table>' +
    '<div style="font-size:15px;margin-top:6px;opacity:.9">' + esc_(intro) + '</div></td></tr>' +
    '<tr><td style="height:16px"></td></tr>' + cards + updBlock +
    '<tr><td align="center" style="padding:8px 0 4px"><a href="' + CONFIG.SITE_URL + '" style="display:inline-block;background:#4f46e5;color:#ffffff;text-decoration:none;font-weight:600;padding:12px 22px;border-radius:999px">Alle Tools ansehen</a></td></tr>' +
    '<tr><td style="padding:20px 8px 0;font-size:12px;line-height:1.5;color:#6b7280;text-align:center">' +
    'Du bekommst diese Mail, weil du den buildspace-Newsletter auf buildspaceos.de abonniert hast.<br>' +
    '<a href="' + esc_(unsub) + '" style="color:#6b7280">Newsletter abbestellen</a> · ' +
    '<a href="' + CONFIG.SITE_URL + '/impressum.html" style="color:#6b7280">Impressum</a> · ' +
    '<a href="' + CONFIG.SITE_URL + '/datenschutz.html" style="color:#6b7280">Datenschutz</a></td></tr>' +
    '</table></td></tr></table></body></html>';

  var text = "buildspace – Wochen-Newsletter vom " + dateStr + "\n\n" + intro + "\n\n" +
    tools.map(function (t) {
      return t.title + " (" + t.areas.join(" | ") + ")\n" + t.excerpt + "\n" + toolLink_(t.url);
    }).join("\n\n") +
    (u ? (n ? "\n\n— Außerdem verbessert —\n\n" : "") + updates.map(function (t) {
      return t.title + ": " + (t.notes && t.notes.length ? t.notes.join(" · ") : t.excerpt) + "\n" + toolLink_(t.url);
    }).join("\n\n") : "") +
    "\n\nAlle Tools: " + CONFIG.SITE_URL + "\n\nNewsletter abbestellen: " + unsub + "\n";
  return { subject: subject, html: html, text: text };
}

/* ---------------- Bestätigungs-Mail ---------------- */

function sendConfirmMail_(email, token) {
  var link = CONFIG.SITE_URL + "/" + CONFIG.PAGE + "?bestaetigen=" + token;
  var html = '<!doctype html><html lang="de"><head><meta charset="utf-8"></head>' +
    '<body style="margin:0;padding:24px 12px;background:#f3f4f6;font-family:-apple-system,BlinkMacSystemFont,Segoe UI,Roboto,Helvetica,Arial,sans-serif">' +
    '<table role="presentation" width="100%" cellpadding="0" cellspacing="0"><tr><td align="center">' +
    '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:520px;background:#ffffff;border-radius:18px;border:1px solid #e5e7eb">' +
    '<tr><td style="padding:26px 24px;color:#111827">' +
    '<div style="font-size:24px;font-weight:800">buildspace</div>' +
    '<p style="font-size:16px;line-height:1.5">Fast geschafft! Bitte bestätige deine Anmeldung zum wöchentlichen buildspace-Newsletter. Er kommt einmal pro Woche – nur wenn es neue Tools gibt.</p>' +
    '<p style="text-align:center;margin:26px 0"><a href="' + esc_(link) + '" style="display:inline-block;background:#4f46e5;color:#ffffff;text-decoration:none;font-weight:700;padding:14px 26px;border-radius:999px">Anmeldung bestätigen</a></p>' +
    '<p style="font-size:13px;line-height:1.5;color:#6b7280">Du hast dich nicht angemeldet? Dann ignoriere diese Mail einfach – ohne Bestätigung bekommst du nichts, und deine Adresse wird nach ' + CONFIG.PENDING_DAYS + ' Tagen automatisch gelöscht.</p>' +
    '</td></tr></table></td></tr></table></body></html>';
  var text = "Bitte bestätige deine Anmeldung zum buildspace-Newsletter:\n" + link +
    "\n\nDu hast dich nicht angemeldet? Dann ignoriere diese Mail einfach.";
  MailApp.sendEmail({ to: email, subject: "Bitte bestätigen: buildspace-Newsletter", htmlBody: html, body: text, name: CONFIG.SENDER_NAME });
  countConfirm_();
}

function confirmBudgetOk_() {
  var props = PropertiesService.getScriptProperties();
  var key = "confirm_" + Utilities.formatDate(new Date(), "Europe/Berlin", "yyyyMMdd");
  var n = Number(props.getProperty(key) || 0);
  return n < CONFIG.MAX_CONFIRM_PER_DAY && MailApp.getRemainingDailyQuota() > CONFIG.KEEP_MAIL_QUOTA;
}

function countConfirm_() {
  var props = PropertiesService.getScriptProperties();
  var key = "confirm_" + Utilities.formatDate(new Date(), "Europe/Berlin", "yyyyMMdd");
  props.setProperty(key, String(Number(props.getProperty(key) || 0) + 1));
}

/* ---------------- Tabelle ---------------- */

function book_() {
  var props = PropertiesService.getScriptProperties();
  var id = props.getProperty("SHEET_ID");
  if (id) return SpreadsheetApp.openById(id);
  var ss = SpreadsheetApp.create("buildspace Newsletter – Abonnenten (privat)");
  props.setProperty("SHEET_ID", ss.getId());
  return ss;
}

function subsSheet_() {
  var ss = book_();
  var sh = ss.getSheetByName(SHEET_SUBS);
  if (!sh) {
    sh = ss.getSheets()[0];
    if (sh.getLastRow() > 0) sh = ss.insertSheet(SHEET_SUBS);
    sh.setName(SHEET_SUBS);
    sh.appendRow(HEAD);
    sh.setFrozenRows(1);
    sh.getRange("A:C").setNumberFormat("@");  // als reiner Text speichern, nie als Formel
  }
  return sh;
}

function seenSheet_() {
  var ss = book_();
  var sh = ss.getSheetByName(SHEET_SEEN);
  if (!sh) {
    sh = ss.insertSheet(SHEET_SEEN);
    sh.appendRow(["url", "gesehen am"]);
    sh.setFrozenRows(1);
  }
  return sh;
}

function standSheet_() {
  var ss = book_();
  var sh = ss.getSheetByName(SHEET_STAND);
  if (!sh) {
    sh = ss.insertSheet(SHEET_STAND);
    sh.appendRow(["seite", "fingerabdruck", "geändert am"]);
    sh.setFrozenRows(1);
  }
  return sh;
}

function findRow_(sh, col, value) {
  var last = sh.getLastRow();
  if (last < 2) return 0;
  var vals = sh.getRange(2, col + 1, last - 1, 1).getValues();
  for (var i = 0; i < vals.length; i++) if (String(vals[i][0]) === value) return i + 2;
  return 0;
}

function activeSubs_() {
  var sh = subsSheet_();
  var last = sh.getLastRow();
  if (last < 2) return [];
  return sh.getRange(2, 1, last - 1, 3).getValues()
    .filter(function (r) { return r[1] === "active"; })
    .map(function (r) { return { email: r[0], token: r[2] }; });
}

function cleanupPending_() {
  var sh = subsSheet_();
  var last = sh.getLastRow();
  if (last < 2) return;
  var vals = sh.getRange(2, 1, last - 1, 4).getValues();
  var limit = Date.now() - CONFIG.PENDING_DAYS * 86400000;
  for (var i = vals.length - 1; i >= 0; i--) {
    if (vals[i][1] === "pending" && new Date(vals[i][3]).getTime() < limit) sh.deleteRow(i + 2);
  }
}

function removeSeen_(sh, urls) {
  var last = sh.getLastRow();
  if (last < 2) return;
  var vals = sh.getRange(2, 1, last - 1, 1).getValues();
  for (var i = vals.length - 1; i >= 0; i--) if (urls[vals[i][0]]) sh.deleteRow(i + 2);
}

/* ---------------- Hilfen ---------------- */

function newToken_() {
  var bytes = Utilities.computeDigest(Utilities.DigestAlgorithm.MD5, Utilities.getUuid() + Utilities.getUuid() + Date.now());
  return hex_(bytes);
}

function withLock_(fn) {
  var lock = LockService.getScriptLock();
  lock.waitLock(20000);
  try { return fn(); } finally { lock.releaseLock(); }
}

/* ---------------- Einrichtung ---------------- */

function setup() {
  subsSheet_();
  seenSheet_();
  ScriptApp.getProjectTriggers().forEach(function (t) {
    if (t.getHandlerFunction() === "sendWeeklyDigest") ScriptApp.deleteTrigger(t);
  });
  ScriptApp.newTrigger("sendWeeklyDigest").timeBased()
    .onWeekDay(CONFIG.SEND_DAY).atHour(CONFIG.SEND_HOUR).inTimezone("Europe/Berlin").create();
  // Bestehende Tools merken, damit der erste echte Newsletter nur Neues enthält
  if (seenSheet_().getLastRow() < 2) sendWeeklyDigest();
  status();
}

function status() {
  var sh = subsSheet_();
  var rows = sh.getLastRow() > 1 ? sh.getRange(2, 2, sh.getLastRow() - 1, 1).getValues() : [];
  var active = rows.filter(function (r) { return r[0] === "active"; }).length;
  console.log("Tabelle: " + book_().getUrl());
  console.log("Aktive Abos: " + active + ", unbestätigt: " + (rows.length - active));
  console.log("Gemerkte Tools: " + Math.max(0, seenSheet_().getLastRow() - 1));
  console.log("Mail-Kontingent heute noch: " + MailApp.getRemainingDailyQuota());
  console.log("Zeitplan: " + ScriptApp.getProjectTriggers().map(function (t) { return t.getHandlerFunction(); }).join(", "));
}
