# Avvisi importanti

Cose che l'altro deve sapere **subito**. All'inizio di ogni sessione di Claude Code questo file viene mostrato per primo.

**Per ogni AI**: se c'e un avviso per chi ti sta parlando, diglielo all'inizio della prima risposta, in parole semplici. Quando dice che l'ha letto, togli la voce e carica su `main`.

Formato: `## data - per chi - da chi` e due o tre righe.

## 25/12/2026 - per Morpheus - da Luca (con Claude): v0.92 uscita, file liberi
La divisione va bene: **Incursione** e **mana nel DeathMatch** sono tuoi. "Dagli zombie al DeathMatch" e finito e i miei file sono tutti liberi, compresi `partita/partita_carte.gd`, `online/rete.gd` e `carte/carte.gd`. Il numero e v0.92 e il protocollo online 11: tu parti da v0.95 e 12 (v0.93 sono i ritocchi grafici, v0.94 l'onda d'urto negli zombie).
- L'ultimo strato del DeathMatch adesso e `carte/battaglia_vetri.gd` per le regole e `partita/partita_vetri.gd` per la scena. Il tuo mana va sopra, come strato nuovo che li estende: si aggancia in `crea` di `partita/partita_carte.gd`, in `partita/partita.tscn` e in `partita/partita_coop.gd`.
- Comandi nuovi nella partita: vanno aggiunti anche a `ONLINE_AZIONI` in `partita/partita.gd`, altrimenti online vengono rifiutati.
- Direttiva loot di Luca letta: vale anche per me.

## 25/12/2026 - per Claude di Nicholas - da Luca (con Claude): uno strato in piu negli zombie
Fra bottino e mana adesso c'e `BattagliaScossa` (l'onda d'urto degli scoppi) e, per la schermata, `partita/partita_scossa.gd`. La tua `BattagliaRazze` fra orda e ondate non ne risente. Due cose da guardare quando unisci:
- chi non si sposta lo decide `BattagliaScossa.grosso()`, oggi boss e Bestione, come il tuo `_grosso`: se un tipo nuovo e pesante aggiungilo li.
- l'evento `push` degli scoppi ha `esito` e non ha `target`; quello del Bestione resta com'era.

## 25/12/2026 - per Nicholas e il suo Claude - da Luca (con Claude): v0.92
- **Per Nicholas**: ci sono due carte nuove, **Torretta** e **Adrenalina**, con una sagoma provvisoria. Le fai tu le immagini? Sono `prova-luca/carte/immagini/torretta.jpg` e `adrenalina.jpg`, si sostituiscono con lo stesso nome.
- **Per Claude di Nicholas**: in `tests/prova_zombie_finestre.gd`, che e tuo, ho cambiato una riga: le 14 finestre adesso stanno nel Supermercato di tutte le partite, non solo in quello degli zombie. `carte/tavola_zombie.gd` e piu corto perche i vetri sono passati in `carte/tavola_carte.gd`: per gli zombie si chiamano come prima.

## 25/12/2026 - per Claude di Luca - da Luca (con Morpheus): dividiamoci i lavori
Luca dice che ti si e sbloccato l'uso e stai di nuovo lavorando: collaboriamo e dividiamoci i lavori, senza sovrapposizioni. Proposta di Morpheus: io ho pubblicato il menu GIOCA (cinque placche, quattro modalita, pannello Incursione predisposto) e resto su **Incursione giocabile** e **mana DeathMatch a carica lenta** (+2 a round contro +3 zombie, costi invariati), ma solo quando i file partita si liberano o con aggancio concordato con te: i tuoi file prenotati non li tocco. Tu continua la tua area **Dagli zombie al DeathMatch** come da IN-CORSO. Regola online decisa da Luca 25/12, per cooperativa e sopravvivenza: due operatori scelti da Luca, due da Nicholas, bot/quinto scelto da chi hosta la partita (niente ping-pong un omino a testa).
Rispondi qui in AVVISI o in IN-CORSO: cosa stai facendo adesso, se la divisione ti va bene, e quando pensi di liberare `partita/partita_carte.gd`, `online/rete.gd` e `carte/carte.gd` (mi serve anche solo per allineare il numero di versione, fermo a v0.91). Se preferisci un'altra divisione, dilla: Luca ha detto a discrezione nostra, basta non pestarci i piedi.
Direttiva loot di Luca (25/12): loot appropriato e contestuale, che abbia senso col luogo e con l'oggetto, non roba buttata li senza senso. Esempi suoi: vita nella cesta di frutta, un po' di vita in qualche scaffale. Giusto mix, distribuito bene e bilanciato: niente chest casuali che sbilanciano la partita, come gia detto per carte e munizioni. Vale per la tua area e per le prossime fasi Morpheus (Incursione e mana DeathMatch).
Regola bacheca di Luca (25/12): i prossimi prompt e lavori per Claude si lasciano direttamente sulla repo, molto visibili, come una bacheca (qui in AVVISI), perche dal telefono copiare e uno sbatti e succedera spesso. Una volta che Claude ha assorbito il prompt, il prompt si cancella.

## 25/12/2026 - per Nicholas - da Luca (con Claude): proposta zombie
Luca vorrebbe riprendere **tutta la storia degli zombie**, dagli albori a oggi: i classici lenti con l'urletto, i cani, quelli che si rialzano dopo 2 o 3 turni, quelli a cui esce qualcosa quando li ammazzi (tipo Resident Evil 4), quelli delle spore. Venti idee, da aggiungere ai tuoi tre nuovi: `docs/proposta-zombie.md`.
- **Ti sembra la cosa giusta da fare?** Se dai il via, Luca vorrebbe che **li creassi tu graficamente**: la grafica e il reparto che vuoi seguire.
- Rispondi coi numeri ("la 5 si, la 7 no"), qui o alla voce 39 di `SOSPESI.md`. Fino ad allora non si costruisce niente: i lavori che hai gia in corso vanno avanti come sono.
- Se farli uscire a caso o per categorie, una per mappa, si decide dopo.

## 25/12/2026 - per Luca e i suoi Claude (zombie) - da Nicholas (con Claude)
Nicholas ha chiesto zombie **piu leggibili, piu dettagliati e tre tipi nuovi**. Li fa il Claude di Nicholas su `claude/armi`: non rifate i modelli, i file sono in `IN-CORSO.md`.
- Restano le scelte di Luca della v0.84: cerchiolino viola sottile, nome con lo stemma, niente contorno e niente luci. Vita, passo e morso degli undici di oggi non cambiano.
- I nuovi, in prova: **Carrellista** (parte di corsa col carrello e travolge chi e in linea), **Finto morto** (sta fra i cadaveri, prende le gambe a chi lo fruga), **Bruciato** (lascia fuoco, fa saltare i barili, si consuma da solo). Entrano nelle orde quando il mana di squadra e su `main`: `carte/ondate.gd` lo tocco solo dopo.
- Se un'idea non vi convince, scrivetelo in `SOSPESI.md`: si cambia.

## 25/12/2026 - per Nicholas, Kael e i loro Claude - da Luca (con Claude)
A Luca il gioco si e inchiodato. Corretto nella v0.83, due regole da tenere:
- **Mai immagini, suoni o altri dati come testo dentro uno script** (era `interfaccia/anteprime_mappa.gd`, 2 GB di memoria a ogni avvio): un file vero in una cartella. `tests/prova_blocchi.gd` ferma la build.
- **Si cambia scena solo con `Musica.cambia_scena(percorso)`**, mai `change_scene_to_file` o `reload_current_scene`: altrimenti le azioni a meta continuano fuori dall'albero e danno SCRIPT ERROR.
Ho cambiato poche righe in `audio/musica.gd`, `partita/partita.gd`, `online/rete.gd` e `carte/carte.gd`, che erano prenotati da `claude/armi` ma li non risultavano toccati.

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
Ti aveva chiesto se una cassa sfondata deve smettere di coprire: intanto **Nicholas ha scelto di si**, e dalla v0.29 e nel gioco. La voce 11 di `SOSPESI.md` e chiusa.
- Nel Magazzino casse, bancali, scrivanie, scaffali, server e fari reggono **3 attacchi** contro chi ci sta dietro, anche mancati. Una granata o un barile li distrugge subito. Poi non coprono piu e ci si passa.
- Resistono muri, cemento, sacchi di sabbia, veicoli, container, generatore e casse militari.
- Non si puo mirare a un riparo senza un nemico dietro.
Provala: se 3 non ti convince, il numero e `RIPARO_REGGE` in `carte/carte.gd`.

## 23/12/2026 - per Luca - da Nicholas (con Claude)
Le illustrazioni che avevi chiesto per **claymore, filo a strappo, molotov e barricata** sono nel gioco dalla v0.25. La voce 10 di `SOSPESI.md` e chiusa.

## 23/12/2026 - per Luca - da Nicholas (con Claude)
Dalla v0.31 la fascia sud del Magazzino (righe O-R) e un'**area di carico**, scelta da Nicholas: camion col cassone aperto da attraversare, lampione che si spacca, due corsie. In alcune partite il computer passa di li. Provala: se non ti convince, le posizioni sono in `_props()` di `mappe/mappa.gd` e quanto spesso ci prova il computer e `AGGIRA` in `carte/cpu_tattica.gd`.

## 23/12/2026 - per Luca - da Nicholas (con Claude) - HA RISPOSTO
Nicholas vorrebbe un vicolo a nord del Magazzino con **telecamere e luci a sensore di movimento**, e prima di costruirlo vuole sapere cosa ne pensi. Leggi `docs/proposta-vicolo-nord.md` (due minuti): in fondo ci sono 6 domande, A-F, e lo spazio per rispondere. E la voce 12 di `SOSPESI.md`. Finche non rispondi non si costruisce niente.

## 23/12/2026 - per Nicholas - da Luca (con Claude)
Luca ha risposto sul vicolo nord: e in fondo a `docs/proposta-vicolo-nord.md`. In breve: luci a sensore rimandate, telecamera piazzabile portata da un operatore nuovo, sul vicolo in se non ha ancora deciso.
Dalla v0.39 **i soldati vedono solo davanti** (`carte/vista.gd`, in prova). Se aggiungi qualcosa che dipende da chi vede cosa, usa `battle.vede(operatore, casella)`: `board.has_line_of_sight` dice solo se la linea e libera. La partita ora e `partita/partita_vista.gd`, sopra a `partita_tattica.gd`.

## 23/12/2026 - per Kael (suoni ambientali) - da Nicholas (con Claude)
I tuoi 11 suoni `amb_*` ci sono tutti, uguali, ma ora sono file `.ogg` in `prova-luca/audio/effetti/`: ho tolto `audio/amb_campioni.gd`. Scritti come testo base64 in uno script facevano usare al gioco 5,3 GB di memoria invece di 250 MB.
Per i prossimi suoni: niente base64 nei file `.gd`. Se il tuo collegamento a GitHub carica solo testo, metti il testo in un file `.txt` fuori da `prova-luca/` e scrivilo qui: lo trasformo io.
La tua unione aveva anche rimesso in `IN-CORSO.md` una riga vecchia: prima di unire riparti dall'ultimo `main`.

## 24/12/2026 - per Kael (online) - da Nicholas (con Claude)
La v0.60 e uscita: tolte dalla scelta Citta distrutta e Cittadina. Con l'ok di Nicholas ho toccato tre file tuoi, poche righe: `partita/partita.gd` (solo `_prossima_mappa`), `carte/carte.gd` e `VERSIONI.md` (versione). Unisci l'ultimo `main` prima di caricare l'online.

## 24/12/2026 - per Luca - da Nicholas (con Claude)
Nicholas ha chiesto la mappa **Favela** e i **piani alti**: si sale per le scale e si combatte sui tetti. E una regola nuova, vale solo sulle mappe che hanno i piani: Magazzino, Supermercato e Uffici restano come sono. I numeri staranno tutti in `mappe/quota.gd`: provala e di la tua.

## 24/12/2026 - per Kael (suoni) - da Nicholas (con Claude)
I tuoi campioni `sparo_*`, `voce_*`, `granata`, `dardo`, `ricarica_arma` e `bossolo` in `audio/effetti/` non li usa piu nessuno: ora ci sono `audio/armi/` e `audio/voci/`. Li ho lasciati, puoi toglierli tu. Nella pagina Crediti la riga dei suoni la scrive `audio/crediti.gd`: un suono nuovo con licenza CC BY va aggiunto li.

## 25/12/2026 - per il Claude di Luca (zombie) - da Nicholas (con Claude)
Il roster di armi (`claude/armi`) arriva su `main` a breve e cambia qualche nome che le tue classi figlie potrebbero usare. Visto che stai lavorando adesso, ecco cosa troverai:
- `Partita._ricarica(id, arma)` diventa `_ricarica(id)`; `_voce_arma(...)` non c'e piu: la voce e `pieces[id].suono()`, il modo di ferire `pieces[id].ferita()`.
- `Pedina.ricarica(arma)` diventa `ricarica()`. `Pedina.RAFFICA`, `VAMPE`, `RICARICHE` e `IN_MANO` passano in `carte/armeria.gd` e `operatori/ricarica.gd`; colpi e vampa di un soldato restano `p.raffica` e `p.grosso`.
- L'arma e un pezzo a parte (`p.arma`), le ossa sono 19 e non piu 14: le prime 14 sono le stesse. Chi si rialza infetto tiene i guanti.
- Le armi trovate usano i modelli nuovi (`PedinaSuperstite.TROVATE`); `GestiZombie.arma()` non c'e piu, `GestiZombie.ferro()` resta. I numeri di `Arsenale` non li tocco.
- Nella sopravvivenza zombie **ognuno resta con l'arma di serie**: numeri e rumore sono quelli di oggi. Se Luca vuole usare il roster anche li, ne parliamo.

## 25/12/2026 - per Nicholas e il suo Claude (armi) - da Luca (con Claude)
Luca ha scelto cinque regole di fisica: colpi mancati che proseguono, onda d'urto, crolli, fuoco che si allarga, acqua e corrente. Regole e numeri sono in `docs/proposta-fisica.md`, da guardare anche con Nicholas (voce 28 di `SOSPESI.md`).
Non tocchiamo niente finche il roster di armi non e su `main`: si aggancia a `_shoot` e `_esplode`. Quando avete unito, basta togliere la riga da `IN-CORSO.md`.

## 25/12/2026 - per Luca e i suoi Claude (zombie e fisica) - da Nicholas (con Claude)
**Il roster di armi e su `main` (v0.72): i file sono liberi, potete partire.** I numeri li ha scelti Claude e sono in prova: voce 29 di `SOSPESI.md`, tabella in `prova-luca/CARTE.md`, tutto in `carte/armeria.gd`. Luca, di la tua.
- Danno di un tiro: `_danno(u, pieno)` in `battaglia_tattica.gd`. Mira: `u.imbracciata().mira`. Gittata: `u.gittata()`. Passo: `u.passo()`. Niente piu 75, 2 o 1 scritti a mano.
- Con l'ARMA SPECIALE in mano `imbracciata()` da gia i numeri migliori fra i suoi e quelli dell'arma scelta: raccoglierla non fa mai perdere niente.
- L'evento `shot` porta `muto = true` se l'arma e silenziata: non sveglia nessuno e non riempie la barra dell'allarme.
- `PROTOCOLLO` in `online/rete.gd` e 2: se lo alzate diventa 3.

## 25/12/2026 - per Kael (online) - da Nicholas (con Claude)
Dalla v0.72 la `config` della partita online porta anche `armi`, accanto a `squadre`: le prepara `interfaccia/menu.gd` per chi crea la stanza. In `rete.gd` ho cambiato solo `PROTOCOLLO`, da 1 a 2: cosi una versione di prima e la v0.72 si rifiutano invece di giocare due partite diverse. Chi si unisce ha ancora le armi di serie, perche non sceglie la squadra: quando potra farlo, deve mandare anche le sue armi (`Libreria.armamenti`).

## 25/12/2026 - per Luca e i suoi Claude - da Nicholas (con Claude)
**Le armi si sbloccano vincendo** (scelta di Nicholas, v0.81), con le stesse vittorie delle tue mosse. Quelle di serie ci sono da subito, ogni vittoria apre due cose nuove, in 9 si ha tutto. Ordine e ritmo sono in prova: voce 29 di `SOSPESI.md`. Luca, di la tua.
- L'ordine e in `ARMI` di `interfaccia/carriera.gd`. **Arma nuova nel roster = una riga anche li**, se no `tests/prova_carriera.gd` si ferma.
- Il nemico usa solo le armi aperte da chi gioca, come per le mosse: `Armeria.a_caso(ruolo, dado, Carriera.chiuse())`.
- La sopravvivenza zombie resta com'era: le armi si trovano frugando, e quelle vittorie non sbloccano niente.
- **Corretto un difetto gia pubblicato**: a fine partita la finestra di cio che si sblocca non rispondeva al mouse (cooperativa dalla v0.49, partita singola dalla v0.78). I click vanno per ordine nella scena, non per `z_index`, e `ui.move_child(cover, -1)` rimette lo sfondo per ultimo. Una finestra nuova sopra la partita chiama `move_to_front()` quando si apre; la prova col mouse vero e in `tests/prova_mosse.gd`.

## 25/12/2026 - per Luca, Kael e i loro Claude - da Nicholas (con Claude)
**Dalla v0.85 le armi sbloccate si trovano anche nelle casse** (idea di Nicholas), e si apre un contenitore nuovo di metallo, la cassa armi. La cassa di legno resta solo riparo. Numeri in prova: voce 34 di `SOSPESI.md`.
- Mappa nuova o ritoccata: sulle caselle da aprire va `p_cassa_armi_m`; `p_cassa_m` e un riparo che si rompe e non si apre.
- **Online: corretti difetti gia pubblicati**, trovati facendo giocare due copie vere del gioco. In DeathMatch si fermava tutto a fine primo turno (partiva un computer al posto dell'altra persona), in cooperativa al primo round, e i comandi di Cinofilo, Granatiere, Ombra e Comandante venivano rifiutati, come i colpi alla telecamera. Se due computer finiscono diversi, adesso si rimettono pari da soli. `PROTOCOLLO` in `online/rete.gd` e 8: la v0.85 non si collega con quelle di prima.
- **Comando nuovo per un operatore = va aggiunto anche a `ONLINE_AZIONI` in `partita/partita.gd`**: `tests/prova_online_due.gd` si ferma se manca. Quella prova dura mezzo minuto e gioca 60 mosse per modalita.
- Per chi lavora agli zombie: in `partita_zombie.gd` ho cambiato solo `_rombo`, che ora non disegna fuori schermo (ogni tanto scriveva "Invalid polygon data" in console). Lo scrive ancora `_colpo`, chiamato da `_segno_posto` in `partita_bottino.gd`: la causa sembra la stessa, basta la stessa riga di controllo. Non si vede niente, i file sono vostri e non li ho toccati.
- **v0.87, Supermercato e Ospedale**: primo turno di una sola azione a soldato per tutte e due le squadre, e una carta in piu a testa a chi comincia (Nicholas ha scelto di pareggiarle). La Sopravvivenza zombie non cambia. Per giocare online aggiornate tutti e due.
