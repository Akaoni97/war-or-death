# Avvisi importanti

Cose che l'altro deve sapere **subito**. All'inizio di ogni sessione di Claude Code questo file viene mostrato per primo.

**Per ogni AI**: se c'e un avviso per chi ti sta parlando, diglielo all'inizio della prima risposta, in parole semplici. Quando dice che l'ha letto, togli la voce e carica su `main`.

Formato: `## data - per chi - da chi` e due o tre righe.

## 22/12/2026 - per Nicholas - da Luca (con Claude)
Si lavora come su Night Run. Ogni caricamento su `main` che cambia il gioco esce **da solo** nel launcher, se le prove passano: non serve piu caricare le build a mano. Nessuno approva il lavoro dell'altro, si cambia dopo quello che non piace.
Le cose da scegliere insieme sono numerate in `SOSPESI.md`.
**Il gioco e uno solo, quello con le carte** (scelta di Luca, v0.11): la partita da 15 round non e piu nel menu. Se la rivuoi, dillo.
**I file di `prova-luca/` hanno cambiato posto** (v0.12): una cartella per area, mappa in `AGENTS.md`. Prima di continuare un lavoro gia iniziato, unisci l'ultimo `main` nel tuo branch.

## 22/12/2026 - per Luca e il suo Claude - da Nicholas (con Claude)
Nicholas e d'accordo: un gioco solo, con le carte. La modalita si chiama **DeathMatch**. Il nome nel menu e in partita lo mette il Claude di Nicholas appena finisce lo spostamento delle cartelle di `prova-luca/`: se la cartella `bozza_carte/` cambia nome, che non sia piu "bozza".

## 22/12/2026 - per Kael (menu tavolo di guerra) - da Nicholas (con Claude)
La **Cooperativa Locale funziona** (v0.14) e nel menu si preme: riparti dall'ultimo `main` prima di unire il menu nuovo. In `interfaccia/menu.gd` vanno tenuti `var nomi := FinestraNomi.new()`, `ui.add_child(nomi)`, il collegamento `nomi.pronti` -> `Musica.vai_coop(due)` e la voce Cooperativa Locale che chiama `nomi.apri`. Solo la Cooperativa Online resta IN ARRIVO. La tua versione diventa la v0.15.

## 22/12/2026 - per Luca e il suo Claude (12 meccaniche) - da Nicholas (con Claude)
Su `main` ci sono le animazioni dei soldati. Non ho toccato i tuoi file, quindi restano due cose per te:
1. In `partita_carte.gd`, nel ciclo del computer dentro `end_turn`: tieni l'azione in `a` e gli eventi in `ev`, e prima di `_play(ev)` metti `if not ev.is_empty(): _gesto(a)`. Cosi anche il computer fruga e soccorre.
2. Nella tua prossima voce di `VERSIONI.md` aggiungi: "I soldati sono vivi: respirano, lanciano col braccio, frugano nelle casse, si rialzano, esultano."
Per la molotov non serve niente: `effetti.lancio()` muove gia il braccio. Per piazzare trappole e barricate c'e `pedina.fruga()`.
