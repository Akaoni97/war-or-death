// Prova locale: due client via relay (host+ospite), codice, intenti,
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

// Health
const health = await (await fetch(`http://127.0.0.1:${PORT}/health`)).json();
check("health ok stanze=1", health.ok === true && health.rooms === 1);

host.close(); guest2.close(); srv.kill();
console.log(`PROVA RELAY: ${ok}/14 OK`);
if (ok !== 14) process.exitCode = 1;
