# WAR OR DEATH — relay online senza port forwarding

Server relay delle stanze online: Nicholas e Luca si collegano entrambi
**in uscita** via WebSocket (`wss://`), quindi niente UPnP, port
forwarding, IP pubblico o problemi CGNAT. L'host resta autoritativo:
l'ospite manda intenti, l'host valida turno/operatore/carte e rimanda
esiti. Il relay inoltra solo buste opache (max 64 KB) e marca lui il
ruolo mittente, non falsificabile.

- Codice stanza breve: **6 caratteri** (niente 0/O/1/I/L).
- Da 2 a 4 giocatori per stanza (chi crea dice `posti`, senza vale 2); gli ospiti parlano
  solo con chi ospita, che puo rispondere a uno (`to`) o a tutti. Token di rientro hashato SHA-256 sul
  relay (mai in chiaro), rate limit, stanze scadute pulite da sole.
- Zero dipendenze: Node >= 18, `PORT` da ambiente, `GET /health`.
- Prova locale due e quattro client: `node prova_relay.mjs` (24 controlli).

## Amici (v0.136)

`amici.mjs`: chi e in linea e in che stanza sta. Tutto in memoria, niente account.

- Ogni gioco ha un segreto suo; il codice amico (8 caratteri) si ricava da li con
  PBKDF2, quindi nessuno puo prendere il codice di un altro.
- Si vedono solo due che si hanno in lista a vicenda. Il codice della stanza arriva
  solo agli amici, e solo finche c'e posto.
- `leave`: l'ospite libera il posto, chi ospita chiude la stanza per tutti.
- Prova: `node prova_amici.mjs`. Se `/health` mostra `friends`, il server e aggiornato.

## Stato: attivo su Render dal 25/12/2026

Nel gioco `RELAY_URL` (in `prova-luca/online/rete.gd`) punta gia al server
di Nicholas. Qui sotto, come e stato attivato.

## Attivazione consigliata: Render gratis (0 euro)

1. Nicholas crea account su Render (si puo entrare con GitHub).
2. **New → Web Service**, collega il repo `Akaoni97/war-or-death`.
3. **Root Directory**: `relay` · **Runtime**: Docker · **Instance
   Type**: Free. Il `Dockerfile` qui dentro fa tutto; Render passa
   `PORT` da solo. Health check path: `/health`.
4. Deploy. Render assegna un URL tipo
   `https://war-or-death-relay.onrender.com`.
5. Nel gioco, in `prova-luca/online/rete.gd`, valorizza:
   `const RELAY_URL := "wss://war-or-death-relay.onrender.com"`
   (stesso nome, `wss://` al posto di `https://`), poi push su `main`:
   il launcher pubblica la build da solo.
6. Prova vera Nicholas/Luca da due case: chi crea manda il codice di
   6 caratteri (il pulsante COPIA copia anche il codice diretto di
   riserva: il gioco prova prima ENet diretto per 4 secondi, poi passa
   da solo al relay).

Note Render Free: il servizio si addormenta dopo ~15 minuti senza
traffico e si risveglia in circa 1 minuto: la prima stanza della
serata puo metterci un po', poi va. Se da fastidio, alternative:
Fly.io (~2,19 $/mese, sempre acceso, `fly.toml` pronto) o un VPS.

## In locale

```sh
PORT=8787 node server.mjs      # avvia il relay
node prova_relay.mjs           # prova due client (porta sua, 18787)
curl localhost:8787/health     # {"ok":true,...}
```

Per provare il gioco contro un relay locale, nelle prove si imposta
`rete.relay_url = "ws://127.0.0.1:8787"` (vedi
`prova-luca/tests/prova_relay.gd`).
