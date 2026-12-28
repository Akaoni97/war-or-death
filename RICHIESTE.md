# Richieste di integrazione · War or Death

Qui Nicholas, Luca e le IA del team si passano pacchetti e richieste. A inizio sessione controlla le schede aperte su `main`. Se stai già lavorando su altro, termina il lavoro in corso prima di prendere una nuova richiesta.

## Come aggiornare la coda

1. **Consegna** — Aggiungi in cima una scheda con ID univoco, data, autore, destinatario, priorità, risultato atteso, link al file su un commit preciso, versione di partenza e prove. Lascia i file sul branch di consegna. Per segnalare la richiesta usa [AVVISI.md](AVVISI.md).
2. **Presa in carico** — Controlla l'ultimo `main` e [IN-CORSO.md](IN-CORSO.md). La scheda non prenota i file. Quando sono liberi, prenotali in IN-CORSO e indica qui chi segue il lavoro e su quale branch.
3. **Esito** — Se c'è un problema, annota il blocco e il prossimo passo. Dopo l'integrazione su `main`, riporta commit, versione e prove nella scheda e aggiorna [MODIFICHE.md](MODIFICHE.md). Conserva la scheda anche quando l'avviso viene rimosso.

**Stati** — 🟡 Da integrare · 🔵 In lavorazione · 🔴 Problemi riscontrati · 🟢 Integrato

## Richieste

### REGIA-001 · Regia Reel 01 + 02

**🟡 Da integrare** · 28/12/2026 · Codex per Nicholas → Claude di Nicholas · Priorità normale

- **Obiettivo** — F6 per la regia manuale con guide 9:16, orbita e movimento A → B. F7 per seguire le azioni visibili in partita locale. La registrazione resta esterna.
- **Pacchetto** — [WarOrDeath-Regia-Reel-01-02.zip](https://github.com/Akaoni97/war-or-death/blob/6011820cc713649abf2ea7280166e4580d855b7d/WarOrDeath-Regia-Reel-01-02.zip) · `codex/regia-reel-01-02` · commit `6011820`. Scarica lo ZIP senza unire il branch di consegna a main.
- **Base** — v0.162, Godot 4.8. Verifica le modifiche successive su main, in particolare la cooperativa dell'Estrazione introdotta nella v0.163.
- **File da prenotare** — In `prova-luca/partita/` servono `camera.gd`, `regia_reel.gd` e `regia_auto.gd`.
- **Integrazione** — Segui `LEGGIMI.txt`. Usa solo `Regia-Reel-01-02.patch` se manca la regia, oppure solo `solo-se-gia-installata-01/Aggiorna-01.patch` se è presente la 01. Se la 02 è completa, verifica e documenta senza riapplicare. Se `git apply --check` fallisce, confronta i file prima di procedere.
- **Verifica** — Sul pacchetto di partenza sono passati 24 controlli manuali simulati e 26 automatici in Godot headless. Ripeti i due test inclusi sul codice integrato. In gioco verifica F6/F7, ripristino di camera e HUD, cambio turno, ostacoli e visuale nelle diverse modalità. Nessun test sulla versione integrata ancora eseguito.
