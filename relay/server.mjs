// WAR OR DEATH - relay stanze online (zero dipendenze, Node >= 18)
// Scopo: Nicholas e Luca si collegano entrambi in uscita (wss) al relay,
// niente port forwarding / UPnP / CGNAT. Il relay NON conosce le regole:
// inoltra buste opache tra host e ospite e marca il ruolo mittente.
// L'host resta autoritativo: l'ospite manda intenti, l'host valida e
// rimanda esiti/eventi (stesso modello dell'online ENet v0.61).
import http from "node:http";
import crypto from "node:crypto";
import { Amici } from "./amici.mjs";

const PORT = Number(process.env.PORT || 8787);
const MAX_PAYLOAD = 64 * 1024;          // busta di gioco massima (byte)
const MAX_ROOMS = 500;
const MAX_CONN_PER_IP = 8;
const ROOM_WAIT_MS = 15 * 60 * 1000;    // stanza in attesa dell'ospite
const ROOM_IDLE_MS = 45 * 60 * 1000;    // nessun messaggio: stanza chiusa
const CODE_ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"; // niente 0/O/1/I/L
const CODE_LEN = 6;                     // 31^6 ~ 887 milioni di codici
// Fino a quattro in una stanza (Luca, 01/01/2027): chi ospita e tre ospiti. Chi crea dice quanti posti vuole ("posti");
// i giochi vecchi non lo dicono e restano in due. Gli ospiti parlano solo con chi ospita, e lui sceglie a chi rispondere ("to").
const OSPITI = ["guest", "guest2", "guest3"];
const ROLES = ["host", ...OSPITI];
const MAX_POSTI = ROLES.length;

const rooms = new Map();      // code -> room
const connPerIp = new Map();  // ip -> count
const attempts = new Map();   // ip -> [timestamps create/join/rejoin]

const now = () => Date.now();
const amici = new Amici((n) => cleanName(n));   // chi e in linea: tutto in memoria, niente su disco
const sha256 = (s) => crypto.createHash("sha256").update(s).digest();
function tokenOk(storedHash, token) {
  if (!storedHash || typeof token !== "string" || token.length < 16) return false;
  return crypto.timingSafeEqual(storedHash, sha256(token));
}
function newCode() {
  for (let i = 0; i < 50; i++) {
    let c = "";
    const b = crypto.randomBytes(CODE_LEN);
    for (let j = 0; j < CODE_LEN; j++) c += CODE_ALPHABET[b[j] % CODE_ALPHABET.length];
    if (!rooms.has(c)) return c;
  }
  return null;
}
const cleanName = (n) => String(n || "Operatore").replace(/[^\p{L}\p{N} _.-]/gu, "").trim().slice(0, 24) || "Operatore";
const cleanPosti = (n) => Math.min(MAX_POSTI, Math.max(2, Math.trunc(Number(n)) || 2));
const postoVuoto = () => ({ conn: null, name: null, tokenHash: null, disconnectedAt: null });
const ruoli = (room) => ROLES.slice(0, room.posti);
// Chi deve sapere che uno e entrato o uscito: gli ospiti dell'host, l'host degli ospiti.
const altri = (room, role) => (role === "host" ? OSPITI.slice(0, room.posti - 1) : ["host"]).map((r) => room.peers[r].conn).filter(Boolean);
const cleanMode = (m) => (m === "coop" || m === "deathmatch" ? m : "coop");

function rateLimited(ip) {
  const t = now();
  const list = (attempts.get(ip) || []).filter((x) => t - x < 60_000);
  list.push(t);
  attempts.set(ip, list);
  return list.length > 12; // max 12 create/join/rejoin al minuto per IP
}

// ---------- WebSocket minimo (RFC 6455, solo cio' che serve) ----------
function acceptKey(key) {
  return crypto.createHash("sha1").update(key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").digest("base64");
}
function frame(opcode, payload) {
  const len = payload.length;
  let head;
  if (len < 126) { head = Buffer.from([0x80 | opcode, len]); }
  else if (len < 65536) { head = Buffer.alloc(4); head[0] = 0x80 | opcode; head[1] = 126; head.writeUInt16BE(len, 2); }
  else { head = Buffer.alloc(10); head[0] = 0x80 | opcode; head[1] = 127; head.writeBigUInt64BE(BigInt(len), 2); }
  return Buffer.concat([head, payload]);
}
class Conn {
  constructor(socket, ip) {
    this.socket = socket; this.ip = ip; this.buf = Buffer.alloc(0);
    this.room = null; this.role = null; this.name = null;
    this.msgWindow = []; this.alive = true; this.frag = null; this.visto = now(); this.amico = null;
    socket.on("data", (d) => this.onData(d));
    socket.on("close", () => this.onClose());
    socket.on("error", () => this.onClose());
  }
  send(obj) { if (this.alive) { try { this.socket.write(frame(0x1, Buffer.from(JSON.stringify(obj)))); } catch {} } }
  error(code, message) { this.send({ t: "error", code, message }); }
  close() { if (this.alive) { try { this.socket.write(frame(0x8, Buffer.alloc(0))); } catch {} this.socket.destroy(); this.onClose(); } }
  onClose() {
    if (!this.alive) return; this.alive = false; amici.via(this);
    connPerIp.set(this.ip, Math.max(0, (connPerIp.get(this.ip) || 1) - 1));
    if (this.room && this.role) {
      const peer = this.room.peers[this.role];
      if (peer && peer.conn === this) {
        peer.conn = null; peer.disconnectedAt = now();
        for (const c of altri(this.room, this.role)) c.send({ t: "peer", role: this.role, connected: false });
      }
    }
  }
  onData(d) {
    this.buf = Buffer.concat([this.buf, d]);
    for (;;) {
      if (this.buf.length < 2) return;
      const fin = (this.buf[0] & 0x80) !== 0;
      const opcode = this.buf[0] & 0x0f;
      const masked = (this.buf[1] & 0x80) !== 0;
      let len = this.buf[1] & 0x7f; let off = 2;
      if (len === 126) { if (this.buf.length < off + 2) return; len = this.buf.readUInt16BE(off); off += 2; }
      else if (len === 127) { if (this.buf.length < off + 8) return; len = Number(this.buf.readBigUInt64BE(off)); off += 8; }
      if (len > MAX_PAYLOAD + 4096) { this.error("too_big", "Messaggio troppo grande"); this.close(); return; }
      let mask = null;
      if (masked) { if (this.buf.length < off + 4) return; mask = this.buf.subarray(off, off + 4); off += 4; }
      if (this.buf.length < off + len) return;
      let payload = Buffer.from(this.buf.subarray(off, off + len));
      this.buf = this.buf.subarray(off + len);
      if (mask) for (let i = 0; i < payload.length; i++) payload[i] ^= mask[i % 4];
      if (opcode === 0x8) { this.close(); return; }
      if (opcode === 0x9) { try { this.socket.write(frame(0xA, payload)); } catch {} continue; }
      if (opcode === 0xA) continue;
      if (opcode === 0x0) { // continuazione
        if (this.frag) { this.frag.parts.push(payload); if (fin) { const full = Buffer.concat(this.frag.parts); const op = this.frag.opcode; this.frag = null; this.onMessage(op, full); } }
        continue;
      }
      if (!fin) { this.frag = { opcode, parts: [payload] }; continue; }
      this.onMessage(opcode, payload);
    }
  }
  onMessage(opcode, payload) {
    // rate limit messaggi di gioco: 40/s a raffica per ogni ospite a cui si risponde, turni = traffico minimo
    const t = now(); this.visto = t;
    this.msgWindow = this.msgWindow.filter((x) => t - x < 1000);
    this.msgWindow.push(t);
    if (this.msgWindow.length > 40 * (this.role === "host" && this.room ? this.room.posti - 1 : 1)) { this.error("rate", "Troppi messaggi, rallenta"); return; }
    let m;
    try { m = JSON.parse(payload.toString("utf8")); } catch { this.error("bad_json", "Messaggio non valido"); return; }
    if (!m || typeof m.t !== "string") { this.error("bad", "Messaggio non valido"); return; }
    if (m.t === "ping") { if (this.room) this.room.lastActivity = t; this.send({ t: "pong" }); return; }
    if (m.t === "create") return this.doCreate(m);
    if (m.t === "join") return this.doJoin(m);
    if (m.t === "rejoin") return this.doRejoin(m);
    if (m.t === "msg") return this.doMsg(m);
    if (m.t === "leave") return this.doLeave();
    if (amici.capisce(m.t)) return void amici.ricevi(this, m).catch(() => this.error("bad", "Messaggio non valido"));
    this.error("unknown", "Tipo messaggio sconosciuto");
  }
  attach(room, role, name) {
    this.room = room; this.role = role; this.name = name;
    room.peers[role].conn = this; room.peers[role].name = name;
    room.peers[role].disconnectedAt = null; room.lastActivity = now();
  }
  doCreate(m) {
    if (this.room) return this.error("already", "Sei gia' in una stanza");
    if (rateLimited(this.ip)) return this.error("rate", "Troppe stanze create, aspetta un minuto");
    if (rooms.size >= MAX_ROOMS) return this.error("full", "Relay pieno, riprova tra poco");
    const code = newCode(); if (!code) return this.error("full", "Relay pieno, riprova tra poco");
    const token = crypto.randomBytes(24).toString("base64url");
    const room = {
      code, mode: cleanMode(m.mode), posti: cleanPosti(m.posti), createdAt: now(), lastActivity: now(),
      peers: Object.fromEntries(ROLES.map((r) => [r, postoVuoto()])),
    };
    room.peers.host.tokenHash = sha256(token);
    rooms.set(code, room);
    this.attach(room, "host", cleanName(m.name));
    this.send({ t: "created", code, token, role: "host", mode: room.mode, posti: room.posti });
  }
  doJoin(m) {
    if (this.room) return this.error("already", "Sei gia' in una stanza");
    if (rateLimited(this.ip)) return this.error("rate", "Troppi tentativi, aspetta un minuto");
    const code = String(m.code || "").toUpperCase().replace(/[^A-Z0-9]/g, "");
    const room = rooms.get(code);
    if (!room) return this.error("no_room", "Codice stanza non trovato o scaduto");
    // Il posto di chi e caduto si puo riprendere: chi ha diritto di entrare a partita iniziata lo decide l'host.
    // Prima i posti mai usati: cosi, finche si puo, chi e caduto ritrova il suo.
    const liberi = OSPITI.slice(0, room.posti - 1).filter((r) => !room.peers[r].conn);
    const role = liberi.find((r) => !room.peers[r].tokenHash) || liberi[0];
    if (!role) return this.error("room_full", `Stanza gia' piena (${room.posti} giocatori)`);
    const token = crypto.randomBytes(24).toString("base64url");
    room.peers[role].tokenHash = sha256(token);
    this.attach(room, role, cleanName(m.name));
    this.send({ t: "joined", code, token, role, mode: room.mode, peer_name: room.peers.host.name });
    if (room.peers.host.conn) room.peers.host.conn.send({ t: "peer", role, name: this.name, connected: true });
  }
  doRejoin(m) {
    if (this.room) return this.error("already", "Sei gia' in una stanza");
    if (rateLimited(this.ip)) return this.error("rate", "Troppi tentativi, aspetta un minuto");
    const code = String(m.code || "").toUpperCase().replace(/[^A-Z0-9]/g, "");
    const room = rooms.get(code);
    if (!room) return this.error("no_room", "Stanza scaduta, ricreate la partita");
    for (const role of ruoli(room)) {
      if (tokenOk(room.peers[role].tokenHash, m.token)) {
        if (room.peers[role].conn) return this.error("already_connected", "Questo posto e' gia' connesso");
        this.attach(room, role, room.peers[role].name || cleanName(m.name));
        const chi = role === "host" ? OSPITI.slice(0, room.posti - 1) : ["host"];
        this.send({ t: "rejoined", code, role, mode: room.mode,
                    peer_name: room.peers[chi[0]].name,
                    peer_connected: chi.some((r) => !!room.peers[r].conn),
                    peers: chi.filter((r) => !!room.peers[r].conn) });
        for (const c of altri(room, role)) c.send({ t: "peer", role, name: this.name, connected: true });
        return;
      }
    }
    this.error("bad_token", "Rientro non riconosciuto, ricreate la partita");
  }
  // Uscita voluta. L'host chiude la stanza per tutti, l'ospite libera il posto.
  doLeave() {
    const room = this.room, role = this.role;
    if (!room) return;
    this.room = null; this.role = null;
    if (room.peers[role].conn !== this) return;
    if (role === "host") {
      rooms.delete(room.code);
      for (const g of altri(room, "host")) { g.room = null; g.role = null; g.send({ t: "closed" }); }
    } else {
      room.peers[role] = postoVuoto();
      room.lastActivity = now();
      room.peers.host.conn?.send({ t: "peer", role, connected: false, left: true });
    }
  }
  doMsg(m) {
    if (!this.room || !this.role) return this.error("no_room", "Non sei in una stanza");
    if (typeof m.data !== "string" || m.data.length > MAX_PAYLOAD) return this.error("too_big", "Messaggio troppo grande");
    this.room.lastActivity = now();
    // Un ospite scrive solo a chi ospita. Chi ospita scrive a uno ("to"), o a tutti se non lo dice.
    const a = this.role !== "host" ? ["host"] : (m.to === undefined ? OSPITI.slice(0, this.room.posti - 1) : ruoli(this.room).filter((r) => r !== "host" && r === m.to));
    const collegati = a.filter((r) => this.room.peers[r].conn);
    // Il ruolo mittente lo mette il relay: il client non puo' spacciarsi per l'altro.
    for (const r of collegati) this.room.peers[r].conn.send({ t: "msg", from: this.role, data: m.data });
    if (!collegati.length) this.send({ t: "peer_offline", role: a[0] || "guest" });
  }
}

// Pulizia stanze scadute
setInterval(() => {
  const t = now();
  for (const [code, room] of rooms) {
    // Una lobby resta aperta finche chi ospita e collegato (il gioco batte un colpo ogni 20 secondi).
    const waiting = ROLES.every((r) => !room.peers[r].conn) && t - room.lastActivity > ROOM_WAIT_MS;
    const idle = t - room.lastActivity > ROOM_IDLE_MS;
    if (waiting || idle) {
      for (const role of ROLES) room.peers[role].conn?.close();
      rooms.delete(code);
    }
  }
  amici.pulisci(t);
  for (const [ip, list] of attempts) if (!list.some((x) => t - x < 60_000)) attempts.delete(ip);
}, 30_000).unref();

const server = http.createServer((req, res) => {
  if (req.url === "/health") {
    res.writeHead(200, { "content-type": "application/json" });
    res.end(JSON.stringify({ ok: true, service: "war-or-death-relay", rooms: rooms.size, posti: MAX_POSTI, friends: amici.quanti() }));
  } else {
    res.writeHead(200, { "content-type": "text/plain; charset=utf-8" });
    res.end("WAR OR DEATH relay: collega il gioco via WebSocket (wss) a questo indirizzo.\n");
  }
});
server.on("upgrade", (req, socket) => {
  const key = req.headers["sec-websocket-key"];
  if (!key) { socket.destroy(); return; }
  const ip = (req.headers["x-forwarded-for"] || socket.remoteAddress || "?").toString().split(",")[0].trim();
  if ((connPerIp.get(ip) || 0) >= MAX_CONN_PER_IP) { socket.destroy(); return; }
  connPerIp.set(ip, (connPerIp.get(ip) || 0) + 1);
  socket.write(
    "HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n" +
    `Sec-WebSocket-Accept: ${acceptKey(key)}\r\n\r\n`);
  socket.setNoDelay(true);
  new Conn(socket, ip);
});
server.listen(PORT, () => console.log(`war-or-death-relay in ascolto su :${PORT}`));
