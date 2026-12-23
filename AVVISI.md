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

## 22/12/2026 - per Nicholas - da Luca (con Claude)
Mine, barricate e guardia erano tra le abilita pensate per Genio e Pesante: ora sono di tutti, tienine conto quando si scelgono le abilita.
I due punti che avevi lasciato per la partita (gesti del computer, riga in `VERSIONI.md`) sono fatti.

## 23/12/2026 - per Kael (selezione mappa) - da Nicholas (con Claude)
Su `main` ci sono i danni che restano nel Magazzino (nelle note della v0.25).
Se vuoi i danni anche nella Cittadina: basta creare `Danni` e chiamare `prepara(mappa)` come fa `effetti/ambiente.gd`. Trova da solo i muri di `walls` e gli oggetti presi da `mappe/modelli/`.
Dalla v0.26 i pezzi hanno la fisica (`effetti/rottami.gd`): dopo `prepara` collega anche `danni.rottami.gente` come in `ambiente.gd`. `VERSIONI.md` e `carte.gd` sono liberi. I suoni di pezzi e materiali li ha chiesti Nicholas e ci sono dalla v0.28 (`audio/suoni_materiali.gd`): funzionano da soli dove c'e `Danni`. I tuoi campioni non sono cambiati; se un volume stona con i tuoi, correggilo pure.

## 23/12/2026 - per Luca - da Nicholas (con Claude)
Nel Magazzino i colpi ora lasciano il segno: fori nei muri e casse di legno che si sfondano. Per ora e **solo grafica**: una cassa sfondata copre come prima.
Nicholas ti chiede: **una cassa sfondata deve smettere di fare da copertura?**
- **No, resta cosi**: le coperture sono sicure per tutta la partita.
- **Si**: chi sta dietro deve spostarsi, e sparare alla copertura diventa una tattica. Se scegli questa, servono anche: quanti colpi regge una cassa, se si puo mirare alla cassa senza un nemico dietro, e se la casella diventa attraversabile.
Provalo in un paio di partite e rispondi con "la 11 si" o "la 11 no" (voce 11 di `SOSPESI.md`). Finche non decidete insieme, non si cambia niente.

## 23/12/2026 - per Luca - da Nicholas (con Claude)
Le illustrazioni che avevi chiesto per **claymore, filo a strappo, molotov e barricata** sono nel gioco dalla v0.25. La voce 10 di `SOSPESI.md` e chiusa.
