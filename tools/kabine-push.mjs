// Kabine – Push-Benachrichtigungen verschicken (läuft alle 15 Minuten als GitHub Action,
// siehe .github/workflows/kabine-push.yml und firebase/ANLEITUNG.md, Abschnitt „Kabine – Benachrichtigungen“).
//
// Pro Mannschaft mit angemeldeten Geräten (kabine/{team}/push/*):
//  • ⏰ Antwort fehlt – bis zu 3 Std. vor der Antwortfrist an alle Eingeladenen ohne Antwort
//  • 🆕 Neue Termine und ❌ Absagen
//  • 💬 Neue Pinnwand-Beiträge und Umfragen (nicht an das Gerät, das gepostet hat)
//  • 🧹 Hallendienst am Abend (17–21 Uhr) vor dem eigenen Dienst
// Was schon verschickt wurde, steht in kabine/{team}/pushlog/stand (für die App gesperrt).
//
// Umgebung: FIREBASE_SA (Schlüssel-JSON des Dienstkontos), TEST_TEAM=<id> schickt nur eine
// Testnachricht an alle Geräte dieser Mannschaft, PROBE=true zeigt nur an, was verschickt würde.
import fs from "node:fs";
import crypto from "node:crypto";
import { leseSchluessel } from "./firestore-regeln.mjs";

const PROJEKT = "kanban-board-281da";
const DB = `https://firestore.googleapis.com/v1/projects/${PROJEKT}/databases/(default)/documents`;
const SEITE = "https://buildspaceos.de/kabine/index.html";
const FRIST_VORLAUF = 3 * 3600e3;
const summary = process.env.GITHUB_STEP_SUMMARY;
const log = (t) => { console.log(t); if (summary) fs.appendFileSync(summary, t + "\n"); };
const PROBE = process.env.PROBE === "true";

// ---------- Zugang ----------
let TOKEN = "";
async function anmelden() {
  const sa = leseSchluessel(process.env.FIREBASE_SA);
  const b64 = (o) => Buffer.from(JSON.stringify(o)).toString("base64url");
  const jetzt = Math.floor(Date.now() / 1000);
  const kopf = b64({ alg: "RS256", typ: "JWT" });
  const inhalt = b64({ iss: sa.client_email, scope: "https://www.googleapis.com/auth/cloud-platform", aud: "https://oauth2.googleapis.com/token", iat: jetzt, exp: jetzt + 3600 });
  const sig = crypto.createSign("RSA-SHA256").update(`${kopf}.${inhalt}`).sign(sa.private_key.replace(/\\n/g, "\n"), "base64url");
  const r = await fetch("https://oauth2.googleapis.com/token", { method: "POST", headers: { "Content-Type": "application/x-www-form-urlencoded" }, body: new URLSearchParams({ grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion: `${kopf}.${inhalt}.${sig}` }) });
  const d = await r.json().catch(() => ({}));
  if (!r.ok || !d.access_token) throw new Error(`Google lehnt den Schlüssel ab: ${d.error_description || d.error || r.status}`);
  TOKEN = d.access_token;
  return sa.client_email;
}
class RechteFehler extends Error {}
async function api(url, opt = {}) {
  const r = await fetch(url, { ...opt, headers: { Authorization: `Bearer ${TOKEN}`, "Content-Type": "application/json", ...(opt.headers || {}) } });
  const d = await r.json().catch(() => ({}));
  if (r.status === 403) throw new RechteFehler(d.error && d.error.message || "403");
  return { ok: r.ok, status: r.status, d };
}

// ---------- Firestore (REST) ----------
function wert(v) {
  if (!v) return null;
  if ("stringValue" in v) return v.stringValue;
  if ("integerValue" in v) return Number(v.integerValue);
  if ("doubleValue" in v) return v.doubleValue;
  if ("booleanValue" in v) return v.booleanValue;
  if ("timestampValue" in v) return new Date(v.timestampValue).getTime();
  if ("mapValue" in v) return felder(v.mapValue.fields || {});
  if ("arrayValue" in v) return (v.arrayValue.values || []).map(wert);
  return null;
}
const felder = (f) => Object.fromEntries(Object.entries(f || {}).map(([k, v]) => [k, wert(v)]));
const doc = (d) => ({ id: d.name.split("/").pop(), pfad: d.name.split("/documents/")[1], ...felder(d.fields) });
async function liste(pfad) {
  const out = []; let seite = "";
  do {
    const { ok, status, d } = await api(`${DB}/${pfad}?pageSize=300${seite ? "&pageToken=" + seite : ""}`);
    if (!ok) { if (status === 404) return out; throw new Error(`Lesen ${pfad}: ${status} ${JSON.stringify(d.error || d).slice(0, 200)}`); }
    (d.documents || []).forEach((x) => out.push(doc(x)));
    seite = d.nextPageToken || "";
  } while (seite);
  return out;
}
async function lesen(pfad) {
  const { ok, status, d } = await api(`${DB}/${pfad}`);
  if (status === 404) return null;
  if (!ok) throw new Error(`Lesen ${pfad}: ${status}`);
  return doc(d);
}
async function abfrage(eltern, sammlung, feld, op, v) {
  const value = typeof v === "number" ? { timestampValue: new Date(v).toISOString() } : Array.isArray(v) ? { arrayValue: { values: v.map((s) => ({ stringValue: s })) } } : { stringValue: v };
  const { ok, status, d } = await api(`${DB}/${eltern}:runQuery`, { method: "POST", body: JSON.stringify({ structuredQuery: { from: [{ collectionId: sammlung }], where: { fieldFilter: { field: { fieldPath: feld }, op, value } } } }) });
  if (!ok) throw new Error(`Abfrage ${eltern}/${sammlung}: ${status} ${JSON.stringify(d).slice(0, 200)}`);
  return (Array.isArray(d) ? d : []).filter((x) => x.document).map((x) => doc(x.document));
}
async function schreiben(pfad, daten) {
  const { ok, status } = await api(`${DB}/${pfad}`, { method: "PATCH", body: JSON.stringify({ fields: { json: { stringValue: JSON.stringify(daten) } } }) });
  if (!ok) throw new Error(`Schreiben ${pfad}: ${status}`);
}
const loeschen = (pfad) => api(`${DB}/${pfad}`, { method: "DELETE" });

// ---------- Versand (FCM HTTP v1) ----------
async function senden(token, n) {
  if (PROBE) return "ok";
  const { ok, status, d } = await api(`https://fcm.googleapis.com/v1/projects/${PROJEKT}/messages:send`, {
    method: "POST",
    body: JSON.stringify({ message: { token, webpush: { headers: { Urgency: "high", TTL: "86400" }, data: { titel: n.titel, text: n.text, url: n.url, tag: n.tag || "" } } } }),
  });
  if (ok) return "ok";
  const code = JSON.stringify(d.error || {});
  if (status === 404 || /UNREGISTERED|registration-token-not-registered|Requested entity was not found/i.test(code)) return "weg";
  if (status === 400 && /INVALID_ARGUMENT/.test(code) && /token/i.test(code)) return "weg";
  throw new Error(`FCM ${status}: ${code.slice(0, 200)}`);
}

// ---------- Hilfen ----------
const TZ = "Europe/Berlin";
const berlin = (ms, opt) => new Date(ms).toLocaleString("de-DE", { timeZone: TZ, ...opt });
const tagText = (ms) => berlin(ms, { weekday: "short", day: "numeric", month: "numeric" });
const uhr = (ms) => berlin(ms, { hour: "2-digit", minute: "2-digit" });
const isoBerlin = (ms) => { const p = Object.fromEntries(new Intl.DateTimeFormat("en-CA", { timeZone: TZ, year: "numeric", month: "2-digit", day: "2-digit" }).formatToParts(new Date(ms)).map((x) => [x.type, x.value])); return `${p.year}-${p.month}-${p.day}`; };
const stundeBerlin = (ms) => Number(new Intl.DateTimeFormat("en-GB", { timeZone: TZ, hour: "2-digit", hourCycle: "h23" }).format(new Date(ms)));
const norm = (s) => String(s || "").trim().toLowerCase().replace(/\s+/g, " ");
const TYP = { training: "🏃", spiel: "🤾", event: "🎉" };
const titelVon = (t) => t.typ === "spiel" && t.gegner ? (t.heim !== false ? "Heimspiel gegen " : "Auswärtsspiel bei ") + t.gegner : t.titel || (t.typ === "training" ? "Training" : t.typ === "spiel" ? "Spiel" : "Termin");
const kurz = (s, n) => { s = String(s || "").replace(/\s+/g, " ").trim(); return s.length > n ? s.slice(0, n - 1) + "…" : s; };

// ---------- Eine Mannschaft ----------
async function mannschaft(teamDoc, geraete, jetzt) {
  const T = teamDoc.id, team = teamDoc;
  const link = (extra = "") => `${SEITE}?team=${T}${extra}`;
  const mitglieder = Object.entries(team.mitglieder || {}).filter(([, m]) => m && m.aktiv !== false).map(([id, m]) => ({ id, ...m }));
  const mIds = new Set(mitglieder.map((m) => m.id));
  geraete = geraete.filter((g) => g.token && mIds.has(g.spieler));
  if (!geraete.length) return { n: 0 };
  const art = (g, a) => !g.arten || g.arten[a] !== false;

  const standDoc = await lesen(`kabine/${T}/pushlog/stand`);
  const stand = standDoc && standDoc.json ? JSON.parse(standDoc.json) : null;
  const erst = !stand;
  const zuletzt = stand ? stand.zuletzt : jetzt;
  const gesendet = (stand && stand.gesendet) || {};
  const schonDa = (k) => !!gesendet[k];
  const markieren = (k) => { gesendet[k] = jetzt; };

  const termine = (await abfrage(`kabine/${T}`, "termine", "start", "GREATER_THAN_OR_EQUAL", jetzt - 864e5)).filter((t) => t.start > jetzt);
  const antworten = new Set((await abfrage(`kabine/${T}`, "antworten", "start", "GREATER_THAN_OR_EQUAL", jetzt - 864e5)).map((a) => a.id));
  const abw = await liste(`kabine/${T}/abwesenheiten`);
  const eingeladen = (t) => (t.kader && t.kader.length ? mitglieder.filter((m) => t.kader.includes(m.id)) : mitglieder);
  const nachrichten = []; // { g, titel, text, url, tag }
  const an = (filter, n) => geraete.filter(filter).forEach((g) => nachrichten.push({ g, ...n }));

  // ⏰ Antwort fehlt
  for (const t of termine) {
    if (t.abgesagt || !t.fristBis || t.fristBis <= jetzt || t.fristBis > jetzt + FRIST_VORLAUF) continue;
    for (const m of eingeladen(t)) {
      const k = `f_${t.id}_${m.id}`;
      if (schonDa(k) || antworten.has(`${t.id}_${m.id}`) || t.standard === "ja") continue;
      if (abw.some((a) => a.spieler === m.id && a.von <= t.datum && a.bis >= t.datum)) continue;
      markieren(k);
      an((g) => g.spieler === m.id && art(g, "frist"), { titel: `⏰ Deine Antwort fehlt`, text: `${TYP[t.typ] || ""} ${titelVon(t)} · ${tagText(t.start)}, ${uhr(t.start)} Uhr – bitte bis ${uhr(t.fristBis)} Uhr zu- oder absagen.`, url: link(`&termin=${t.id}`), tag: `f_${t.id}` });
    }
  }

  // 🆕 Neue Termine (pro Gerät zusammengefasst) und ❌ Absagen
  const neu = termine.filter((t) => !t.abgesagt && t.erstellt && t.erstellt > zuletzt - 60e3 && !schonDa(`n_${t.id}`));
  neu.forEach((t) => markieren(`n_${t.id}`));
  if (!erst && neu.length) {
    for (const g of geraete.filter((g) => art(g, "termine"))) {
      const meine = neu.filter((t) => eingeladen(t).some((m) => m.id === g.spieler)).sort((a, b) => a.start - b.start);
      if (!meine.length) continue;
      const t = meine[0];
      nachrichten.push(meine.length === 1
        ? { g, titel: `🆕 Neuer Termin: ${titelVon(t)}`, text: `${tagText(t.start)}, ${uhr(t.start)} Uhr${t.ort ? " · " + t.ort : ""} – jetzt zu- oder absagen.`, url: link(`&termin=${t.id}`), tag: `n_${t.id}` }
        : { g, titel: `🆕 ${meine.length} neue Termine`, text: `Ab ${tagText(t.start)}: ${titelVon(t)}${meine.length > 1 ? " und weitere" : ""} – jetzt zu- oder absagen.`, url: link("&tab=termine"), tag: `n_${T}` });
    }
  }
  for (const t of termine.filter((t) => t.abgesagt && !schonDa(`a_${t.id}`))) {
    markieren(`a_${t.id}`);
    if (erst || !(t.aktualisiert > zuletzt - 60e3)) continue;
    const wer = new Set(eingeladen(t).map((m) => m.id));
    an((g) => wer.has(g.spieler) && art(g, "termine"), { titel: `❌ Fällt aus: ${titelVon(t)}`, text: `${tagText(t.start)}, ${uhr(t.start)} Uhr${t.absageGrund ? " – " + t.absageGrund : ""}`, url: link(`&termin=${t.id}`), tag: `a_${t.id}` });
  }

  // 💬 Pinnwand
  const posts = await abfrage(`kabine/${T}`, "posts", "at", "GREATER_THAN_OR_EQUAL", zuletzt - 60e3);
  for (const p of posts) {
    if (schonDa(`p_${p.id}`)) continue;
    markieren(`p_${p.id}`);
    if (erst) continue;
    const n = p.umfrage
      ? { titel: `📊 Neue Umfrage von ${p.autor}`, text: kurz(p.umfrage.frage, 160) }
      : { titel: `${p.wichtig ? "📌" : "💬"} ${p.autor}`, text: kurz(p.text, 160) };
    an((g) => art(g, "pinnwand") && g.uid !== p.uid && !(p.spieler && g.spieler === p.spieler), { ...n, url: link("&tab=pinnwand"), tag: `p_${p.id}` });
  }

  // 🧹 Hallendienst morgen (abends)
  if (team.hallendienst && stundeBerlin(jetzt) >= 17 && stundeBerlin(jetzt) <= 21) {
    const morgen = isoBerlin(jetzt + 864e5);
    const dienste = await abfrage(`hallendienst/${team.hallendienst}`, "dienste", "datum", "EQUAL", morgen).catch(() => []);
    if (dienste.length) {
      const eintraege = await abfrage(`hallendienst/${team.hallendienst}`, "eintraege", "dienst", "IN", dienste.slice(0, 30).map((d) => d.id)).catch(() => []);
      for (const e of eintraege) {
        const d = dienste.find((x) => x.id === e.dienst); if (!d || e.platz >= d.plaetze) continue;
        const nn = norm(e.name);
        const m = mitglieder.find((x) => norm(x.name) === nn) || (() => { const k = mitglieder.filter((x) => norm(x.name).split(" ")[0] === nn); return !nn.includes(" ") && k.length === 1 ? k[0] : null; })();
        if (!m) continue;
        const k = `h_${d.id}_${m.id}`;
        if (schonDa(k)) continue;
        markieren(k);
        an((g) => g.spieler === m.id && art(g, "hallendienst"), { titel: `🧹 Morgen Hallendienst`, text: `${d.titel || "Dienst"} · ${d.von || ""}${d.bis ? "–" + d.bis : ""} Uhr`, url: `https://buildspaceos.de/hallendienst/index.html?plan=${team.hallendienst}`, tag: k });
      }
    }
  }

  // Versenden
  let ok = 0, weg = 0;
  for (const n of nachrichten) {
    const r = await senden(n.g.token, n);
    if (r === "ok") ok++;
    else if (r === "weg") { weg++; if (!PROBE) await loeschen(n.g.pfad); n.g.token = ""; }
    if (PROBE) log(`  → ${n.g.spieler}: ${n.titel} | ${n.text}`);
  }
  // Stand speichern (alte Einträge nach 30 Tagen vergessen)
  for (const [k, t] of Object.entries(gesendet)) if (jetzt - t > 30 * 864e5) delete gesendet[k];
  if (!PROBE) await schreiben(`kabine/${T}/pushlog/stand`, { zuletzt: jetzt, gesendet });
  return { n: ok, weg, erst };
}

// ---------- Hauptprogramm ----------
async function main() {
  const konto = await anmelden();
  const jetzt = Date.now();
  let teams;
  try { teams = await liste("kabine"); }
  catch (e) { throw e; }
  const testTeam = (process.env.TEST_TEAM || "").trim();
  let gesamt = 0;
  for (const team of teams) {
    if (testTeam && team.id !== testTeam) continue;
    const geraete = await liste(`kabine/${team.id}/push`);
    if (!geraete.length) continue;
    if (testTeam) {
      let n = 0;
      for (const g of geraete) { const r = await senden(g.token, { titel: "🔔 Testnachricht", text: `Benachrichtigungen für ${team.titel || "die Kabine"} funktionieren.`, url: `${SEITE}?team=${team.id}`, tag: "test" }); if (r === "ok") n++; else if (r === "weg") await loeschen(g.pfad); }
      log(`Test „${team.titel}“: ${n} von ${geraete.length} Geräten erreicht.`);
      return;
    }
    const r = await mannschaft(team, geraete, jetzt);
    gesamt += r.n;
    if (r.n || r.weg || r.erst) log(`„${team.titel}“: ${r.n} Nachricht(en)${r.weg ? `, ${r.weg} abgemeldete Geräte entfernt` : ""}${r.erst ? " (erster Lauf – nur Stand gemerkt)" : ""}`);
  }
  if (testTeam) log(`Mannschaft ${testTeam} hat keine angemeldeten Geräte (oder gibt es nicht).`);
  console.log(`Fertig (${konto}): ${gesamt} Nachrichten.`);
}

main().catch((e) => {
  if (e instanceof RechteFehler) {
    log("❌ Dem Dienstkonto fehlen Rechte: " + e.message);
    log("Bitte in Google Cloud › IAM dem Dienstkonto aus FIREBASE_SERVICE_ACCOUNT die Rollen **Cloud Datastore User** und **Firebase Cloud Messaging API Admin** geben (firebase/ANLEITUNG.md).");
  } else log("❌ " + (e && e.message || e));
  process.exit(1);
});
