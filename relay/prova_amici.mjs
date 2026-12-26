// Prova locale degli amici e della lobby: richiesta, accettazione, chi e in linea, stanza aperta, chiamata, uscita.
import { spawn } from "node:child_process";
const PORT = 18791;
const srv = spawn(process.execPath, ["server.mjs"], { cwd: new URL(".", import.meta.url).pathname, env: { ...process.env, PORT: String(PORT) }, stdio: "pipe" });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
await sleep(400);
let ok = 0, tot = 0;
const check = (n, c) => { tot++; console.log((c ? "OK  " : "FAIL") + " " + n); if (c) ok++; else process.exitCode = 1; };
async function client() {
  const ws = new WebSocket(`ws://127.0.0.1:${PORT}`); const coda = [];
  ws.onmessage = (e) => coda.push(JSON.parse(e.data));
  await new Promise((r) => (ws.onopen = r));
  return { ws, coda, send: (o) => ws.send(JSON.stringify(o)), close: () => ws.close(),
    async wait(pred, ms = 2500) { for (const fine = Date.now() + ms; Date.now() < fine; await sleep(10)) { const i = coda.findIndex(pred); if (i >= 0) return coda.splice(i, 1)[0]; } return {}; } };
}
const S = (x) => x.repeat(32);
const a = await client(), b = await client(), c = await client();
a.send({ t: "status", state: "menu" }); check("prima ci si presenta", (await a.wait((m) => m.t === "error")).code === "friends_off");
a.send({ t: "friends_on", secret: "corto", name: "A" }); check("segreto corto rifiutato", (await a.wait((m) => m.t === "error")).code === "bad_secret");
a.send({ t: "friends_on", secret: S("a"), name: "Nicholas", list: [] }); const ca = (await a.wait((m) => m.t === "friends_on")).code;
b.send({ t: "friends_on", secret: S("b"), name: "Luca", list: [] }); const cb = (await b.wait((m) => m.t === "friends_on")).code;
c.send({ t: "friends_on", secret: S("c"), name: "Terzo", list: [ca] }); const cc = (await c.wait((m) => m.t === "friends_on")).code;
check("codici di 8, diversi", ca?.length === 8 && cb?.length === 8 && ca !== cb);
check("richiesta del terzo ad A", (await a.wait((m) => m.t === "friend_ask")).code === cc);
a.send({ t: "friends", list: [cb.toLowerCase()] }); const ask = await b.wait((m) => m.t === "friend_ask");
check("richiesta arriva col nome", ask.code === ca && ask.name === "Nicholas");
check("prima di accettare non si vede niente", !(await a.wait((m) => m.t === "friend", 200)).code);
b.send({ t: "friends", list: [ca] });
check("accettata: si vedono tutti e due", (await a.wait((m) => m.t === "friend")).code === cb && (await b.wait((m) => m.t === "friend")).code === ca);
a.send({ t: "status", state: "stanza", room: "ABC234", open: true, game: "zombie" });
const s = await b.wait((m) => m.t === "friend"); check("l'amico vede la stanza aperta", s.room === "ABC234" && s.game === "zombie" && s.state === "stanza");
check("chi non e amico non la vede", !(await c.wait((m) => m.t === "friend", 200)).code);
a.send({ t: "invite", to: cb }); const inv = await b.wait((m) => m.t === "invite"); check("la chiamata arriva", inv.room === "ABC234" && inv.from === ca);
check("chi chiama lo sa", (await a.wait((m) => m.t === "invite_ok")).to === cb);
c.send({ t: "invite", to: ca }); check("chi non e amico non chiama", (await c.wait((m) => m.t === "invite_no")).to === ca);
a.send({ t: "status", state: "stanza", room: "ABC234", open: false, game: "zombie" }); check("stanza piena: il codice non gira", (await b.wait((m) => m.t === "friend")).room === "");
b.send({ t: "friends", list: [] }); check("tolto dalla lista: sparisce", (await a.wait((m) => m.t === "friend")).online === false);
b.send({ t: "friends", list: [ca] }); await a.wait((m) => m.t === "friend"); b.close();
check("chi chiude il gioco va via", (await a.wait((m) => m.t === "friend" && !m.online)).code === cb);
const a2 = await client(); a2.send({ t: "friends_on", secret: S("a"), name: "Nicholas", list: [cb] });
check("stesso segreto, stesso codice", (await a2.wait((m) => m.t === "friends_on")).code === ca);
check("il gioco vecchio viene staccato", (await a.wait((m) => m.t === "error")).code === "elsewhere");
// Lobby: chi esce libera il posto, chi ospita chiude per tutti.
const h = await client(), g = await client(), g2 = await client();
h.send({ t: "create", name: "Nicholas", mode: "coop" }); const st = await h.wait((m) => m.t === "created");
g.send({ t: "join", code: st.code, name: "Luca" }); await g.wait((m) => m.t === "joined"); await h.wait((m) => m.t === "peer" && m.connected);
g.send({ t: "leave" }); check("uscita voluta segnalata", (await h.wait((m) => m.t === "peer" && !m.connected)).left === true);
g2.send({ t: "join", code: st.code, name: "Altro" }); check("il posto si libera", (await g2.wait((m) => m.t === "joined")).role === "guest");
h.send({ t: "leave" }); check("stanza chiusa per tutti", (await g2.wait((m) => m.t === "closed")).t === "closed");
g.send({ t: "join", code: st.code, name: "Luca" }); check("e il codice non vale piu", (await g.wait((m) => m.t === "error")).code === "no_room");
srv.kill(); console.log(`PROVA AMICI: ${ok}/${tot} OK`); process.exit();
