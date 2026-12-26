// Amici: chi e in linea, in che stanza sta, e le chiamate. Niente account e niente disco:
// la lista sta sul PC di ognuno, qui c'e solo chi e collegato adesso.
// Ogni gioco ha un segreto suo; il codice amico si ricava dal segreto, quindi nessuno puo spacciarsi per un altro.
// Si vedono solo due che si hanno in lista a vicenda. Chi ha messo l'altro da solo gli manda una richiesta.
import crypto from "node:crypto";

const ALFABETO = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"; // come i codici stanza
const LUNGO = 8;
const GIRI = 60_000;            // ricavare il codice costa: provare segreti a caso non conviene a nessuno
const MAX_AMICI = 100;
const MAX_IN_LINEA = 2000;
const MUTO_MS = 90_000;         // il gioco batte un colpo ogni 20 secondi
const STATI = new Set(["menu", "stanza", "partita"]);

export const pulisciCodice = (c) => String(c || "").toUpperCase().replace(/[^A-Z0-9]/g, "").slice(0, LUNGO);
const buono = (c) => c.length === LUNGO && [...c].every((x) => ALFABETO.includes(x));

export function codiceDi(segreto) {
  return new Promise((si, no) => crypto.pbkdf2(segreto, "war-or-death-amici", GIRI, 16, "sha256", (e, b) => {
    if (e) return no(e);
    let c = "";
    for (let i = 0; i < LUNGO; i++) c += ALFABETO[b.readUInt16BE(i * 2) % ALFABETO.length];
    si(c);
  }));
}

export class Amici {
  constructor(pulisciNome) { this.pulisciNome = pulisciNome; this.inLinea = new Map(); this.prove = new Map(); }
  quanti() { return this.inLinea.size; }
  capisce(t) { return t === "friends_on" || t === "friends" || t === "status" || t === "invite"; }

  async ricevi(conn, m) {
    if (m.t === "friends_on") return this.entra(conn, m);
    if (!conn.amico) return conn.error("friends_off", "Prima bisogna presentarsi");
    if (m.t === "friends") { this.lista(conn, m.list); return; }
    if (m.t === "status") { this.stato(conn, m); return; }
    if (m.t === "invite") this.chiama(conn, m);
  }

  async entra(conn, m) {
    if (conn.amico || conn.entrando) return;
    const segreto = String(m.secret || "");
    if (segreto.length < 32 || segreto.length > 128) return conn.error("bad_secret", "Identita non valida");
    const t = Date.now(), prove = (this.prove.get(conn.ip) || []).filter((x) => t - x < 60_000);
    prove.push(t); this.prove.set(conn.ip, prove);
    if (prove.length > 20) return conn.error("rate", "Troppi tentativi, aspetta un minuto");
    if (this.inLinea.size >= MAX_IN_LINEA) return conn.error("full", "Server pieno, riprova tra poco");
    conn.entrando = true;
    const code = await codiceDi(segreto);
    conn.entrando = false;
    if (!conn.alive) return;
    const prima = this.inLinea.get(code);
    conn.amico = { code, name: this.pulisciNome(m.name), lista: new Set(), state: "menu", room: "", open: false, game: "", chiamate: [] };
    this.inLinea.set(code, conn);
    if (prima && prima !== conn) { prima.amico = null; prima.error("elsewhere", "Il gioco e aperto da un'altra parte"); prima.close(); }
    conn.send({ t: "friends_on", code });
    this.lista(conn, m.list);
  }

  insieme(a, b) { return a.amico.lista.has(b.amico.code) && b.amico.lista.has(a.amico.code); }
  scheda(c) {
    const a = c.amico;
    // Il codice della stanza lo vedono solo gli amici, e solo se c'e posto.
    return { t: "friend", code: a.code, name: a.name, online: true, state: a.state, game: a.game, room: a.open ? a.room : "" };
  }
  aTutti(conn, dati) {
    for (const code of conn.amico.lista) {
      const altro = this.inLinea.get(code);
      if (altro && altro.amico.lista.has(conn.amico.code)) altro.send(dati);
    }
  }

  lista(conn, list) {
    const a = conn.amico, vecchia = a.lista;
    a.lista = new Set((Array.isArray(list) ? list : []).slice(0, MAX_AMICI).map(pulisciCodice).filter((c) => buono(c) && c !== a.code));
    for (const code of vecchia) if (!a.lista.has(code)) {   // tolto dalla lista: non mi vede piu
      const altro = this.inLinea.get(code);
      if (altro && altro.amico.lista.has(a.code)) altro.send({ t: "friend", code: a.code, online: false });
    }
    for (const code of a.lista) {
      const altro = this.inLinea.get(code);
      if (!altro) continue;
      if (altro.amico.lista.has(a.code)) {
        conn.send(this.scheda(altro));
        if (!vecchia.has(code)) altro.send(this.scheda(conn));
      } else if (!vecchia.has(code)) altro.send({ t: "friend_ask", code: a.code, name: a.name });
    }
    // Chi mi ha messo in lista mentre ero spento: la sua richiesta arriva adesso.
    if (!a.presentato) {
      a.presentato = true;
      for (const [code, altro] of this.inLinea)
        if (altro !== conn && altro.amico.lista.has(a.code) && !a.lista.has(code)) conn.send({ t: "friend_ask", code, name: altro.amico.name });
    }
  }

  stato(conn, m) {
    const a = conn.amico;
    if (m.name) a.name = this.pulisciNome(m.name);
    a.state = STATI.has(m.state) ? m.state : "menu";
    a.room = String(m.room || "").toUpperCase().replace(/[^A-Z0-9]/g, "").slice(0, 6);
    a.open = m.open === true && a.room.length === 6;
    a.game = String(m.game || "").replace(/[^a-z_]/g, "").slice(0, 16);
    this.aTutti(conn, this.scheda(conn));
  }

  chiama(conn, m) {
    const a = conn.amico, t = Date.now(), altro = this.inLinea.get(pulisciCodice(m.to));
    a.chiamate = a.chiamate.filter((x) => t - x < 60_000);
    if (a.chiamate.length >= 10) return conn.error("rate", "Troppe chiamate, aspetta un minuto");
    if (!altro || !this.insieme(conn, altro)) return conn.send({ t: "invite_no", to: pulisciCodice(m.to) });
    if (!a.open) return;
    a.chiamate.push(t);
    altro.send({ t: "invite", from: a.code, name: a.name, room: a.room, game: a.game });
    conn.send({ t: "invite_ok", to: altro.amico.code });
  }

  via(conn) {
    const a = conn.amico;
    if (!a || this.inLinea.get(a.code) !== conn) return;
    this.aTutti(conn, { t: "friend", code: a.code, online: false });
    this.inLinea.delete(a.code); conn.amico = null;
  }

  pulisci(t) {
    for (const conn of [...this.inLinea.values()]) if (t - conn.visto > MUTO_MS) conn.close();
    for (const [ip, l] of this.prove) if (!l.some((x) => t - x < 60_000)) this.prove.delete(ip);
  }
}
