# WAR OR DEATH - Design di partenza

Fonte: Nicholas, 21/12/2026. Questo documento registra le decisioni; le parti "da decidere" non sono ancora scelte.

## Pilastri

- Tattico a turni, tavolo/diorama leggibile in stile vagamente Demeo, guerra moderna a squadre.
- "Scacchi avanzati": posizione, angoli ciechi, porte, coperture e tecnica contano piu della mira.
- Squadra di 5 operatori con specialita diverse (approvate da Nicholas il 21/12/2026, vedi sotto).
- Modalita iniziali: 1v1 contro CPU, 1v1 due giocatori, coop.
- Mappa media: magazzino con piu porte, uffici, corridoi e angoli ciechi; vasta abbastanza per manovrare, non tanto da perdersi.

## Le 5 specialita (approvate da Nicholas, 21/12/2026)

1. **Assalto** - fucile d'assalto, movimento alto, forte a media distanza. Abilita **Irrruzione**: entra da una porta e spara nello stesso turno senza penalita; prende gli angoli ciechi per primo.
2. **Medico** - SMG, fragile. **Pistola curativa** (richiesta di Nicholas e Luca): spara ai compagni per restituire vita a distanza, oltre a cura/rianima da vicino. Gittata, quantita di vita e limiti d'uso da bilanciare in playtest.
3. **Pesante** - mitragliatrice, corazzato, lento. **Copertura mobile** per chi sta dietro di lui e **Overwatch** su corridoi e porte; debole se aggirato.
4. **Cecchino / Ricognitore** - fucile di precisione, gittata enorme, **Marca** i nemici per tutta la squadra, vista piu lunga; indifeso a distanza ravvicinata.
5. **Genio / Sabotatore** - fucile a pompa, **mine** agli angoli ciechi, **barricate** sulle porte, **fumogeni** sulle linee di vista; vince preparando il terreno.

Alternative in panchina per il futuro: Granatiere, Scout, Capitano.

## Sistemi futuri da decidere

- Potenziamenti degli operatori, carte, oggetti trovabili in mappa.
- Obiettivi oltre l'eliminazione (controllo zone, estrazione, difesa).
- Progressione tra partite e meta-gioco.

## Tecnica

- Godot 4.8, PC-first, scheda grafica integrata: 60 FPS vincolo.
- Obiettivo futuro: pubblicazione Steam. Repo pubblica di lavoro con Luca (decisione Nicholas 21/12/2026: privata dava 404 alle AI della squadra; scrittura solo per i collaboratori invitati).

## Standard visivo Magazzino (Nicholas, 23/12/2026)

Decisione di Nicholas: "la mappa magazzino deve essere di standard visivamente per tutte le altre mappe! La mappa magazzino sara il riferimento visivo per le altre mappe!" Regola 13 in `REGOLE.md`. Vale per ogni mappa nuova e per ogni pass grafico sulle esistenti (Citta distrutta, Cittadina tavola tecnica e le prossime).

Cosa rende il Magazzino il riferimento, e va replicato in chiave propria di ogni mappa (non copiato come soggetto):

- **Materiali vissuti**: texture e sporco impressi nei materiali (mattoni, asfalto crepato con pozzanghere, cemento con giunti e linee consumate, legno, lamiera), variazione di tono da pezzo a pezzo, colature e scurimento alla base dei muri. Niente plastico, niente forme semplici generiche, niente sticker fuori stile.
- **Modelli riconoscibili e distanziati**: ogni oggetto si capisce a colpo d'occhio (container, muletto, scaffali, server, veicoli) e ha aria intorno; la densita non e vita: prima leggibilita della scena e delle coperture, poi riempimento.
- **Luci calde contro fredde, ombre lunghe**: notte blu fredda di fondo, lampade calde ambra nei punti vissuti, accenti freddi (uffici, server) e segnali colorati puntuali (allarme, uscite). Contrasto vero, HUD e caselle sempre leggibili.
- **Dettagli vissuti**: scritte e cartelli ai muri (DEPOSITO 7, CARICO, uscite, divieti), frecce e segni a terra, macchie d'olio, segni di gomme, cartoni, carte sparse, cavi. A terra non brilla niente che non sia una trappola o una cosa da prendere.
- **Atmosfera**: polvere/fumo/fuoco/spie dove hanno senso, senza coprire il gioco; si puo spegnere (Impostazioni > Atmosfera) senza perdere i dettagli fissi.
- **Interni esplorabili e leggibili**: tetti parziali/rotti e aperture che lasciano vedere dentro, arredi bassi o contro le pareti che non fingono coperture; porte, brecce e coperture si leggono subito.
- **Prestazioni**: PC con grafica integrata, 60 FPS vincolo. Decorazioni istanziate (MultiMesh raggruppate per materiale, poche draw call), luci con ombre contate, nebbia di guerra rispettata da ogni materiale nuovo.
- **Verifica**: screenshot di confronto col Magazzino allo stesso zoom, guardati davvero, prima di dichiarare una mappa allo standard; giudizio finale nel playtest di Nicholas e Luca (MANUAL TEST REQUIRED). Solo grafica: regole, caselle, coperture e simmetria non cambiano per un pass visivo.
