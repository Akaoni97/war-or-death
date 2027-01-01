// Prova locale: due client, poi quattro, via relay (host+ospite), codice, intenti,
// ruolo non falsificabile, stanza piena, codice sbagliato, rientro token.
import { spawn } from "node:child_process";

const PORT = 18787;
const srv = spawn(process.execPath, ["server.mjs"], {
  cwd: new URL(".", import.meta.url).pathname,
  env: { ...process.env, PORT: String(PORT) }, stdio: "pipe",
});
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
await sleep(400);

function client() {
  const ws = new WebSocket(`ws://127.0.0.1:${PORT}`);
  const queue = []; const waiters = [];
  ws.onmessage = (e) => {
    const m = JSON.parse(e.data);
    const i = waiters.findIndex((w) => w.pred(m));
    if (i >= 0) { const [w] = waiters.splice(i, 1); w.resolve(m); } else queue.push(m);
  };
  return {
    ws,
    ready: new Promise((r) => (ws.onopen = r)),
    send: (o) => ws.send(JSON.stringify(o)),
    wait(pred, ms = 3000) {
      const i = queue.findIndex(pred);
      if (i >= 0) return Promise.resolve(queue.splice(i, 1)[0]);
      return new Promise((resolve, reject) => {
        const w = { pred, resolve }; waiters.push(w);
        setTimeout(() => reject(new Error("timeout attesa messaggio")), ms);
      });
    },
    close: () => ws.close(),
  };
}
let ok = 0;
const check = (name, cond) => { console.log((cond ? "OK  " : "FAIL") + " " + name); if (cond) ok++; else process.exitCode = 1; };

const host = client(); await host.ready;
host.send({ t: "create", name: "Nicholas", mode: "coop" });
const created = await host.wait((m) => m.t === "created");
check("codice breve 6 caratteri", /^[A-Z0-9]{6}$/.test(created.code));
check("token rientro presente", typeof created.token === "string" && created.token.length >= 24);

const guest = client(); await guest.ready;
guest.send({ t: "join", code: created.code.toLowerCase(), name: "Luca" });
const joined = await guest.wait((m) => m.t === "joined");
check("ospite entrato, vede host", joined.peer_name === "Nicholas" && joined.mode === "coop");
const peerEv = await host.wait((m) => m.t === "peer" && m.connected);
check("host avvisato ospite connesso", peerEv.name === "Luca");

// Intento ospite -> host (host autoritativo valida nel gioco)
guest.send({ t: "msg", data: JSON.stringify({ intento: "muovi", unita: 2, a: [5, 7] }) });
const intent = await host.wait((m) => m.t === "msg");
check("intento ospite inoltrato con from=guest", intent.from === "guest" && JSON.parse(intent.data).intento === "muovi");
// Esito host -> ospite; ospite prova a spacciarsi host: relay corregge
host.send({ t: "msg", data: JSON.stringify({ esito: "ok", seq: 1 }) });
const ev = await guest.wait((m) => m.t === "msg");
check("esito host inoltrato con from=host", ev.from === "host");
guest.send({ t: "msg", from: "host", data: "falso" });
const spoof = await host.wait((m) => m.t === "msg" && m.data === "falso");
check("ruolo non falsificabile", spoof.from === "guest");

// Terzo giocatore rifiutato, codice sbagliato rifiutato
const third = client(); await third.ready;
third.send({ t: "join", code: created.code, name: "Intruso" });
check("terzo rifiutato stanza piena", (await third.wait((m) => m.t === "error")).code === "room_full");
third.send({ t: "join", code: "ZZZZZZ", name: "Intruso" });
check("codice sbagliato rifiutato", (await third.wait((m) => m.t === "error")).code === "no_room");
third.close();

// Disconnessione ospite + rientro con token
guest.close();
check("host avvisato disconnessione", (await host.wait((m) => m.t === "peer" && !m.connected)).role === "guest");
const guest2 = client(); await guest2.ready;
guest2.send({ t: "rejoin", code: created.code, token: "token-sbagliato-lungo-abbastanza" });
check("token sbagliato rifiutato", (await guest2.wait((m) => m.t === "error")).code === "bad_token");
guest2.send({ t: "rejoin", code: created.code, token: joined.token });
const rejoined = await guest2.wait((m) => m.t === "rejoined");
check("rientro con token stesso ruolo", rejoined.role === "guest" && rejoined.peer_connected === true);
guest2.send({ t: "msg", data: "sono tornato" });
check("messaggi dopo rientro", (await host.wait((m) => m.t === "msg" && m.data === "sono tornato")).from === "guest");

// In quattro: tre ospiti, ognuno al suo posto, e chi ospita sceglie a chi parlare
const h4 = client(); await h4.ready; h4.send({ t: "create", name: "Anna", mode: "deathmatch", posti: 4 });
const c4 = await h4.wait((m) => m.t === "created"); check("stanza da quattro", c4.posti === 4);
const g4 = []; const j4 = [];
for (const n of ["Bruno", "Carla", "Dario"]) { const c = client(); await c.ready; c.send({ t: "join", code: c4.code, name: n }); j4.push(await c.wait((m) => m.t === "joined")); g4.push(c); await h4.wait((m) => m.t === "peer" && m.connected && m.name === n); }
check("tre posti diversi", j4.map((j) => j.role).join() === "guest,guest2,guest3");
const quinto = client(); await quinto.ready; quinto.send({ t: "join", code: c4.code, name: "Quinto" });
check("il quinto resta fuori", (await quinto.wait((m) => m.t === "error")).code === "room_full"); quinto.close();
h4.send({ t: "msg", data: "a tutti" }); check("senza destinatario va a tutti e tre", (await Promise.all(g4.map((c) => c.wait((m) => m.data === "a tutti")))).every((m) => m.from === "host"));
h4.send({ t: "msg", to: "guest2", data: "solo a Carla" }); check("con destinatario arriva a lui", (await g4[1].wait((m) => m.data === "solo a Carla")).from === "host");
check("e a nessun altro", (await Promise.allSettled([g4[0], g4[2]].map((c) => c.wait((m) => m.data === "solo a Carla", 300)))).every((r) => r.status === "rejected"));
g4[2].send({ t: "msg", to: "guest", data: "ciao" }); check("un ospite parla solo a chi ospita", (await h4.wait((m) => m.data === "ciao")).from === "guest3" && (await Promise.allSettled([g4[0].wait((m) => m.data === "ciao", 300)]))[0].status === "rejected");
g4[1].close(); check("si sa chi e caduto", (await h4.wait((m) => m.t === "peer" && !m.connected)).role === "guest2");
const torna = client(); await torna.ready; torna.send({ t: "rejoin", code: c4.code, token: j4[1].token }); check("e rientra al suo posto", (await torna.wait((m) => m.t === "rejoined")).role === "guest2");
h4.send({ t: "leave" }); check("chiusa per tutti", (await Promise.all([g4[0], torna, g4[2]].map((c) => c.wait((m) => m.t === "closed")))).length === 3);
for (const c of [h4, g4[0], g4[2], torna]) c.close();

// Health
const health = await (await fetch(`http://127.0.0.1:${PORT}/health`)).json();
check("health ok stanze=1", health.ok === true && health.rooms === 1 && health.posti === 4);

host.close(); guest2.close(); srv.kill();
console.log(`PROVA RELAY: ${ok}/24 OK`);
if (ok !== 24) process.exitCode = 1;
