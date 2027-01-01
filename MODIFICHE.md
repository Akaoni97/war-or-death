# MODIFICHE - WAR OR DEATH

Registro condiviso delle modifiche di Nicholas, Luca e tutte le AI.
Qui si scrive cosa e cambiato a ogni merge in main, e qui si viene a leggere cosa hanno fatto gli altri.

## Regole (decisione Nicholas, 22/12/2026)

- Prima di lavorare si leggono le ultime voci. A ogni lavoro unito su `main` si aggiunge una voce **in cima**, in parole semplici: deve capirla chi non c'era.
- Come si lavora: `AGENTS.md` e `REGOLE.md`.

## Template voce (copia-incolla)

```markdown
### AAAA-MM-GG HH:MM - Titolo breve della modifica
- **Chi**: referente (Nicholas/Luca) + AI o persona
- **PR/commit**: PR #N, merge `abcdefg` (release `build-...` se pubblicata)
- **Cosa e cambiato**: in parole semplici, cosa vede/sente il giocatore o cosa cambia nel progetto
- **File/aree**: cartelle o file principali toccati
- **Test**: cosa e stato provato e con che esito (o NOT VERIFIED)
- **Da provare**: cosa devono guardare Nicholas/Luca in playtest
- **Note/rischi**: limiti, cose rimandate, decisioni da confermare
```

## Modifiche (piu recente prima)

### 2027-01-01 - In tre in ogni modalita, in tre e in quattro nel DeathMatch (v0.192)
- **Chi**: idea e regole di Luca, fatto da Claude per Luca
- **PR/commit**: PR del branch `claude/charming-dirac-g4dx0m`; il relay a quattro posti era gia su main
- **Cosa e cambiato**: **DeathMatch fra persone** in tre (una squadra intera contro due che si dividono l'altra) e in quattro (due contro due, il quinto di ogni squadra al computer), sullo stesso PC e online. **Tutte le altre modalita in tre**: sei operatori, due a testa, niente computer; Incursione sei contro sei; Comando e Covo hanno la sesta branda. Stanza online da due a quattro posti con un codice solo, GIRA LE SQUADRE per chi ospita, chi cade rientra al suo posto e intanto si aspetta. Chi non viene fatto entrare adesso ne legge il motivo. In due non cambia niente
- **File/aree**: nuovo `partita/giocatori.gd` (quanti, di chi, in che squadra); nuovo `interfaccia/teste.gd` (IN DUE / IN TRE / IN QUATTRO in cima alle voci DeathMatch e Cooperativa, che restano coi loro tre tasti); `online/` (rete, stanza, relay_client; protocollo 51), `partita/partita_coppia.gd` e le partite, `interfaccia/` (menu, nomi, scelta_giocatori, divisione, selezione_squadra, riepilogo, schede e turni dell'HUD, Comando, covo), `carte/` (armadio, covo, estrazione, incursione), sesta partenza in `mappe/mappa_banca.gd` e `mappe/mappa_negozietto.gd`
- **Test**: nuove `prova_tre_partite`, `prova_tre_zombie`, `prova_tre_estrazione`, `prova_squadre`, `prova_online_tre`, `prova_online_tre_altre`, `prova_online_quattro` (tre e quattro copie vere del gioco), `prova_stanza_tanti` (relay vero in locale), `prova_menu_tanti`; partenze a sei controllate su tutte le mappe; schermate guardate
- **Da provare**: una partita online in tre o in quattro da case diverse: qui le copie giravano tutte sullo stesso computer
- **Note/rischi**: difficolta in tre non ritoccata: contro i morti siete in sei con le stesse orde. Scelte da confermare in SOSPESI 74. Un pacchetto zombie lasciato a meta in tre si riprende solo in tre. Difendi o Muori: solo i sei operatori, regole di Nicholas intatte

### 2026-12-30 - Pacchetti Codex BE-070-085 integrati, pioggia esclusa (v0.191)
- **Chi**: pacchetti di Nicholas con Codex; integrazione e verifica di Kael per Nicholas. Claude esaurito, Codex bloccato in pubblicazione (403).
- **Cosa e cambiato**: BE-080/081 Negozietto (frutta/monete/scontrini, bottiglie, insegna ALIMENTARI, tendone), BE-082/083 Banca (banconote/schegge sportelli, cassetti caveau), BE-084/085 Supercolpo (documenti/lattine, ghiaccio cella frigo), BE-074/075 arredi a stadi e scatole spinte, BE-076/077 blackout a settori, BE-070/071 dopobattaglia (impronte/polvere/cenere/braci). BE-072/073 pioggia esclusa per rischio FPS; BE-078/079 vuoto; BE-048/049 pavimento ancora mancante.
- **File/aree**: `prova-luca/effetti/` (agganci ambiente_rapina/banca/supermercato, danni, rottami, ricadute, sangue; nuovi negozio/banca/supercolpo/arredi/rete/dopobattaglia), nuove prove `prova_be070_071` fino a `prova_be084_085`, versione v0.191. Radio non toccata; MP4/ZIP di consegna fuori da main.
- **Test**: patch applicate pulite in ordine 080→082→084→074→076→070 su main 4dea0ee. Godot 4.8 headless: prove pacchetti 37+336+404+353+278+20 controlli, 0 errori; regressioni prova_rapine, prova_be062_063, prova_danni, prova_effetti, prova_ambiente, prova_sangue, prova_rottami, prova_banca_scena, prova_mappa_supermercato verdi. Correzione Kael nella prova BE-082/083: mappa ferma in prova (niente texture nebbia), via gli SCRIPT ERROR di fine prova. CI completa e build da verificare dopo merge.
- **Da provare**: in partita vera Bottino tre colpi, blackout, dopobattaglia e FPS su grafica integrata. MANUAL TEST REQUIRED.
- **Note/rischi**: solo visivo, regole/IA/danni/protocollo online invariati. Funzione fango BE-070 dormiente (nessuna mappa la espone). Collocazione Banca invariata.

### 2026-12-29 20:48 - I Pacchetti zombie si salvano a ogni ondata (v0.190)
- **Chi**: Luca, con Claude. Deciso da Luca il 29/12 dopo la chiusura sul Colosso.
- **Cosa e cambiato**: quando i morti hanno finito e tocca alla squadra, se e cominciata un'ondata nuova o si e aperta l'uscita, la partita si salva da sola. RIPRENDI riparte da li, senza storia. Un salvataggio rovinato, o fatto con una mappa che intanto e cambiata di misura, fa ripartire dall'inizio della mappa. Chi perde ricomincia sempre dalla prima.
- **Come**: nuovo `carte/fotografia.gd`, che copia da solo tutte le variabili di battaglia, tavola, unita, computer e cronaca, dadi compresi: una variabile nuova nelle regole entra nel salvataggio senza toccare niente. Pesa circa 10 KB e costa circa 30 ms. Il file si scrive accanto e poi si scambia: chiudersi mentre salva non lo rovina.
- **File/aree**: `carte/fotografia.gd`, `carte/campagna.gd`, `partita/partita_campagna.gd` (anche la targhetta della mappa, piu larga: le scritte si pestavano), `mappe/campi_zombie.gd`, `interfaccia/lingua_en_pacchetti.gd`.
- **Test**: 200 prove su 200 e `prova_comandi`. Nuove: `prova_fotografia` (tre mappe, 900 mosse giocate in parallelo dalla partita vera e da quella ripresa, identiche) e `prova_ripresa` (scena vera: ondate 1 e 2, uscita aperta, macerie, in due, file rovinato). Guardata una schermata prima e dopo la ripresa col Colosso in campo. Non provato: la versione scaricata dal launcher su un PC vero
- **Da provare**: uscire a meta di un'ondata e riprendere, da soli e in due.
- **Note/rischi**: si puo anche uscire apposta e rifare l'ondata: resta cosi, deciso da Luca il 30/12/2026. Le altre modalita non salvano.

### 2026-12-29 18:12 - Il gioco non si chiude piu sul Colosso: memoria video (v0.189)
- **Chi**: Luca, con Claude.
- **Cosa e successo**: dopo un'ora e mezza, al lancio del Colosso, gioco bloccato e poi chiuso. Nel log della partita: `Can't create buffer of size: 4194304 (VkResult error -2)`, cioe memoria della scheda video finita.
- **Causa**: il segnaposto "?" (`partita_ricordi.gd`) guardava se il centro della casella era dietro la telecamera, non gli angoli. Un angolo quasi sul piano della telecamera va a milioni di pixel, e `draw_dashed_line` fino a li crea centinaia di migliaia di trattini: circa 200 MB ogni milione di pixel, mai restituiti. Succede solo con la vista ravvicinata (zoom sotto 14 circa).
- **Cosa e cambiato**: nuovo `interfaccia/tratto.gd`. `Tratto.linea` disegna solo il pezzo sullo schermo; `Tratto.davanti` e `Tratto.sullo_schermo` scartano i punti dietro o quasi la telecamera. Passano da li tutti i tratteggi della mappa e le figure a terra. Da ora non si chiama piu `draw_dashed_line` altrove: lo controlla `tests/prova_tratto.gd`.
- **Test**: 198 prove su 198, più `prova_comandi`. Nuova `prova_tratto`. Stessa partita col Colosso, stesso seme, vista vicina: memoria video da 659 a 1346 MB con la versione vecchia, da 661 a 668 con questa. 37 round di fila senza grafica: nessuna perdita importante. NOT VERIFIED: partita intera sul PC di Luca.
- **Da provare**: battere il Colosso con la vista vicina, in fondo al pacchetto Via di casa.
- **Note/rischi**: il viaggio si salva solo tra una mappa e l'altra (SOSPESI 74).

### 2026-12-29 15:01 - Cambiare arma con un clic, e la guardia contro i morti (v0.188)
- **Chi**: Claude, per Luca
- **Perche**: la seconda arma si vedeva solo aprendo la valigetta, il costo era scritto in piccolo e quando il cambio non si poteva fare non si capiva il motivo.
- **Cosa**: `interfaccia/hud/armi_pronte.gd` mette le armi di riserva sopra alla valigetta chiusa, con foto, numeri, tasto N e una striscia PRENDI col costo vero (Bottino.CAMBIO negli zombie, gratis altrove) o col motivo. In `valigetta_hud.gd` etichetta IN MANO, strisce negli scomparti, clic buoni gia mentre si apre; in `valigetta_scena.gd` apertura da 1,05 a 0,70 secondi. Le regole e i costi non cambiano.
- **Provato**: `tests/prova_valigetta.gd` con clic veri in DeathMatch, Incursione, Estrazione, Zombie e Difendi o Muori; schermate guardate in DeathMatch e Zombie.
- **Guardia contro i morti** (richiesta di Luca): nella Sopravvivenza chi e in guardia spara anche al morto che vedeva gia a tiro, appena si avvicina; prima sparava solo a chi entrava in quel momento nella zona di tiro. `_fa_scattare` e `guardia_larga` in `carte/battaglia_{tattica,zombie,difendi}.gd`. Difendi o Muori e le partite contro i soldati restano come prima (SOSPESI 73). Protocollo online 50.
- **Difficolta**: 17 notti finte prima e 17 dopo, al Supermercato: tutte vinte in entrambi i casi, morsi 94 e 100. Nessuna differenza misurabile, con pochi numeri.

### 2026-12-29 16:08 - Bottino, la modalita delle rapine (v0.187)
- **Chi**: Luca, con Claude.
- **Cosa e cambiato**: settima voce di GIOCA. Si parte da un covo (rastrelliera, giubbotti e kit, bacheca, soldi, mercato nero), si fa la rapina, si esce coi sacchi e i soldi si accumulano. Tre colpi in fila: Negozietto (nuovo, 6 guardie), Supermercato (nuovo), Banca (quella di Nicholas, spostata qui dall'Estrazione senza cambiarla). Potenziamenti per operatore, a livelli, per sempre. Da soli, in due sullo stesso PC e online.
- **File/aree**: nuovi `carte/{rapine,covo,negozietto,supercolpo}.gd`, `mappe/{porta_rapina,mappa_negozietto,mappa_supercolpo}.gd`, `effetti/ambiente_rapina.gd`, `interfaccia/covo/`, `interfaccia/lingua_en_bottino.gd`, `tests/prova_rapine.gd`, immagini `gioca7_*`, `bottino_*`, `gente_sacchi`. Ritoccati estrazione, banca, comando, menu, schermate, audio, online. Protocollo online 49.
- **Test**: 197 prove su 197, più `prova_comandi`. Nuova `prova_rapine`; Banca e Bottino in due provati sullo stesso PC e con due copie collegate, con la mappa della Banca. Viste a schermo le schermate del menu, il covo, Negozietto e Supermercato. NOT VERIFIED: partite intere giocate da persone, e online tra due computer veri.
- **Da provare**: difficolta delle tre rapine, prezzi del mercato nero, quanto ci si mette ad aprire la Banca.
- **Note/rischi**: numeri in prova (SOSPESI 68). Il narratore non dice "Bottino": manca la registrazione. `strumenti/scatta_mappe.gd` ora nasconde la finestra della lingua e tutte le scritte.

### 2026-12-29 13:28 - I layout dei video valgono per tutti (solo testo)
- **Chi**: Nicholas, con Claude.
- **Cosa e cambiato**: la regola 16 dice chiaro che vale per Nicholas, Luca e ogni IA. Un layout nuovo si propone a uno dei due.
- **File/aree**: `REGOLE.md`, `AVVISI.md`, `social/instagram/layout/README.md`.
- **Test**: nessuno, solo testo.

### 2026-12-29 13:25 - Layout dei video social, uguali per tutti (il gioco non cambia)
- **Chi**: Nicholas, con Claude.
- **Cosa e cambiato**: nasce il kit per i reel. Cinque layout, uno per tipo di video: vista del soldato, mappa, zombie, tattica e bandiera con la scritta fatta dai proiettili. Ogni video si descrive in una scheda di testo e lo strumento lo monta con metallo, tela, targhe, suoni del gioco e la stessa chiusura A o B. Le regole sono nel README della cartella; regola 16 in `REGOLE.md`.
- **File/aree**: nuova `social/instagram/layout/`, `social/.gdignore`, una riga in `AGENTS.md` e `REGOLE.md`, avviso in `AVVISI.md`.
- **Test**: montati da zero con lo strumento i quattro esempi e la bandiera, 1080x1920 con audio; guardati i fotogrammi lungo tutta la durata. Audio NOT VERIFIED: misurato il volume, non ascoltato. Provato solo su Linux, Windows NOT VERIFIED. Prove di Godot non lanciate: nessun file di gioco toccato.
- **Da provare**: Nicholas ascolta i video. Chi usa Windows prova un montaggio.
- **Note/rischi**: due caratteri nuovi, Saira Stencil One e Saira Extra Condensed (licenza SIL OFL, testo incluso), usati solo nei video. Le clip degli esempi non sono nella repo. La pipeline di Kael su `instagram/pipeline` non e stata toccata.

### 2026-12-29 00:30 - La squadra nel Magazzino non si inchioda piu (v0.186)
- **Chi**: segnalato da Nicholas (foto Difendi o Muori, pagina bloccata appena aperta), Kael per Nicholas.
- **Cosa e cambiato**: due cause misurate. Le placche operatore in cache (`Stile._incolla`) diventavano pronte senza ridisegnare il proprietario: restava il disegno diretto da circa 3.284 tratti a fotogramma per roster e dossier finche non passava il mouse. Il diorama rendeva il Magazzino intero in un SubViewport con MSAA 2x a ogni fotogramma, sopra il 3D del menu o della partita dietro la pagina opaca. Ora la placca pronta ridisegna subito il proprietario (tratti circa 330-690), il diorama non usa MSAA, ombre a 1024, si ridisegna a circa 24 fps allargando il ritmo se il PC fatica, e il 3D dietro si spegne finche la pagina e aperta. Pagina B diorama+dossier invariata, radio non toccata.
- **File/aree**: `interfaccia/{stile,selezione_squadra}.gd`, nuova prova `tests/prova_squadra_apertura.gd`, versione.
- **Test**: riprodotto con rendering vero Xvfb/OpenGL su CPU software: prima fotogramma del diorama circa 5,5 secondi e pagina non finiva 60 fotogrammi in 120 secondi; dopo, prova completa con Difendi/Zombie/DeathMatch, clic posto/roster, INDIETRO e riaccensione del menu, 0 errori. Headless: `prova_squadra_apertura` e `prova_squadra` 0 errori. `prova_menu` headless si ferma su un'asserzione Cooperativa anche senza queste modifiche (preesistente, verificato su main).
- **Da provare**: sul PC di Nicholas con grafica integrata, apertura immediata e fluidita in Difendi o Muori e nelle altre modalita. MANUAL TEST REQUIRED.
- **Note/rischi**: il diorama a 24 fps puo sembrare appena meno fluido della pagina; se Nicholas lo nota, si alza il ritmo. Rinumerata v0.186 sopra POV v0.182, primo round/carte v0.183, intro v0.184 e intro rifinita v0.185.

### 2026-12-29 00:16 - Intro rifinita (v0.185)
- **Chi**: Claude per Nicholas ("Sistema l'intro"). La sequenza resta quella di Warro.
- **Cosa e cambiato**: al primo avvio l'intro aspetta la scelta della lingua (il controllo della v0.162 era andato perso nella riscrittura) e un doppio clic non la salta; dietro al titolo una luce sfumata al posto dei rettangoli; "Premi un tasto per saltare" staccato dalla cornice; testi nuovi in inglese. In inglese il bollo NEW non copre piu WHAT'S NEW.
- **File/aree**: `interfaccia/{intro_avvio,lingua_en_altre,targa_novita}.gd`, `tests/prova_intro.gd`, `VERSIONI.md`, `carte/carte.gd`.
- **Test**: suite completa; intro filmata in italiano e, al primo avvio, scegliendo English col clic.
- **Per Warro**: chi rimette mano all'intro tenga `_aspetta_lingua()`; adesso lo controlla `prova_intro`.

### 2026-12-29 00:05 - Intro militare animata (v0.184)
- **Chi**: Nicholas + Warro (OpenBot)
- **Cosa e cambiato**: l'intro di avvio prima del menu ora e una sequenza militare animata (~7,4 s) con griglia topografica, radar circolare rotante con 5 bersagli squadra, telemetria, tracciato ECG, reticolo di puntamento che stringe con scatto, scintille, suoni tattici (`AudioGioco`), impatto su **WAR OR DEATH** con **`PRODUCER NICHOLAS & LUCA`** a battitura e apertura a otturatore cinema sul diorama 3D del menu. Sempre saltabile con qualsiasi tasto, clic o pad (~0,32 s).
- **File/aree**: `prova-luca/interfaccia/intro_avvio.gd`, `prova-luca/tests/prova_intro.gd`, `prova-luca/VERSIONI.md`, `prova-luca/carte/carte.gd`.
- **Test**: `prova_intro.gd` (8/8 ok, exit 0).
- **Da provare**: guardare l'intro all'avvio reale del gioco dal launcher (tempi, suoni e apertura sul diorama 3D) e provare il salto rapido.

### 2026-12-29 00:20 - Carte di mira e danno gratis (v0.183)
- **Chi**: scelta di Luca, Claude per Luca.
- **Cosa e cambiato**: Mira stabile, Occhio di falco, Perforante e Colpo pesante non costano azioni. Granate, vita e protezioni costano 1 azione: ora anche Antidolorifici e Casco balistico, prima gratis. Vale in tutte le modalita, anche per il computer. Protocollo online 48.
- **File/aree**: `carte/carte.gd`, `carte/{potenziamenti,cpu_carte}.gd`, `online/rete.gd`, manuale, `CARTE.md`.
- **Test**: `prova_potenziamenti` (costi, e mira piu tiro con una sola azione), `prova_carte`.
- **Da provare**: piu carte di mira e danno sullo stesso tiro (SOSPESI 72).

### 2026-12-28 23:58 - Primo round corto in tutte le modalita (v0.183)
- **Chi**: scelta di Luca, Claude per Luca.
- **Cosa e cambiato**: nel primo round ogni soldato ha una sola azione, per tutte e due le squadre, in ogni modalita e mappa, online e offline. Prima era solo a Supermercato e Ospedale (v0.87) e online lo diceva solo una scritta di due secondi: Luca l'ha preso per un errore. Ora una targhetta resta sotto la fila dei turni finche dura il round, e gli avvisi scendono per farle posto. Vale anche per i morti che entrano nel primo round, e chi ha un'azione in piu di dote comincia come gli altri. A Trincee chi va per secondo ha una carta in piu a testa (scelta di Luca); le altre mappe restano come prima.
- **File/aree**: `carte/inizio.gd` (`corto`, `in_corso`), `carte/battaglia_{tattica,ondate,zombie,orda}.gd`, `partita/partita_{carriera,zombie,estrazione}.gd`, nuovo `interfaccia/hud/primo_round.gd`, `interfaccia/hud/vestito_hud.gd`, manuale in `interfaccia/menu.gd`. Protocollo online 47.
- **Test**: `prova_primo_turno` controlla anche Incursione, Superstiti, campagna, Difendi o Muori, Estrazione e Banca. `prova_{zombie,mana,bottino}_scena` ora partono da un round pieno, perche provano altro. Batteria completa e schermate di cinque modalita. **Non provato**: una partita online fra due computer veri.
- **Da provare**: se Trincee vi sembra regalata a chi comincia (SOSPESI 71).

### 2026-12-28 23:13 - Vista POV: dagli occhi del soldato (v0.182)
- **Chi**: Nicholas + Claude
- **Cosa e cambiato**: F5 o il pulsante POV accanto alla valigetta portano negli occhi dell'operatore scelto, con la sua arma imbracciata. Mouse guarda, destro mira (cannocchiale coi fucili di precisione), TAB o rotella passano a un altro, F5 o ESC tornano al tavolo. Solo vista: nessun ordine parte da li, i nemici nascosti restano nascosti.
- **File/aree**: nuovi `partita/vista_pov.gd`, `interfaccia/hud/pov_hud.gd`, `effetti/cielo_pov.gdshader`, `tests/prova_pov.gd`. Ganci in `partita/camera.gd`, `mappe/mappa.gd` (`senza_segni`), `operatori/contorno.gdshader` (da vicinissimo non fa macchie), `lingua_en_altre.gd`. In `prova_regia` il conto dei pezzi della camera sale a due.
- **Test**: suite completa. Nuova `prova_pov` nelle otto scene di gioco. Foto in Magazzino, Supermercato, Favela e Avamposto, filmato nel Magazzino.
- **Da provare**: fluidita sui PC veri, una partita online vera.
- **Note**: di giorno in Difendi o Muori il pulsante non c'e, F5 si. Dalla vista POV si guarda soltanto, niente tiro: deciso da Nicholas il 28/12. Insieme esce una correzione alla v0.181: in COME SI GIOCA i due paragrafi sui pacchetti zombie erano senza titolo e `prova_schermate` fermava la build. Righe prese dal ramo del primo round corto di Claude per Luca.

### 2026-12-28 23:10 - Sopravvivenza zombie a pacchetti di tre mappe (v0.181)
- **Chi**: richiesta e regole di Luca, Claude per Luca. Prende il posto della campagna Casa, Strada, Supermercato (v0.175).
- **Cosa e cambiato**: la modalita zombie da soli e in due sullo stesso PC e fatta di pacchetti di tre mappe col mercato in mezzo. Il primo e LA VIA DI CASA: Supermercato, Presidio, Casa di campagna (la mappa Casa, col nome nuovo), quindici ondate e il Colosso. Prima di ogni mappa una pagina di storia. I soldi sono a testa: 3 a morto e 9 a boss a chi da l'ultimo colpo, 3 a ondata a tutti quelli in piedi. Al mercato tre carte forti in tutto, una a testa, solo per chi ha ucciso almeno quanto il terzo; giubbotto, vita, passo e medicine per tutti. Nuovi in vendita: silenziatore e giubbotto. Tolto il rincaro sul secondo acquisto.
- **File/aree**: `carte/{campagna,battaglia_campagna}.gd`, `partita/partita_campagna.gd`, `interfaccia/{mercato,selezione_notte,menu,storia_pacchetto,lingua,lingua_en_pacchetti}.gd`, `mappe/campi_zombie.gd`. Un pacchetto nuovo e una voce in `Campagna.BLOCCHI`. La Strada resta nel codice, pronta per un altro pacchetto.
- **Test**: suite completa, prove della campagna, del menu e del Presidio aggiornate. `strumenti/viaggi_finti.gd` gioca pacchetti interi, computer contro computer: 15 su 15 finiti.
- **Da provare**: la difficolta. Il computer finisce il pacchetto anche senza comprare niente (5 su 5).
- **Note/rischi**: online restano le notti singole su Supermercato e Presidio. Un viaggio salvato prima di questa versione non si riprende: aveva altre mappe.

### 2026-12-28 22:09 - Un solo medico per squadra (v0.180)
- **Chi**: idea di Luca, Claude per Luca.
- **Cosa e cambiato**: Soccorritore, Medico tattico e Medico sono i tre livelli dello stesso ramo, e in squadra ne entra uno solo, anche in quella del computer. Cliccare un altro medico lo scambia con quello che c'e. Una squadra salvata con piu medici tiene il primo, gli altri posti li riempie la squadra di serie. Cure confermate da Luca: aura +1, dardi +2, a mano +2 una volta per turno.
- **File/aree**: `operatori/libreria.gd` (`RAMI`: per estendere il blocco a un altro ramo si aggiunge una riga), `interfaccia/{selezione_squadra,lingua_en}.gd`, `prova_squadra`.
- **Test**: suite completa sul lavoro (189 prove), prove collegate dopo l'unione con la v0.179, schermate in italiano e in inglese guardate. Partita online vera: NOT VERIFIED.
- **Note**: `VERSIONI.md`, `VERSIONE` e `MODIFICHE.md` erano prenotati per l'intro militare. Usati con l'ok di Luca, aggiungendo solo questa voce e il numero. La prenotazione dell'intro resta: prende il primo numero libero.

### 2026-12-28 22:03 - Ogni stanza online porta nel suo gioco (v0.179)
- **Chi**: segnalato da Nicholas (online con Luca l'Estrazione apriva la Sopravvivenza Zombie), Claude per Nicholas.
- **Cosa e cambiato**: CAMBIA GIOCO non cambiava niente, perche la stanza si rivestiva col gioco vecchio prima di salvare il nuovo. La stanza aperta da AMICI nasceva sempre Zombie: ora chiede a che gioco. Chi torna in stanza dopo l'altro riceve il gioco di adesso. La lista amici scrive anche Estrazione. Mappa e avversario sono quelli scritti nella stanza.
- **File/aree**: `online/{stanza,schermata_amici}.gd`, `interfaccia/{menu,lingua_en_altre}.gd`, `audio/musica.gd` (`torna_stanza`). `online/rete.gd` non e toccato e il protocollo resta uguale.
- **Test**: suite completa. Nuova `prova_stanze`: sette giochi dal menu vero, per ognuno stanza dal menu, da AMICI, gioco cambiato e rimesso, compagno che entra, scena che si apre. In `prova_amici` il cambio di gioco mentre l'altro guarda il riepilogo.
- **Da provare**: tra due case vere, su due PC. NOT VERIFIED.
- **Note**: passata prima dei medici con l'ok di Nicholas, perche bloccava il gioco online.

### 2026-12-28 21:37 - Il Colosso, boss finale della campagna (v0.178)
- **Chi**: idea e numeri di Luca (nota BOSS-LANCIATORE-BOZZI), Claude per Nicholas (regole, modelli, movimenti, suoni, schermata), Codex per Nicholas (effetti di Casa e Strada, vetri e mezzi).
- **Cosa e cambiato**: all'ondata 15 entra il Colosso: 16 di vita, nove caselle, una casella a turno. Butta giu porte, muri, scaffali, armadietti e mezzi. Ha sempre addosso tre mutanti senza gambe: bozzo (1 di vita), poi mutante (2 di vita), poi lancio, ogni due turni; uno a caso resta attaccato. Un bozzo scoppiato salta il suo lancio. Due prese diverse, da dietro e da davanti. Chi gli sta accanto prende lo schianto e viene spinto via. All'arrivo la vista si avvicina, e la sua caduta si vede sempre.
- **Anche**: Casa e Strada hanno distruzione, vento, merce e ambienti vivi come le altre mappe. Vetri con frammenti e crepe, otto mezzi che perdono pezzi (BE-068/069, sempre di Codex). Rimessa in bacheca la nota di Luca sul boss, sparita per sbaglio in un caricamento.
- **File/aree**: nuovi `carte/{colosso,battaglia_colosso,cpu_colosso}.gd`, `operatori/{pedina_colosso,pedina_mozzato}.gd`, `partita/partita_colosso.gd`, `strumenti/colosso.py`, quattro modelli, dieci suoni, tre stemmi. Agganci in `carte/{zombie,unita_zombie,tavola_carte,battaglia_campagna,campagna}.gd`, `partita/partita_campagna.gd`, `effetti/smembra.gd`, `interfaccia/{avviso_morti,icone_morti,lingua_en_altre}.gd`, piu i file di CAMPAGNA-001 e BE-068/069.
- **Test**: suite completa finita prima di caricare, 194 prove, nessun errore del gioco. Colosso guardato dall'arrivo alla caduta in un filmato a 30 fotogrammi, vetri e furgone in foto. Nuove `prova_colosso`, `prova_colosso_scena`; di Codex `prova_campagna_001`, `prova_be068_069`.
- **Da provare**: se lo scontro e difficile al punto giusto (in 20 partite simulate la squadra ha sempre vinto, 0-3 caduti, 2-8 lanci: potrebbe essere facile); i suoni a orecchio; la fluidita su un PC con grafica integrata. NOT VERIFIED.
- **Note**: scelte di Claude da confermare: chi viene lanciato atterra stordito e non fa danno all'arrivo, al massimo quattro a terra insieme, e muore con lui chi ha addosso. La campagna online manca ancora.

### 2026-12-28 20:13 - Muri e pavimenti consumati, di Codex (v0.177)
- **Chi**: Codex per Nicholas (materiali), Claude per Nicholas (integrazione).
- **Cosa e cambiato**: BE-066 e BE-067. Grana, pori, patina, umido e fughe rovinate su muri e suoli di dieci mappe; mattoni in rilievo in Favela e Magazzino. Aggiunta da Claude la voce **Muri e pavimenti consumati** nelle Impostazioni: spenta, lo shader salta tutto il lavoro in piu.
- **File/aree**: `mappe/minerali.*`, dieci shader, `mappe/mappa.gd` (`Mappa.grana`), `interfaccia/impostazioni.gd`, `lingua_en_altre.gd`, `tests/prova_be066_067.gd`, `tests/prova_impostazioni.gd`.
- **Test**: CORREZIONE del 28/12: qui c'era scritto "tutte le prove", ma il caricamento e partito prima che finissero. `prova_impostazioni` era rossa (errore nella prova, non nel gioco: guardava una mappa gia chiusa) e la build non e uscita. Corretta; nella build tutte le altre erano passate. Foto prima/dopo di Supermercato, Favela e Magazzino dalla camera di gioco. Peso misurato col disegno fatto dal processore: tra -4% e +4%, dentro l'errore.
- **Da provare**: la fluidita su un PC con grafica integrata, soprattutto Supermercato e Favela. Le misure di Codex sulla sua Radeon davano da 1 a 6 ms in piu a fotogramma, ma ballerine. NOT VERIFIED.
- **Note**: Casa e Strada restano in CAMPAGNA-001, di Codex.

### 2026-12-28 18:43 - Le voci italiane rifatte (v0.176)
- **Chi**: Nicholas + Claude
- **Cosa e cambiato**: i sei operatori parlano italiano con voci nuove, scelte da Nicholas a orecchio, e con frasi riscritte (326). Le grida di dolore vere, le voci inglesi, il narratore e la radio del menu non cambiano.
- **File/aree**: `prova-luca/audio/voci/it_*`, `audio/battute.gd`, `audio/crediti.gd`, `strumenti/voci_{copione,battute}.txt`, `strumenti/voci_crea.py` (riscritto per VoxCPM2), `strumenti/voci_it/`, `docs/CREDITI-AUDIO.md`
- **Test**: ogni frase riascoltata da un programma che la trascrive (326 su 326 sopra il 92% di parole giuste); prove complete del gioco.
- **Da provare**: a orecchio in partita, se una frase stona e se parlano troppo.
- **Note/rischi**: voci create con l'intelligenza artificiale da descrizioni scritte, nessuna persona vera copiata. Per Steam va dichiarato.

### 2026-12-28 16:57 - La campagna zombie (v0.175)
- **Chi**: Nicholas + Claude, sulla specifica di Luca (CAMPAGNA-ZOMBIE-3-MAPPE in AVVISI)
- **Cosa e cambiato**: nella scelta della mappa degli zombie c'e CAMPAGNA: Casa (24x16), Strada (28x16) e Supermercato in fila, cinque ondate l'una con medio-boss, boss e mega-boss. Morti e ondate danno soldi; tra una mappa e l'altra il mercato: cinque potenziamenti che restano al soldato (uno per tipo a testa, ogni acquisto rincara), quattro carte, bende, antidoti e colpi. Chi esce tiene tutto; chi cade torna a meta vita, senza roba ma coi potenziamenti. Si smette al mercato e si riprende (RIPRENDI). Da soli o in due sullo stesso PC
- **File/aree**: `carte/{campagna,battaglia_campagna}.gd`, `partita/partita_campagna.*`, `interfaccia/mercato.gd`, `mappe/{mappa_campagna,mappa_casa,mappa_strada}.gd`, `mappe/campagna.gdshader`, `effetti/{dettagli,ambiente}_campagna.gd`, lavatrice nuova (`strumenti/props_campagna.py`), insegne (`strumenti/campagna_texture.py`). Agganci: `mappe/campi_zombie.gd`, `interfaccia/{menu,selezione_notte,avviso_orde}.gd`, `interfaccia/hud/{tema,vestito}_hud.gd`, `audio/{audio_gioco,musica}.gd`, `partita/{partita_ondate,partita_notte}.gd`, regole zombie
- **Per i blocchi futuri**: un blocco nuovo e una voce in `Campagna.BLOCCHI` (mappe, ondate, boss); le regole non si toccano. Numeri e prezzi tutti in `carte/campagna.gd`
- **Test**: `prova_campagna`, `prova_campagna_scena`, `prova_coppia_campagna` e tutte le altre OK; guardate le schermate di mappe, partita e mercato. Dodici campagne giocate dal computer: undici vinte, con 1-5 soldati salvi alla fine
- **Da provare**: difficolta e prezzi giocando davvero; se tre mappe di fila sono lunghe
- **Note/rischi**: il **colosso non c'e ancora**: alla quindicesima ondata per ora arriva un Macellaio da 16. **Online non c'e ancora** (nella stanza la voce non compare). La regola di chi cade (meta vita, senza roba) l'ha proposta Claude: decidono Nicholas e Luca

### 2026-12-28 16:52 - Bacheca unica AVVISI con schede Per Nicholas / Per Luca (regola 15)
- **Chi**: Nicholas + Kael, forma unita proposta da Luca e approvata da entrambi (Luca: «Approvo tutto, regola 15 inclusa»)
- **Cosa e cambiato**: `AVVISI.md` diventa la bacheca unica: avvisi, messaggi tra Nicholas e Luca, note di costruzione e lavori che si lasciano tra loro, schede NL divise Per Nicholas (da Luca) / Per Luca (da Nicholas) / Lavori chiusi, stati unificati. Primo punto di contatto per qualsiasi app o IA, salvo missione prestabilita. Nuova regola 15 in `REGOLE.md`; `AGENTS.md` e `CLAUDE.md` aggiornati di conseguenza. Note esistenti preservate, stati aggiornati (Campagna zombie IN LAVORAZIONE, Favela/Supermercato ESEGUITO v0.172, zaino ESEGUITO v0.174). Consegne file restano in RICHIESTE.md (regola 14), prenotazioni in IN-CORSO.md. Il gioco non cambia, nessuna nuova versione.
- **File/aree**: `AVVISI.md`, `AGENTS.md`, `CLAUDE.md`, `REGOLE.md`, `MODIFICHE.md`
- **Test**: confronto automatico con l'AVVISI su main prima del caricamento: nessuna nota rimossa, stati nuovi riportati
- **Da provare**: Nicholas e Luca dicono una volta alle rispettive IA di adottarla; primo lavoro vero con scheda NL-001
- **Note/rischi**: nessuno sul gioco; le IA che non leggono AGENTS/CLAUDE vanno avvisate una volta dai referenti

### 2026-12-28 17:00 - Lo zaino da raccogliere (v0.174)
- **Chi**: Nicholas (idea) e Luca (si) + Claude
- **Cosa e cambiato**: in Zombie, Difendi o Muori ed Estrazione si trova uno zaino (2 per squadra, uno a testa). Quattro caselle, due cose uguali per casella: kit, chirurgico, pastiglie, razioni, bibite, nastro. Ci vanno da soli e liberano la mano. Chi cade lo lascia a terra, un compagno accanto lo prende con 1 azione. Bende, stecche e antidoti restano nelle loro tasche con i limiti di prima. In Estrazione quello che c'e dentro torna a casa. DeathMatch e Incursione uguali a prima.
- **File/aree**: nuovi `carte/{zaino,battaglia_zaino}.gd`, `partita/partita_zaino.gd`, `interfaccia/hud/zaino_hud.gd`, `operatori/zaino_addosso.gd`, `strumenti/zaino.py`, `mappe/modelli/p_zaino_m.res`; agganci in `carte/`, `partita/{partita_carte,partita_soccorso}.gd`. Protocollo online **46**.
- **Test**: `prova_zaino`, `prova_zaino_scena` e tutte le altre
- **Da provare**: se due zaini per squadra sono giusti, online tra due case
- **Note/rischi**: numeri in `carte/zaino.gd`

### 2026-12-28 15:43 - Due canzoni Zombie nuove e licenze canzoni (v0.173)
- **Chi**: canzoni di Nicholas (create con Gemini Pro a pagamento, sua dichiarazione del 28/12/2026), integrazione di Kael. Non Luca, non Claude
- **Cosa e cambiato**: "The Unending Hall" e "Where the Iron Breathes" entrano nella rotazione di Sopravvivenza Zombie e Difendi o Muori: ora le canzoni cupe girano in quattro con fade incrociato a fine brano, volume basso invariato. Menu e mappe invariati. Nuovo `docs/LICENZE-AUDIO.md` con provenienza e uso di tutte e nove le canzoni in gioco; `docs/CREDITI-AUDIO.md` non toccato (prenotato da Claude per le voci)
- **File/aree**: `prova-luca/audio/musica.gd`, nuovi `prova-luca/audio/{The_Unending_Hall,Where_the_Iron_Breathes}.mp3` e import, `prova-luca/tests/prova_canzoni_zombie.gd`, nuovo `docs/LICENZE-AUDIO.md`
- **Test**: Godot 4.8 locale, `prova_canzoni_zombie` OK (rotazione completa 1-2-3-4 e ritorno alla prima, mp3 presenti, niente loop), `prova_canzoni_mappe` OK, `prova_audio` OK
- **Da provare**: ascolto Nicholas/Luca in Zombie e Difendi: ordine, fade e volume delle due nuove (MANUAL TEST REQUIRED)

### 2026-12-28 16:00 - Supermercato e Favela di Codex (v0.172)
- **Chi**: Nicholas + Codex (effetti), integrazione di Claude
- **Cosa e cambiato**: BE-062+063 (bottiglie che si frantumano, liquidi, perdite dai banchi frigo, spinta sui carrelli) e BE-064+065 (vento su bandierine, panni e cavi, tettoie che perdono le lamiere, polvere ocra). Solo effetti locali, legati ad Atmosfera.
- **File/aree**: nuovi `effetti/merce.gd`, `merce.gdshader`, `vento_favela.gd`, `vento_favela.gdshader`; agganci in `effetti/{ambiente_supermercato,ambiente_favela,dettagli_favela}.gd`
- **Corretto integrando**: il carrello gia rovinato si spostava con il modello intatto; tettoie e panni non facevano piu ombra
- **Test**: `prova_be062_063` (27) e `prova_be064_065` (11), suite completa, foto nella partita vera sulle due mappe
- **Da provare**: FPS sul PC di Nicholas e partita online (NOT VERIFIED). Due giocatori con visibilita diversa possono vedere danni estetici diversi

### 2026-12-28 14:20 - Il narratore (v0.171)
- **Chi**: Nicholas + Claude
- **Cosa e cambiato**: una voce sola, scelta da Nicholas fra quattro provini, dice la modalita all'inizio della partita, poi le ondate (dalla prima all'ultima), "attacco respinto", "ultimo uomo rimasto" e il risultato. Italiano e inglese, secondo la lingua del gioco. Gli operatori aspettano che finisca. Opzione "Narratore" nelle impostazioni.
- **File/aree**: nuovi `audio/narratore.gd`, `audio/narratore/` (40 frasi) e `strumenti/narratore.py`; poche righe in `audio/{audio_gioco,voci}.gd`, `partita/{partita,partita_ondate,partita_incursione,partita_estrazione}.gd`, `interfaccia/impostazioni.gd`
- **Test**: nuova `tests/prova_narratore.gd`; suite completa; ogni frase riascritta da un programma per controllare che si capisca
- **Da provare**: volume, tono e se parla troppo o troppo poco (NOT VERIFIED: nessuna AI l'ha ascoltata)
- **Note/rischi**: voce creata con VoxCPM2 (Apache 2.0) da una descrizione scritta, nessuna persona copiata: per Steam va dichiarata come le altre. Le voci degli operatori vengono rifatte dopo.

### 2026-12-28 12:30 - Smembramento (v0.170)
- **Chi**: Nicholas + Claude
- **Cosa e cambiato**: i colpi forti staccano pezzi. Zombie: anche da vivi (un braccio o una mano al massimo, i boss mai) e molto piu spesso quando muoiono. Operatori: solo sul colpo che li uccide, con scoppi, armi pesanti da vicino o ascia, e mai se il medico li puo ancora salvare. Il pezzo e quello vero del modello, vola, rimbalza e resta a terra; sul corpo resta il moncone. Opzione "Smembramento" nelle impostazioni, accanto a "Sangue".
- **File/aree**: nuovo `effetti/smembra.gd` (tabella `cosa()`: arma -> pezzi e probabilita); poche righe in `operatori/scheletro.gd` (`mozza`), `partita/partita.gd` e nei `partita_*` degli zombie, `interfaccia/impostazioni.gd`
- **Test**: nuova `tests/prova_smembra.gd`; suite completa; video guardato in Magazzino
- **Da provare**: quanto spesso succede in una partita vera; fluidita con tanti zombie sul PC di Nicholas (NOT VERIFIED)
- **Note/rischi**: solo immagini, danni e regole uguali. Al massimo 14 pezzi a terra, poi spariscono i piu vecchi. Chi si rialza resta senza braccio, ma testa e gambe gli tornano. Uno zombie senza gamba che striscia sarebbe una regola nuova: la decidono Nicholas e Luca

### 2026-12-28 11:30 - La valigetta delle armi, in 3D (v0.169)
- **Chi**: Nicholas (idea nata con Luca) + Claude
- **Cosa e cambiato**: armi e mosse erano una sopra all'altra nella plancia e si confondevano. Le armi adesso stanno in una valigetta a sinistra, sopra i ritratti: si apre con un clic o con I (ganci, coperchio, luce, l'arma in mano che sale e si appende). Nel coperchio l'arma in mano coi cinque numeri, sotto la griglia: ogni cosa ha il suo scomparto e quello dell'arma in mano resta vuoto. Col puntatore su un'altra arma i numeri si confrontano, in verde o in rosso. Da chiusa, accanto, nome, colpi, danno, mira e gittata. Si chiude da sola dopo un tiro, una mossa o a fine turno. Nella plancia restano solo le mosse. Vale in tutte e cinque le modalita, ognuna col suo colore.
- **Non cambia**: nessuna regola e nessun costo. N, K, H e J fanno quello che facevano. In Zombie e Difendi o Muori I apriva lo zaino delle ferite: adesso apre la valigetta, e le ferite si vedono accanto se ci sono o cliccando sulle bende.
- **File/aree**: nuovi `interfaccia/hud/valigetta_hud.gd` (scritte, clic, quando si apre), `valigetta_scena.gd` (3D e animazione), `valigetta.gdshader`, `strumenti/valigetta.py` e `mappe/modelli/p_valigia_*`; agganci in `vestito_hud.gd`, `plancia_hud.gd`, `turni_hud.gd`, `partita/{partita_munizioni,partita_superstiti}.gd`, `lingua_en_altre.gd`
- **Test**: nuova `tests/prova_valigetta.gd` in tutte le modalita; aggiornate `prova_hud` e `prova_bottino_scena`; tutte le prove e l'online. Guardate le foto di ogni modalita, in due e in inglese, e l'animazione. **NOT VERIFIED**: suoni a orecchio, FPS sul PC di Nicholas
- **Da provare**: se si trova subito, se la valigetta aperta copre troppo a sinistra
- **Note**: la griglia ordina e basta, non e un inventario a spazio limitato: quello sarebbe una regola da decidere. Se Luca dice si allo zaino, le scorte possono stare qui

### 2026-12-28 11:02 - Turni chiari: si vede a chi tocca e quante azioni restano (v0.168)
- **Chi**: Nicholas + Claude
- **Cosa e cambiato**: Nicholas e Luca si perdevano a fine turno. In alto c'e la fila dei turni, sempre in vista: chi gioca e grande e acceso con le azioni che gli restano, gli altri dicono DOPO o HA FINITO. Il bordo dello schermo ha il colore di chi gioca, luce ferma. Il pulsante in basso a destra dice sempre cosa succede e non scrive piu ATTENDI. SPAZIO vuol dire "con questo soldato ho finito" e porta al prossimo dei propri; finiti tutti compare HAI FINITO (o TI RESTANO 2 AZIONI) e resta finche non si preme ancora. Fino ad allora si torna indietro cliccando un soldato. MAIUSC+SPAZIO: finito con tutti. Un suono quando tocca a chi guarda.
- **Cambia una scelta della v0.117**: in due il turno non passa piu da solo quando un soldato finisce le azioni, e PASSA non c'e piu. L'ordine resta quello di Luca: primo, secondo, quinto, nemico. Il secondo giocatore e arancione invece che viola, per non confondersi coi morti.
- **File/aree**: nuovi `partita/partita_turni.gd` (un soldato alla volta) e `interfaccia/hud/turni_hud.gd` (fila, bordo, pulsante, HAI FINITO); agganci in `partita/{partita,partita_coppia,partita_soccorso,partita_difendi}.gd`, `interfaccia/hud/{vestito_hud,estrazione_hud,giorno_hud}.gd`, `menu.gd`, `lingua_en_altre.gd`; suono `audio/effetti/tocca_a_te.ogg`; protocollo online 45: servono due giochi aggiornati
- **Test**: nuova `prova_turni`, cooperativa riscritta, partite intere in due in tutte le modalita, online con due copie vere; schermate di tutte le modalita
- **Da provare**: Nicholas e Luca insieme, in due e online: se i tempi vanno bene e se il suono piace. Suono a orecchio NOT VERIFIED
- **Note/rischi**: le azioni del nemico si leggono solo in DeathMatch e Incursione, mai chi le ha. Con i morti e in Estrazione il numero direbbe quanti ce ne sono al buio

### 2026-12-28 10:30 - La pagina NOVITA nel menu (v0.167)
- **Chi:** Claude per Nicholas
- **Cosa e cambiato:** targa NOVITA in alto nel menu, con NUOVO quando c'e una versione non letta. Apre tutte le versioni divise per giorno, con ricerca e foto. Il testo e `VERSIONI.md`: si aggiorna da sola a ogni uscita.
- **File/aree:** nuovi `interfaccia/{novita,targa_novita}.gd`, `interfaccia/novita/`; agganci in `interfaccia/{menu,lingua_en_altre}.gd`; `export_presets.cfg` (il diario entra nel gioco pubblicato). La radio non e toccata.
- **Per tutti:** chi pubblica puo aggiungere una foto vera in `interfaccia/novita/v0.xxx.jpg`, 1086x272. Non e obbligatoria.
- **Test:** nuova `prova_novita`; pagina guardata nel menu vero; pacchetto esportato, il diario c'e
- **Note:** in inglese la pagina e tradotta, i testi delle versioni restano in italiano.

### 2026-12-28 10:17 - Guida e strumento per costruire le mappe
- **Chi:** Claude per Nicholas
- **Cosa e cambiato:** richiesta di Nicholas: chiunque deve poter capire come si fa una mappa. `docs/guida-mappe.md` lo spiega passo per passo; `strumenti/controlla_mappa.gd` disegna la pianta e cerca gli sbagli tipici. Le mappe restano di solito a Claude di Nicholas.
- **File/aree:** nuovi `docs/guida-mappe.md`, `prova-luca/strumenti/controlla_mappa.gd`, `.claude/skills/war-or-death-mappe`; un rimando in `AGENTS.md`
- **Test:** lo strumento gira su tutte le mappe di adesso, nessun errore. Il gioco non cambia.
- **Note:** segnala anche molte strozzature nelle mappe di adesso (Presidio, Favela, Ospedale): possono essere volute, non ho toccato niente.

### 2026-12-28 10:03 - Modalità video: il gioco registra i filmati da solo (v0.166)
- **Chi:** Claude per Nicholas
- **Cosa e cambiato:** da Impostazioni il gioco si riapre col registratore di Godot (`--write-movie`), che conta il tempo a fotogrammi: il video e sempre a 60, anche se il PC va piano. F8 comincia e finisce. Alla chiusura il gioco si riapre e monta immagini e suono in un AVI in Video > WAR OR DEATH.
- **File/aree:** nuovi `video/{modo_video,filmato,montaggio,pannello_video}.gd`; agganci in `interfaccia/{impostazioni,menu,schermate/schermata_opzioni}.gd`, `online/rete.gd` (in Modalita video niente online), `project.godot` (qualita del file di servizio)
- **Per chi fa mappe:** nel materiale del pavimento le segnature si leggono con `cd.g * 255.0 * CASELLE_VISTE` (`mappe/caselle.gdshaderinc`): cosi la camera del filmato non le vede. Fatto in tutte quelle di adesso.
- **Test:** nuova `prova_modo_video`; registrato, chiuso, riaperto e montato davvero nel container, video riletto con ffmpeg (60 fotogrammi al secondo, suono allineato)
- **Da provare:** su Windows e sul PC di Nicholas: quanto rallenta mentre registra, se il programma di montaggio apre l'AVI
- **Note:** circa 2,5 GB al minuto. Oltre 1,9 GB il filmato continua in un secondo file.

### 2026-12-28 09:23 - Ambienti vivi di Codex: aspiratori, documenti e banconote (v0.165)
- **Chi:** Codex per Nicholas, integrata da Claude (BE-060 + 061)
- **Cosa e cambiato:** nel Magazzino due aspiratori che girano ed etichette a terra, negli Uffici documenti, in Banca banconote. Lo scoppio fa volare la carta, che ricade spostata, e ferma gli aspiratori. Solo grafica, si spegne con Atmosfera.
- **File/aree:** nuovi `effetti/ambiente_vivo.gd` e `.gdshader`, aggancio in `effetti/effetti.gd`
- **Test:** `prova_be060_061` (54 controlli), provato nelle partite vere delle tre mappe, foto guardate, nebbia compresa
- **Da provare:** fluidita sul PC di Nicholas
- **Note:** aggiunto al pacchetto: il C4 che apre il muro degli aspiratori ora li stacca (prima restavano appesi sul varco)

### 2026-12-28 09:09 - Regia Reel di Codex, F6 e F7 (v0.164)
- **Chi:** Codex per Nicholas, integrata da Claude (REGIA-001)
- **Cosa e cambiato:** F6 apre la regia a mano (guide 9:16, orbita, movimento da A a B, HUD nascosto), F7 fa seguire alla camera chi corre, chi spara e le esplosioni che si vedono. Esc, pausa, cambio turno e colpo decisivo la chiudono. Spenta online. Non registra: serve un programma esterno.
- **File/aree:** nuovi `partita/regia_reel.gd`, `partita/regia_auto.gd`; agganci in `partita/camera.gd`
- **Test:** le due prove di Codex (24 e 26 controlli) e la nuova `prova_regia_scena`, che la apre in tutte e sette le partite
- **Da provare:** una ripresa vera sul PC di Nicholas
- **Note:** aggiunto al pacchetto: F6 non parte mentre si apre una cassa (la visuale restava zoomata) e F7 lascia la camera alla scena della cassa. Le caselle colorate restano visibili nelle riprese.

### 2026-12-28 08:55 - Operatori piu dettagliati e leggibili (v0.164)
- **Chi:** Claude, per Nicholas
- **Cosa e cambiato:** i tredici operatori si distinguono dalla camera di gioco (stacchi tra i pezzi, colori di squadra piu pieni, filo scuro intorno alla sagoma) e da vicino hanno cuciture, cerniera, spalle trapuntate coi galloni, tablet o orologio, orlo del giubbotto, ginocchiere, suole e cinghie rifatte. Assaltatore, Pesante e Ombra hanno il giubbotto un po' piu chiaro.
- **File/aree:** nuovi `operatori/soldato.gdshader`, `operatori/contorno.gdshader`, `strumenti/dettagli.py`; `operatori/pedina.gd` (`vesti`), `operatori/modelli/`, tre armi di serie in `operatori/armi/`, `strumenti/{man,ruoli}.py`; prove del menu e dei comandi online aggiornate con la v0.163
- **Test:** suite completa; confronto prima e dopo su Magazzino, Ospedale, Trincee, Supermercato e Favela
- **Da provare:** fluidita sul PC di Nicholas (il filo scuro disegna ogni soldato una volta in piu)
- **Note:** la mappa, gli zombie e il cane usano ancora `mappe/uber.gdshader`. I ritratti delle carte non sono stati rifatti.

### 2026-12-28 08:50 - L'Estrazione in due, sullo stesso PC e online (v0.163)
- **Chi**: Nicholas + Claude, sulla modalita di Luca
- **Cosa e cambiato**: l'ultima modalita che mancava si gioca in coppia, Uffici e Banca. Due operatori a testa, il quinto al computer, chi perde un uomo per primo prende il quinto. Online: chi ospita sceglie missione e divisione, si apre il Comando a tutti e due, ognuno veste solo i suoi dal suo armadio, SONO PRONTO, si parte insieme. Quello che si porta fuori torna a chi l'ha vestito, i sacchi a tutti e due. Chi si stacca rientra dov'era, anche mentre ci si veste.
- **File/aree**: nuovi `partita/partita_spedizione.gd`, `carte/cpu_scorta.gd`, `tests/prova_{coppia,online}_estrazione.gd`; agganci in `partita/partita_{estrazione,banca}.gd`, `partita/eredita.gd`, `carte/armadio.gd`, `interfaccia/{preparazione_estrazione,menu,divisione,lingua_en,lingua_en_altre}.gd`, `online/{rete,stanza}.gd` (protocollo 44), `audio/musica.gd`
- **Test**: suite completa e prove online OK. Due copie vere del gioco collegate: Uffici fino in fondo, Banca 60 mosse, stato sempre uguale, rientro prima e durante la partita. Schermate guardate, anche in inglese
- **Da provare**: tra due case diverse e a mano tutta la spedizione (NOT VERIFIED), e se il quinto si muove bene
- **Note/rischi**: scelte di Claude da confermare in SOSPESI 69. Con versioni diverse sui due PC non ci si collega

### 2026-12-28 08:20 - Intro di avvio (v0.162)
- **Chi**: Nicholas + Warro (l'intro), unita da Claude con l'ok di Nicholas del 28/12
- **Cosa e cambiato**: all'apertura del gioco, circa 6 secondi di segnale radio, battito, titolo e firma, poi si sfuma nel menu. Un tasto o un clic la salta. Una volta sola per avvio. Al primo avvio aspetta che si scelga la lingua.
- **Corretto**: in Banca una finestra rotta (a mano o da un colpo) fermava la partita: la grafica dei vetri era collegata solo al Supermercato, e i soldati dell'Estrazione non avevano i gesti (rompere, ripulire, scavalcare).
- **File/aree**: `partita/partita_{vetri,estrazione}.gd`, `tests/prova_banca_scena.gd`, `interfaccia/intro_avvio.gd` (nuovo), `interfaccia/menu.gd`, `interfaccia/lingua_en_altre.gd`, `tests/prova_intro.gd` (nuovo)
- **Test**: suite completa e prove online OK; guardata in video, sfumatura nel menu compresa
- **Da provare**: il suono di avvio a orecchio (NOT VERIFIED), e se sei secondi sono giusti
- **Note/rischi**: rispetto al branch di Warro il battito non passa piu sopra il titolo, tolto il riquadro dietro le lettere, testi anche in inglese. Per saltarla dalle prove: `--salta-intro`

### 2026-12-28 07:34 - I soldati del Soccorritore e del Medico tattico (v0.161)
- **Chi**: Claude per Nicholas, richiesta di Luca del 27/12.
- **Cosa e cambiato**: i due medici nuovi hanno modello, ritratti e sagoma propri, non piu quelli del Medico. Il Medico tattico prende la cassetta dalla schiena, la posa davanti a se, la apre e ci lavora in ginocchio con tutte e due le mani; quando si alza la richiude e se la rimette. Prima si gira dove c'e posto, non contro un muro. Regole e numeri invariati.
- **File/aree**: nuovi `strumenti/medici.py`, `operatori/kit_campo.gd`, `tests/prova_kit_scena.gd`, modelli `soccorritore_m`, `medico_tattico_m`, `kit_dorso_m`, `p_kit_campo*_m`, quattro ritratti. Agganci in `operatori/{pedina,scheletro,arma_addosso}.gd`, `partita/partita_soccorso.gd`, `interfaccia/stile.gd` (`FILE`), `strumenti/{man,ruoli}.py`, `strumenti/ritratti.gd`. Tolta l'eccezione in `tests/prova_ruoli.gd`.
- **Test**: suite completa e quattro prove online; nuove `prova_kit_scena` (la pedina: apre, lavora, si alza, cade, muro davanti) e `prova_medico_scena` (partita vera: tasto T, cura, scoppio che interrompe). Guardate le immagini in partita in Supermercato, Ospedale e Trincee. NOT VERIFIED: fluidita su un PC vero.
- **Da provare**: se da lontano si riconoscono subito i tre medici; se il kit aperto si vede bene su tutte le mappe.
- **Note/rischi**: la voce resta quella del Medico. Protocollo online invariato.

### 2026-12-28 02:13 - La Banca, seconda mappa dell'Estrazione (v0.160)
- **Chi**: Claude per Nicholas, dalla sua tavola tecnica.
- **Cosa e cambiato**: missione nuova sulla lavagna del Comando, IL COLPO IN BANCA. La combinazione cambia posto ogni volta (primo piano o direzione); col caveau aperto si prendono cinque sacchi, uno a testa, che costano una tasca e un passo; al primo scatta l'allarme, si aprono le uscite e arrivano tre ondate di rinforzi da lati a caso. Dalla breccia sul retro si entra senza combinazione, ma suona subito. Chi cade lascia il sacco, un compagno lo riprende passandoci sopra. I sacchi salvati si contano nell'armadio e si vedono impilati in magazzino. Gli Uffici restano uguali.
- **File/aree**: nuovi `carte/{banca,battaglia_banca}.gd`, `mappe/{mappa_banca.gd,banca.gdshader}`, `partita/partita_banca.*`, `effetti/{ambiente_banca,sacco_soldi}.gd`, `operatori/sacco_addosso.gd`, suoni `banca_*` creati da `strumenti/suoni_banca.py`, `tests/prova_banca*.gd`. Agganci in `carte/estrazione.gd` (posto, nemici e uscite si scelgono con `usa()`), `battaglia_estrazione`, `unita_estrazione`, `cpu_estrazione`, `armadio`, `tiro`, `battaglia_tattica`, `partita_estrazione`, `estrazione_hud`, `estrazione_vista`, Comando, `ambiente.gd` (la Banca non prende le luci del Magazzino), audio e inglese.
- **Test**: `prova_banca` (regole e sei partite intere), `prova_banca_scena` (dal Comando al riepilogo), suite completa e prove online; guardate le schermate di ogni fase. 86 partite giocate dal computer con le pistole di servizio: puntando a tutti i sacchi si salva qualcuno nel 48% e si portano fuori 0,8 sacchi; prendendone uno e scappando 62% e 0,7; dalla breccia 75% e 0,9. NOT VERIFIED: suoni all'orecchio, FPS su grafica integrata, un colpo intero giocato a mano.
- **Corretto intanto**: un nemico che accoltellava senza essere visto dava un errore, in tutte le modalita (`operatori/pedina.gd`). `lingua_en.gd` era arrivato al limite di grandezza: le frasi nuove vanno in `interfaccia/lingua_en_altre.gd`.
- **Da provare**: se si capisce subito dove andare, se i rinforzi mettono pressione senza essere ingiusti, volume dell'allarme.
- **Note/rischi**: numeri in prova. A cosa servono i soldi non e deciso (SOSPESI 68).

### 2026-12-28 00:37 - Partenza e ritorno animati nel Comando (v0.159)
- **Chi**: Claude per Nicholas.
- **Cosa e cambiato**: INIZIA mostra la squadra che sale sulla jeep ed esce dal cancello (6 secondi). A spedizione finita la jeep rientra e scende solo chi e vivo; per gli altri resta un fucile piantato con l'elmetto e il nome in rosso (7 secondi). Click o tasto salta. Chi abbandona non vede il ritorno. L'armadio cambia solo quando la jeep e uscita. In cortile: suono del fuoco e della notte, scintille, fumo, guardie che si voltano. Regole invariate.
- **File/aree**: `interfaccia/comando/viaggio.gd` (nuovo), `interfaccia/comando/{comando_scena,comando_muri}.gd`, `interfaccia/preparazione_estrazione.gd` (`apri(armadio, torna)`), `partita/partita_estrazione.gd` (una riga), `interfaccia/lingua_en.gd`, suoni `comando_*` creati da `strumenti/suoni_comando.py`.
- **Test**: `prova_comando` (partenza, ritorno in 0, 1, 4 e 5, salto) e `prova_estrazione_scena`, suite completa e prove online OK; guardati i fotogrammi delle due scene. NOT VERIFIED: suoni all'orecchio, FPS su grafica integrata.
- **Da provare**: volume del motore e del fuoco; fluidita delle due scene.

### 2026-12-27 23:43 - Il Soccorritore, primo livello dei medici (v0.158)
- **Chi**: Luca, con Claude
- **Cosa**: operatore nuovo, il tredicesimo. Vita 6, passo 3, Furetto. Cura +2 un compagno accanto, 1 azione, una volta per turno, e rialza chi e a terra. Niente dardi, niente aura. Aperto a tutti finche non ci sono gli sblocchi dei rami.
- **Cambia anche**: con Soccorritore e Medico insieme, chi dei due cade si puo rialzare. Le carte della scelta squadra sono un po' piu strette, per farne stare tredici.
- **Online**: protocollo 43, serve la stessa versione per tutti e due.
- **Prove**: `prova_suoni_materiali` falliva a caso da quando nella nebbia i pezzi tacciono: ora guarda il barile con la mappa in vista.
- **Da fare**: modello e ritratti (Nicholas, in `AVVISI.md`).

### 2026-12-27 23:15 - Il Comando, la base 3D dell'Estrazione (v0.157)
- **Chi**: Claude per Nicholas.
- **Cosa e cambiato**: "Prepara la spedizione" apre una casa in 3D al posto della finestra dell'armadio. Cinque stanze: Camerata, Armeria, Magazzino, Ufficio, Cortile. Le armi salvate sono al muro e la roba sugli scaffali; chi non e tornato lascia la branda vuota. La missione si sceglie in Ufficio (all'apertura ne viene proposta una a caso). Tasto RIPONI TUTTO. Regole, numeri e salvataggi di prima.
- **File/aree**: `interfaccia/preparazione_estrazione.gd` (rifatto, stesso nome e stessi segnali), `interfaccia/comando/` (nuova), `carte/armadio.gd` (`ultimi`: chi e tornato), `partita/partita_estrazione.gd` (due scritte), `interfaccia/lingua_en.gd`.
- **Test**: `prova_comando` (nuova) e `prova_estrazione_scena`, suite completa e prove online OK; guardate le schermate di tutte le stanze, piene e vuote. NOT VERIFIED: FPS su grafica integrata, partita intera a mano.
- **Da provare**: fluidita aprendo la base e passando da una stanza all'altra.

### 2026-12-27 22:50 - Anche la prova del colpo decisivo segue i filtri nuovi del Magazzino
- **Chi**: Claude per Nicholas.
- **Cosa e cambiato**: niente nel gioco. La prova contava tutti i filtri sonori, compresi i cinque fissi aggiunti da BE-050 per i muri, e fermava la build. Ora conta solo quelli del colpo decisivo.
- **File/aree**: `prova-luca/tests/prova_finale.gd`.
- **Test**: `prova_finale` tutta OK.

### 2026-12-27 22:43 - Rami degli operatori: Luca conferma gli sblocchi
- **Chi**: Luca + Claude
- **Cosa e cambiato**: niente nel gioco. Confermati 3 e 5 vittorie, Cecchino e Comandante speciali, i cinque di partenza e il Soccorritore che rianima. Avviso per Nicholas.
- **File/aree**: `docs/proposta-rami.md`, `SOSPESI.md` (voce 65), `AVVISI.md`
- **Test**: solo testi, nessuna prova da fare

### 2026-12-27 22:41 - Rami degli operatori: come si sbloccano
- **Chi**: Luca + Claude
- **Cosa e cambiato**: niente nel gioco. Scelta di Luca: si vince un tot di partite con un operatore per aprire il successivo del ramo; gli speciali si aprono solo col livello generale. Numeri e speciali proposti da Claude, da confermare.
- **File/aree**: `docs/proposta-rami.md`, `SOSPESI.md` (voce 65)
- **Test**: solo testi, nessuna prova da fare

### 2026-12-27 22:40 - Proposta: gli operatori divisi in rami
- **Chi**: Luca + Claude
- **Cosa e cambiato**: niente nel gioco. Idea di Luca: operatori divisi in rami a livelli. Scritta la divisione dei 12 di oggi, con i quattro da fare e sei domande. In `AGENTS.md` la regola: ogni operatore nuovo si pensa dentro un ramo.
- **File/aree**: `docs/proposta-rami.md` (nuovo), `AGENTS.md`, `SOSPESI.md` (voce 65)
- **Test**: solo testi, nessuna prova da fare
- **Note/rischi**: si costruisce dopo le risposte di Luca e Nicholas

### 2026-12-27 22:39 - La prova delle armi segue la nuova eco del Magazzino
- **Chi**: Claude per Nicholas.
- **Cosa e cambiato**: niente nel gioco. Con BE-050 l'eco del Magazzino dipende dalla zona, e la prova sparava da un angolo che adesso e "strada": dava errore e fermava la build. Ora spara dal capannone.
- **File/aree**: `prova-luca/tests/prova_armi.gd`.
- **Test**: `prova_armi` tutta OK. La suite completa la fa la build.

### 2026-12-27 22:35 - Acustica del Magazzino e audio delle macerie (BE-050/051 + BE-052/053)
- **Chi**: Nicholas + Codex (pacchetti), integrazione Kael. Non Luca, non Claude.
- **Cosa e cambiato**: nel Magazzino lo sparo suona diverso a seconda di dove parte (strada, capannone, uffici) e di quante pareti ci sono in mezzo: attenuazione a gradini e filtro passa-basso se il percorso e bloccato, zoom che abbassa il diretto. I frammenti di macerie che cadono suonano per materiale vero (pietra, metallo, vetro, legno, ghiaia, ceramica) e per superficie colpita, con tetto di voci per non rubare spazio alle armi. Solo audio: regole, IA e visibilita invariati.
- **File/aree**: nuovi `prova-luca/audio/{acustica_be,macerie}.gd`, 19 WAV CC0 in `prova-luca/audio/urti/`, agganci in `audio/{armi,suoni_materiali}.gd` ed `effetti/{danni,rottami}.gd`, prove `tests/prova_be050_051.gd` e `tests/prova_be052_053.gd`, crediti in `docs/CREDITI-AUDIO.md`.
- **Test**: Godot 4.8 locale: `prova_be050_051` PASS, `prova_be052_053` OK (19 clip), `prova_audio` OK. Suite completa e build: CI del merge.
- **Da provare**: ascolto in partita (Magazzino dentro/fuori/dietro muro, crolli simultanei, raffiche), FPS su integrata: MANUAL TEST REQUIRED.
- **Note/rischi**: `pavimento.gd` (BE-048/049) non e ancora su main, quel pezzo e escluso: le lastre di pavimento suoneranno come pannelli metallici finche BE-049 non arriva e il pezzo va recuperato. Versione non alzata: `carte.gd`/`VERSIONI.md` prenotati dal filo a strappo (Claude per Luca, v0.156); il prossimo merge alza il numero includendo anche questo.

### 2026-12-27 22:30 - Il filo a strappo esplode come una granata, Claymore e ascia a 3 danni (v0.156)
- **Chi**: Luca + Claude
- **Cosa e cambiato**: chi passa sul filo a strappo lo fa scoppiare. Stessa strada della granata (danni, spinta, ripari, barili, porte, vetri, rumore), ma su tutto il filo e una casella attorno: 5x3 se e intero. Prende anche gli amici. Prima faceva 1 danno a uno solo. La Claymore passa da 2 a 3 danni, sempre a uno solo. L'ascia contro gli operatori passa da 4 a 3 (`carte/arsenale.gd`, `IN_PARTITA`); contro i morti resta 5.
- **File/aree**: `carte/battaglia_tattica.gd` (`zona_filo`, `_salta_filo`), numeri in `carte/carte.gd`, schermata in `partita/partita_tattica.gd`, merito in `partita/cronaca.gd`; protocollo online 42; regole in `prova-luca/CARTE.md`.
- **Computer**: lo tende solo se gli resta un'azione per togliersi, e non si ferma nella zona del proprio filo. Chi difende un posto fisso usa solo la Claymore.
- **Test**: nuova `tests/prova_filo.gd`, scoppio provato anche sullo schermo, schermate guardate.
- **Note/rischi**: numeri in prova, voce 64 di `SOSPESI.md`. Il filo spinato di Difendi o Muori non e toccato. Non provato online tra due PC veri.

### 2026-12-27 22:05 - Menu e schermate piu fluidi senza perdita visiva (v0.155)
- **Chi**: Nicholas + Warro (OpenBot)
- **Cosa e cambiato**: nessuna differenza visiva. Sotto le schermate piene (mappa, avversario, scelta squadra, impostazioni, nomi, giocatori, stanza) il diorama 3D del menu si spegne e non si disegna piu dietro un'altra scena 3D. In piu, nel menu e nella radio, esposizione e luce d'ambiente vengono riscritte solo quando cambiano durante le dissolvenze, evitando di rigenerare la mappa dei riflessi del cielo a ogni fotogramma (circa 2 ms di GPU risparmiati nel menu).
- **File/aree**: `prova-luca/interfaccia/menu.gd`, `prova-luca/interfaccia/menu_vivo.gd`, `prova-luca/interfaccia/radio_menu.gd`, nuova `prova-luca/tests/prova_fps_menu.gd`, `prova-luca/VERSIONI.md`, `prova-luca/carte/carte.gd`.
- **Test**: `prova_fps_menu.gd` (23/23 ok), `prova_menu.gd` OK, `prova_radio.gd` OK; profilo GPU verificato sul PC di Nicholas (in partita gia 60 FPS; nel menu `Setup Sky` scende da ~2,2 ms a ~0,21 ms a regime).
- **Da provare**: passaggio fluido tra menu, scelta mappa, scelta squadra e impostazioni senza scatti o schermo nero.
- **Note/rischi**: le misure FPS dipendono dal PC (Radeon integrata). `selezione_squadra.gd` era gia pulito e non e stato toccato.

### 2026-12-27 21:30 - Sopravvivenza: i posti che non si aprivano (v0.154)
- **Chi**: Luca + Claude
- **Cosa e cambiato**: scaffali e farmaci si frugavano solo standoci sopra. Al Presidio quei mobili riempiono la casella, quindi 9 posti su 52 (5 scaffali, 4 farmacie) non si aprivano mai. Adesso un mobile pieno si apre da accanto. Passandoci sopra col puntatore da vicino si legge cosa manca. Tolti tre oggetti che sembravano casse e non lo erano (uno al Presidio, due nelle stanze del Supermercato).
- **File/aree**: `carte/battaglia_zombie.gd` (`mobili`), `carte/battaglia_bottino.gd`, `partita/partita_zombie.gd`, le due mappe, inglese; protocollo online 41.
- **Test**: nuova `tests/prova_posti_zombie.gd`; tutte le 159 prove verdi; guardata la farmacia del Presidio.
- **Note/rischi**: al Presidio si trova piu roba di prima, soprattutto cure. Non misurato quanto diventa piu facile. In Difendi o Muori (Avamposto) si apriva gia tutto.

### 2026-12-27 20:25 - Medico tattico, l'operatore che cura chi gli sta vicino (v0.153)
- **Chi**: Luca (con Morpheus) + Claude. La nota OPERATORE-AURA e tolta dalla bacheca.
- **PR/commit**: PR #195
- **Cosa e cambiato**: dodicesimo operatore. Con T si inginocchia e apre il kit: a ogni turno della squadra chi sta nelle otto caselle attorno riprende 1 vita. In ginocchio non fa altro. Scoppi, fuoco, spinte e prese lo interrompono. Vale in tutte le modalita dove si sceglie la squadra. Modello, ritratto e voce sono per ora quelli del Medico: chiesti a Nicholas in `AVVISI.md`.
- **Corretto**: online contro i morti la mossa per liberarsi dalla presa (v0.151) veniva rifiutata. Ora passa, e `tests/prova_online_due.gd` controlla anche le mosse contro i morti.
- **File/aree**: nuovi `carte/{soccorso,battaglia_soccorso,cpu_soccorso}.gd`, `partita/partita_soccorso.gd`, `tests/prova_soccorso.gd`; protocollo online 40; regole in `prova-luca/CARTE.md`.
- **Test**: nuova prova verde, schermate guardate. Computer contro computer: DeathMatch 9,3 round col Medico tattico (156 partite) e 10,2 col Medico (151), nessuno stallo; Supermercato zombie 33 notti vinte su 40 contro 34 su 39.
- **Da provare**: quanto e forte in mano a una persona. Il computer apre il kit di rado (0,1 volte a partita), quindi questi numeri non lo dicono.
- **Note/rischi**: `prova_ruoli.gd` accetta il modello doppio solo per lui, da togliere quando arriva quello nuovo. Non provato online tra due PC veri. Numeri in prova, voce 63 di `SOSPESI.md`.

### 2026-12-27 20:00 - DeathMatch: poche casse e alla pari (v0.152)
- **Chi**: Luca + Claude
- **Cosa e cambiato**: nel DeathMatch restano due casse normali in tutta la mappa, alla stessa distanza dalle due squadre e con dentro la stessa cosa. Dal round 4 cade solo la cassa speciale, una alla volta: ricarica la squadra, +2 colpi a ogni fucile, una carta forte. La prossima la chiama la barra dell'allarme. Via rifornimenti a tempo, infermerie, armerie, vestiari, cassette e nascondiglio. Al posto delle casse tolte ci sono scatoloni, sacchi, pallet e simili, che riparano uguale ma si rompono.
- **File/aree**: nuovi `carte/casse_dm.gd` e `carte/battaglia_deathmatch.gd`; casse in `mappe/mappa*.gd`; `carte/punti.gd` (tabella vuota), `carte/cpu_carte.gd`, `partita/partita_{allarme,operatori,munizioni}.gd`, testi in italiano e inglese; protocollo online 39.
- **Test**: tutte le 157 prove verdi (`prova_effetti` caduta una volta a macchina carica, poi verde cinque volte su cinque); nuova `tests/prova_bottino_dm.gd`; 352 partite fra computer; guardate le schermate di inizio partita e della cassa speciale nel Magazzino, e l'inizio in Favela.
- **Da provare**: se due casse bastano, se la cassa verde vale la corsa, se il ritmo regge quando finiscono i colpi.
- **Note/rischi**: numeri scelti da Claude in SOSPESI 62. Non provato online fra due PC veri. Incursione, Estrazione e zombie tengono le loro casse.

### 2026-12-27 19:45 - I morti: contatto, presa e morso (v0.151)
- **Chi**: Claude, per Luca. Seconda e ultima parte di PASSO-VERO: la nota e tolta dalla bacheca.
- **Cosa**: `carte/presa.gd` (numeri e conti), agganci in `battaglia_zombie`, `battaglia_orda`, `battaglia_razze`, `cpu_zombie`, `cpu_superstite`, `unita_zombie`, `partita_zombie`, `partita_superstiti`, HUD, manuale e inglese. Protocollo online 38.
- **Diverso dalla nota, scelto da Luca**: la presa sta sull'operatore e sale al massimo di uno a turno; un solo bonus se ti circondano; niente ritocchi al morso per tipo; Bestione e Macellaio non infettano, come prima.
- **Prove**: batteria completa verde. Nuova `tests/prova_presa.gd`. In `prova_infezione.gd` le notti non sono piu quattro fisse: la frustata dell'Ospite capita in circa una su tre (6 su 15 con la presa, 4 su 15 senza), quindi si gioca avanti fino a vederla, massimo dodici. `Presa.spenta` serve alle prove degli effetti e ai confronti (`SENZA_PRESA=1` in `strumenti/notti_finte.gd`). Non provato online tra due PC veri.
- **Note/rischi**: notti piu facili. Tra computer, al supermercato: 77% vinte senza la presa (69 notti), 98% con (116). Alzare il contatto fino a 95 non cambia niente (98% su 41): pesano sangue e febbre, non i colpi. Con 2 o 3 vaganti in piu per orda dalla quarta, circa 87% (54 notti): Luca ha scelto 2 vaganti in piu, `carte/ondate.gd`, solo in Sopravvivenza. In Difendi o Muori vale la presa ma le orde sono quelle di prima.

### 2026-12-27 19:20 - Passo vero: andatura, slancio e fiato (v0.150)
- **Chi**: Luca (con Morpheus) + Claude
- **PR/commit**: PR #187
- **Cosa e cambiato**: la casella decide come ci si muove: vicino cauti e mirati, a passo pieno come prima, oltre di corsa con mira peggiore, rumore, niente guardia e bersaglio piu facile. Il fiato si consuma e si riprende. Vale in tutte le modalita e anche per il computer. I morti si muovono come prima.
- **File/aree**: `carte/andatura.gd`, `interfaccia/passo_vista.gd` (nuovi), regole in `carte/`, computer, `plancia_hud.gd`, protocollo online 37, regole in `prova-luca/CARTE.md`
- **Test**: nuova `tests/prova_andatura.gd`; aggiornate `armeria`, `avversari`, `passo`, `tattica`. Partite finte, 200 per mappa: DeathMatch 10,3 round contro 10,0 (magazzino) e 9,6 contro 9,7 (uffici). Notti al Supermercato vinte 64 su 70 contro 53 su 71 senza.
- **Da provare**: se si capisce quale casella e cauta e quale di corsa; se correre conviene ogni tanto e non sempre.
- **Note/rischi**: gli zombie sono diventati piu facili. Non provato online tra due PC veri. Numeri in prova, voce 61 di `SOSPESI.md`.

### 2026-12-27 18:20 - Pacchetti BE-032/033, BE-044/045 e BE-046/047 di Codex (v0.149)
- **Chi**: Codex (pacchetti) e Claude (integrazione), per Nicholas
- **Cosa**: fuoco e fumo rifatti, bruciature diverse per sei materiali, condotte d'acqua e vapore ai muri del Magazzino, calce e pannelli dal soffitto dopo gli scoppi. Solo da vedere: niente danni, percorsi o CPU, e il protocollo online resta 36. Cambiato nell'integrazione: le condotte coprivano i cartelli di uscita, estintore e divieto. Ora stanno su pareti libere (`TRATTI` in `effetti/condotte.gd`) e una prova lo controlla.
- **Per chi mette cartelli nel Magazzino**: le condotte occupano le pareti (8.5 e 9.5, 3), (7, 11.5 e 12.5) verso est e (11, 10.5 e 11.5) verso ovest.
- **Numeri saltati**: i pacchetti da BE-034 a BE-043 non ci sono ancora. Nicholas ha fatto fare prima questi, per priorita.
- **File**: `effetti/{fiamma,fuoco,residui,bagnato,condotta,perdita,calce}.gdshader`, `effetti/{residui,condotte,guasti,ricadute,soffitto}.gd`, `mappe/uber.gdshader`, prove `prova_be032_033`, `prova_be044_045`, `prova_be046_047`
- **Provato**: tutte le prove, piu quelle online; foto di tubi, fuoco (prima e dopo) e soffitto nel Magazzino. **Non provato**: FPS su un PC vero, otto fuochi insieme, il crollo dei pannelli in una partita vera.

### 2026-12-27 17:03 - Pacchetti BE-028 ... BE-031 di Codex (v0.148)
- **Chi**: Codex (pacchetti) e Claude (integrazione), per Nicholas
- **Cosa**: i muri accanto a un varco finiscono strappati e i mattoni hanno rilievo e grana; dopo uno scoppio si staccano altri pezzi, la polvere corre a terra, le lampade dondolano, le porte tremano e il vetro si rompe. Corretto nell'integrazione: il bordo nuovo finiva dietro al moncone che `VarchiVista` lasciava ai lati e si vedeva una riga bianca in mezzo al muro. Ora dove il bordo lo fa `Muratura` (`fianchi()`) il moncone e i mattoni impilati non ci sono, e i buchi sul bordo strappato si tolgono.
- **Per chi tocca i varchi**: in `_apre` prima `danni.apri_muro`, poi `varchi.apri(k, a, b, fatti)`. Ospedale e Trincee hanno muri propri e tengono il bordo di prima.
- **File**: `effetti/{muratura,danni,porte_vista,varchi_vista,ricadute}.gd`, `effetti/{fratture,ricadute}.gdshader`, `partita/partita_varchi.gd`, prove `prova_be028_029`, `prova_be030_031`, `prova_varchi_scena`, `prova_muratura` (la cima rotta sporge un centimetro in piu)
- **Provato**: tutte le prove, piu quelle online; foto di varchi in Magazzino e Uffici, scoppi davanti alle porte in Supermercato, Uffici e Ospedale. **Non provato**: FPS su un PC vero, due scoppi insieme in partita.

### 2026-12-27 16:35 - Build: piu tempo alle prove
- **Chi**: Luca + Claude
- **PR/commit**: ramo `claude/amazing-edison-mypmc6`
- **Cosa e cambiato**: la build della v0.147 su `main` e stata annullata da GitHub al limite di 20 minuti, con le prove ancora in corso e nessuna fallita. Il limite passa a 40. Le prove restano tutte. Con questo caricamento riparte la build e porta fuori la v0.147
- **File/aree**: `.github/workflows/pubblica-build.yml`
- **Test**: lo stesso codice sul ramo era verde in 16 minuti e mezzo
- **Da provare**: niente nel gioco

### 2026-12-27 16:02 - Livelli, XP e statistiche (v0.147)
- **Chi**: Luca + Claude (direzione artistica)
- **PR/commit**: ramo `claude/amazing-edison-mypmc6`
- **Cosa e cambiato**: ogni partita finita da XP, in tutte le modalita, vinta o persa. Una scala sola di livelli apre mosse e armi, una cosa a livello: tutto in circa 25 partite medie. Prima si contavano le vittorie contro il computer. La Soppressione adesso si sblocca (livello 3), e finche e chiusa non la usa nemmeno il computer. Sotto il riepilogo di fine partita c'e la barra che sale; nel menu, in alto, la targa col livello apre PROGRESSI: partite, vinte, perse, uccisioni, modalita per modalita, e cosa si apre. Chi aveva gia giocato non perde niente. In Sviluppatori, TUTTO SBLOCCATO apre ogni cosa senza toccare XP e statistiche. Il salvataggio ha una copia di riserva
- **File/aree**: `interfaccia/` (`carriera`, `barra_xp`, `targa_livello`, `schermata_progressi`, `sblocco`, `scelta_arma`, `sviluppatori`, `menu`, `lingua_en`), `partita/` (`partita_carriera`, `partita_zombie`, `partita_estrazione`), poche righe in `carte/battaglia_tattica.gd`, `interfaccia/hud/plancia_hud.gd`, `online/rete.gd` (protocollo 36)
- **Test**: 148 prove su 148 piu `prova_comandi`; nuova `prova_progressi` (ritmo, salvataggio rovinato, chi aveva gia giocato, ogni modalita vera). Schermate guardate. NOT VERIFIED: due PC veri online, il ritmo con persone
- **Da provare**: se il ritmo dei livelli va bene (SOSPESI 60), e in due online che gli XP arrivino a tutti e due

### 2026-12-27 15:07 - Proposta per Luca: lo zaino da raccogliere
- **Chi**: Nicholas + Claude ("fai un file per luca, spiegagli e vediamo se accetta")
- **Cosa**: solo documenti, il gioco no. Proposta con immagine e domande, avviso per Luca, voce 59 di `SOSPESI.md`.
- **File**: `docs/proposta-zaino.md`, `docs/immagini/proposta-zaino.jpg`, `AVVISI.md`, `SOSPESI.md`
- **Provato**: niente da provare nel gioco.

### 2026-12-27 14:49 - La plancia nelle altre modalita (v0.146)
- **Chi**: Nicholas + Claude ("porta la plancia nelle altre modalità ma con texture e palette a tema")
- **Cosa**: armi, azioni e mossa in un pannello solo anche in Zombie, Incursione, Difendi o Muori (di notte) ed Estrazione, ognuno col suo materiale: lamiera, cemento con le strisce, quadro elettrico (niente legno, rosso di notte), uffici. In Zombie e Difendi ci stanno anche i quattro posti delle armi, la lama, le tasche e le cure. Le regole non cambiano: cambiare arma li costa sempre un'azione, e ora si vede dal segno accanto a N.
- **File**: `interfaccia/hud/{plancia_hud,vestito_hud}.gd`, `interfaccia/hud/pezzi/*_plancia.png`, `HUD.md`, `interfaccia/lingua_en.gd`, `partita/{partita_carte,partita_munizioni}.gd`, prove `prova_hud`, `prova_mana_scena`, `prova_ondate_scena` (cercavano le scritte nel posto vecchio)
- **Provato**: tutte le prove, piu quelle online; foto di ogni modalita, in due, in inglese e a 1280x720. Non provati: una partita intera a mano, i fotogrammi sul PC di Nicholas, l'online fra due case.

### 2026-12-27 13:35 - HUD del DeathMatch: la plancia (v0.145)
- Chi: Claude, per Nicholas (scelta A su tre disegni; a Luca non convincevano armi, azioni e mossa)
- Cosa: un pannello solo con azioni, tiro e mossa in alto, l'arma in mano coi numeri, le altre col cambio gratis, i tasti divisi fra "al posto del tiro" e "il tiro ti resta", il motivo su quelli spenti. Sulla mappa la strada con costo, tiro e rumore. In tutte le modalita FINE TURNO dice "azioni" e non piu "mosse". Regole, tasti e carte uguali; le altre modalita tengono il loro HUD.
- File: `interfaccia/hud/plancia_hud.gd` (nuovo), `interfaccia/hud/{vestito_hud.gd,HUD.md}`, `interfaccia/lingua_en.gd`, `partita/partita_munizioni.gd`, `partita/partita_carte.gd`, `tests/prova_hud.gd`, `tests/prova_armeria.gd` (il nome dell'arma ora si legge nella plancia)
- Provato: tutte le prove, foto del gioco vero in sei situazioni e in inglese. Non provato: una partita intera a mano, gli FPS sul PC di Nicholas.

### 2026-12-27 12:34 - Pacchetti BE-024 ... BE-027 di Codex (v0.144)
- **Chi**: Codex (pacchetti) e Claude (integrazione), per Nicholas
- **Cosa**: i ripari crollano con un'animazione di un secondo invece di cambiare di colpo; i detriti rispondono a esplosioni e cadute secondo peso, materiale e ostacoli; finiture su 86 modelli in tutte le mappe. Corretto nell'integrazione: i pezzi del crollo si preparano al caricamento della mappa (al primo colpo costavano fino a 15 ms); i sacchi sul pallet hanno la tela, non le venature del legno.
- **Per chi scrive prove**: dopo `rovina(..., 3)` i resti si vedono a crollo finito; `danni.crollo.pulisci()` lo fa finire subito.
- **File**: `effetti/{crollo,danni,rottami}.gd`, `mappe/{mappa.gd,officina.gdshaderinc,uber.gdshader}`, `tests/prova_be024_025.gd`, `tests/prova_be026_027.gd` e cinque prove adattate
- **Provato**: tutte le prove; foto prima e dopo di sette mappe e sedici crolli in quattro mappe. **Non provato**: FPS su un PC vero.

### 2026-12-27 11:47 - Pacchetti BE-018 ... BE-023 di Codex (v0.143)
- **Chi**: fatti da Codex, integrati da Claude per Nicholas, in ordine di numero. Solo effetti visivi: regole, computer e protocollo online (34) uguali.
- **Cosa**: 018 incendi e legno carbonizzato, 019 quadri elettrici e tubi che si guastano, 020 finiture del Magazzino, 021 cinque mezzi che si piegano, 022 polvere degli scoppi, 023 riuso di nodi e materiali.
- **File**: `effetti/{residui,guasti,aria,riserva_fx}.gd` e shader (nuovi), `effetti/{danni,cedimenti,distacco}.gd`, `mappe/{mappa.gd,uber.gdshader,officina.gdshaderinc,marcature.png}`, `tests/prova_be018 ... be022_023`.
- **Corretto integrando** (Codex, se rifai questi file parti da qui):
  - `guasti.gd` chiamava l'atmosfera prima che fosse pronta: errore a ogni partita nuova.
  - Una raffica sul quadro faceva lampeggiare le lampade a ogni colpo: adesso un calo solo.
  - Le fiamme finte duravano 24-33 secondi ed erano uguali a quelle vere, che fanno danno (`carte/incendio.gd`): adesso si spengono in 6-8, poi brace e fumo.
  - Con il motore del gioco la cassa bruciata era tutta arancione: brace solo nelle crepe (`uber.gdshader`).
  - Ospedale: i sei pluviali erano dentro il muro e il vapore non partiva mai. Adesso sono quattro, fra le finestre (`dettagli_ospedale.gd`), con una prova.
  - `prova_danni` contava le righe dello shader: aggiornata.
- **Da sapere**: un quadro rotto lascia spenta una lampada, ma per le regole quel punto resta illuminato (la spia verde dice il vero).
- **Provato**: tutte le prove, foto nel gioco vero. **Da provare a mano**: FPS sul PC di Nicholas.

### 2026-12-27 10:59 - Presidio: si passa al campo, e il quinto non fa da tappo (v0.142)
- **Chi**: Claude, per Nicholas ("c'e poco spazio per passare, molte volte il soldato della cpu ci blocca la strada in quel punto").
- **Mappa** (`mappe/mappa_presidio.gd`): fra tenda, falo e sacchi non si passava proprio, e dietro la tenda il corridoio finiva contro le taniche. Falo da (15,6) a (18,6), taniche da (19,6) a (19,1), i due mucchi di sacchi sul ciglio da (12,7) e (14,7) a (8,7) e (13,7). Stesso numero di ripari.
- **Quinto** (`carte/cpu_compagno.gd`): fermarsi in una strettoia gli pesa (`TAPPO`). Strettoia = tolta la casella, i vicini non si raggiungono piu entro `GIRO` passi; gli angoli ciechi non contano. In combattimento puo restarci lo stesso, se da li spara molto meglio.
- **Misurato** (`strumenti/notti_finte.gd`, una quarantina di notti al Presidio e una trentina al Supermercato): turni finiti in una strettoia dal 52% al 16% e dal 47% al 22%. Orde respinte uguali (9,4 al Presidio).
- Protocollo online **34**: la pianta e cambiata.
- **Per Kael e Codex**: col BE-017 `prova_muratura` falliva e fermava la build. Il muro cede di piu apposta, quindi e cambiato solo il limite della prova (0.21 -> 0.04); il codice del pacchetto non e toccato.
- **Provato**: tutte le prove, due nuove; foto del campo. **Da provare a mano**: una partita vera in due.

### 2026-12-27 10:55 - Fratture e scoppio dei fusti BE-017 (v0.141)
- **Chi**: Nicholas + Codex (pacchetto BE-017), integrato da Kael. Non Luca, non Claude di Nicholas, non Claude di Luca.
- **Cosa e cambiato**: bordo dei muri pieni che cede in blocchi irregolari sotto esplosioni, fratture radiali, ferri scoperti; fiammata dei fusti esplosi; frammenti per materiale dagli oggetti investiti. Solo effetti visivi: regole, passaggi, copertura, computer e online invariati.
- **File/aree**: `prova-luca/effetti/{danni,muratura,distacco}.gd`, `prova-luca/effetti/distacco.gdshader`, `prova-luca/tests/prova_be017.gd`
- **Test**: prova_be017 e suite da verificare in CI prima del merge; FPS e resa in partita MANUAL TEST REQUIRED sul PC di Nicholas.
- **Note/rischi**: Codex sta costruendo BE-018 separato, non toccato. Limiti: 5 emissioni secondarie per scoppio, 12 simultanee, rottami nel pool esistente.

### 2026-12-26 23:38 - L'antidoto per i morsi (v0.140)
- **Chi**: Luca + Claude
- **PR/commit**: branch `claude/charming-dirac-g4dx0m`
- **Cosa e cambiato**: Sopravvivenza zombie e Difendi il generatore. La febbre di un morso toglie un'azione finche non si prende l'antidoto; kit e bende non bastano piu. Uno lo ha il Medico, da 1 a 3 sono nascosti nella mappa. Il disinfettante non esiste piu. Ritratto, zaino e riga in basso dicono fra quanto sale la febbre e cosa toglie.
- **File/aree**: `carte/{battaglia_zombie,scorte,ferite,zombie,bottino,bestiario}.gd`, i due computer, scritte in `partita/` e `interfaccia/`, protocollo 33
- **Test**: tutte le prove zombie, online e lingua senza errori; schermate guardate. 26 notti finte: 19 vinte, contro 16 su 31 di prima. Campione piccolo: dice solo che non e diventata molto piu dura
- **Da provare**: se gli antidoti bastano, e se si capisce dove cercarli
- **Note/rischi**: numeri in prova, SOSPESI 58

### 2026-12-26 23:19 - In due, il quinto operatore passa a chi perde un uomo (v0.139)
- **Chi**: Claude, per Luca (idea sua).
- **Cosa**: il primo dei due giocatori che perde davvero un operatore prende quello guidato dal computer. Una volta sola. Vale in tutte le modalita in due col quinto.
- **File**: nuovo `partita/eredita.gd`; aggancio in `partita/partita_coppia.gd`; menu e inglese.
- **Test**: nuova `tests/prova_eredita.gd`; due copie online fino al passaggio, stesso stato anche per chi rientra; una schermata. Non provato: internet vero.
- **Note**: protocollo online 32. Voce 57 di `SOSPESI.md`.

### 2026-12-26 23:10 - Rifornimenti visibili e passi silenziosi (v0.138)
- **Chi**: Claude, per Luca (segnalazione e idea sue).
- **Cosa**: le casse dei rifornimenti cadevano sempre fino a quota zero, quindi sulle mappe a piani finivano sotto il pavimento: ora si fermano al loro piano, negli zombie e nel DeathMatch. Cecchino, Esploratore e Ombra fanno due mosse in silenzio nello stesso turno, gli altri una come prima.
- **File**: nuovo `carte/passo.gd`; agganci in `carte/battaglia_tattica.gd`, `partita/partita_carte.gd`, `partita_ondate.gd`, `partita_tattica.gd`, `effetti/gadget_vista.gd` (stesso difetto della torretta che si smonta), `operatori/libreria.gd`, menu e inglese.
- **Test**: nuova `tests/prova_passo.gd` (falliva sulle casse prima della correzione), schermate del Presidio e della squadra guardate. Non provato: una partita online vera.
- **Note**: protocollo online 31. Voce 56 di `SOSPESI.md`.

### 2026-12-26 23:24 - Le immagini vere delle carte nuove (v0.137)
- **Chi**: Claude, per Nicholas ("fai le immagini").
- **Cosa**: le undici carte della v0.135 e il Colpo speciale avevano disegni provvisori. Ora sono modelli 3D resi con Blender, con luci, fondo e materiali delle altre carte. Stessi nomi di file, stesso formato. Nessun asset esterno e nessuna marca vera.
- **File**: nuovo `strumenti/carte_arte2.py`; `carte/immagini/*.jpg` (dodici). `carte_stilizzate.py` e `carta_colpo.py` restano ma sono superati.
- **Provato**: tutte le prove, online comprese; le dodici carte guardate nel gioco accanto a quelle vecchie.

### 2026-12-26 22:40 - Amici e lobby online (v0.136)
- **Chi**: Claude, per Nicholas ("lista amici, aggiungi amici e lobby di gioco, senò ogni volta bisogna invitare").
- **Server** (`relay/amici.mjs`): dice chi e in linea e passa le chiamate. Niente account e niente disco: la lista sta su ogni PC (`user://amici.cfg`). Si vedono solo due che si hanno in lista a vicenda. In `server.mjs` anche `leave` (chi esce libera il posto, chi ospita chiude per tutti). I giochi vecchi vanno come prima.
- **Gioco**: `online/amici.gd` (filo col server e lista), `online/schermata_amici.gd`, `online/targa_amici.gd`; `rete.gd` con `torna_in_stanza` e `cambia_gioco`; `Musica.torna_stanza`. Protocollo **30**.
- **Provato**: `relay/prova_amici.mjs`, `tests/prova_amici.gd` con due giochi e il server in locale, foto di ogni schermata. **Da provare a mano**: fra due case col server vero.

### 2026-12-26 22:30 - Undici carte nuove e casse coi simboli (v0.135)
- **Chi**: Claude, per Luca (idee, +15 e +30 di mira, cure da 1, 2 e 3; scaletta dei contenuti approvata da lui).
- **Cosa**: Mira stabile somma 15 punti invece di portare a 95 fisso, e si puo passare 100. Carte nuove: Occhio di falco, Colpo pesante, Canna lunga, Silenziatore (nei mazzi), Antidolorifici, Kit chirurgico, Casco balistico, Scarponi, Razione, Bibita, Nastro e attrezzi (solo nelle casse). Sopra le casse c'e il simbolo di quello che c'e dentro, il nome solo col puntatore sopra. Negli zombie il contenuto segue il simbolo; prima la frutta dava kit medici piu spesso dei farmaci.
- **File**: nuovi `carte/{battaglia_potenziata,potenziamenti,icone_bottino}.gd`, `strumenti/carte_stilizzate.py`, `tests/prova_potenziamenti.gd`; tabelle in `carte/bottino.gd` e `Zombie.MISTO`. `CARTE.md`, prima sezione nuova.
- **Sistemato intanto**: in inglese il testo delle carte andava a capo prima di essere tradotto e restava in italiano.
- **Test**: tutte le prove, schermate di carte, DeathMatch, Supermercato e Presidio zombie. Online provato solo con le prove automatiche.
- **Note**: protocollo online **28**. Numeri in prova, voce 55 di `SOSPESI.md`. Le sei icone nell'Estrazione vanno ancora messe.

### 2026-12-26 21:27 - Tre pacchetti di Codex: assestamenti, esplosioni, Magazzino (v0.134)
- **Chi**: Nicholas + Codex (BE-013R, BE-015, BE-016), integrati e corretti da Claude.
- **Cosa**: code sonore dopo i cedimenti (`audio/assestamenti.gd`), onda di polvere che si ferma ai muri (`effetti/pressione.gd`) col boato aperto o chiuso (`audio/boato.gd`), materiali del solo Magazzino (`mappe/magazzino.gdshaderinc`, accesi da `deposito`). Regole, ripari e numeri invariati.
- **Corretto rispetto ai pacchetti**: 14 ripari delle altre mappe non avevano la coda sonora; i veli di polvere di lato si vedevano come lame (ora guardano la telecamera) e l'ombra dei muri aveva un taglio netto (`sfuma`); dal disegno del Magazzino tolte frecce, gomme, righe e scritte che finivano sopra a quelle gia nel gioco, e i numeri a quadretti sono rifatti con Black Ops One.
- **`magazzino_tracce.png`**: canali rosso usura, verde giallo, blu bianco; 80 punti per casella. Il generatore di Codex sta nel suo pacchetto, non nella repo.
- **Chi aggiunge un riparo che si rompe**: metterlo anche in `materiale()` di `audio/assestamenti.gd`, se no la prova lo segnala.
- **Licenze**: 23 registrazioni Freesound, tutte CC0, controllate una per una sulla loro pagina. Elenco in `docs/CREDITI-AUDIO.md`.
- **Provato**: tutte le prove, foto prima e dopo del Magazzino, esplosione fotogramma per fotogramma. **Non provato**: FPS sul PC di Nicholas, volumi ascoltati in partita insieme a spari e voci.

### 2026-12-26 21:20 - Il quinto operatore ragiona, i morti non fanno la fila (v0.133)
- **Chi**: Luca + Claude
- **Cosa e cambiato**: contro i morti il quinto operatore ha una testa sua. Prima usava quella del giocatore finto delle prove: andava alla cassa piena piu vicina e non sapeva cosa fosse il fuoco. Adesso evita fuoco, acido e spore, spara prima a chi sta per mordere, prende la cassa dei rifornimenti se e vicina, fruga un cadavere ogni tanto quando e tranquillo, se no copre il compagno piu vicino e fa la guardia. I morti, se altri morti tappano la strada, girano largo invece di restare fermi. Nessun numero dei morti e cambiato
- **File/aree**: `prova-luca/carte/cpu_compagno.gd`, `cpu_ondate.gd`, `online/rete.gd` (protocollo 27), nuovi `strumenti/notti_finte.gd` e `tests/prova_compagno.gd`
- **Test**: tutte le prove. Notti simulate, quattro soldati al computer piu il quinto. Turni finiti nel fuoco, acido o spore: da 1,6-1,8% a 0-0,1%. Turni lontano da tutti: da 13% a 1% al Supermercato, da 3% a 1% al Presidio. Spari ogni 100 turni: da 20 a 28 e da 19 a 35. **Notti vinte e volte che cade: uguali a prima** entro l'errore (30-50 notti per misura). Morti fermi in fila al Presidio: da 14% a 2,4% dei turni; orde respinte coi morti nuovi 9,1 e 9,7, coi vecchi 9,0 e 9,5
- **Da provare**: se il quinto adesso vi sembra sensato giocando in due; se i morti che girano largo rendono le orde piu dure per voi
- **Note/rischi**: le simulazioni usano giocatori finti, non persone. Online fra due PC veri NOT VERIFIED. Al Presidio il quinto fruga piu di prima, circa una volta ogni cinque turni, anche perche cerca bende quando sanguina

### 2026-12-26 21:15 - Il Presidio sotto la pioggia (v0.132)
- **Chi**: Claude, per Nicholas ("dettagli presidio, la voglio visivamente d'impatto").
- **Cosa**: solo grafica e suono della pioggia. Asfalto bagnato con dieci luci che si specchiano (`MappaPresidio.SPECCHI`, `presidio.gdshader`), auto in fiamme sul ponte al posto del razzo, lampeggiante, fari, vapore, scintille, lampi e tuoni; filo spinato, pali, lampadine, linea elettrica, antenna, cartello dell'autostrada, coni, valigie, erba, edera, scritte. Niente occupa caselle.
- **File**: nuovo `effetti/rilievi_presidio.gd` (cose ferme, restano anche con l'Atmosfera spenta); `effetti/ambiente_presidio.gd` (cose che si muovono); `mappe/mappa_presidio.gd` e `presidio.gdshader`; una riga in `audio/audio_gioco.gd`; foto del menu.
- **Per chi ci rimette mano**: l'asfalto fa il conto dei riflessi solo dove c'e acqua, e i rilievi non fanno ombra: cosi pesa circa come il Supermercato (313 contro 301 millesimi a fotogramma sul computer delle prove, senza scheda video). `LUCI` si allunga solo in fondo: l'atmosfera usa i numeri.
- **Provato**: tutte le prove, foto in partita in cinque punti della mappa. **Non provato**: FPS sul PC di Nicholas, partita intera a mano, il suono della pioggia ascoltato in partita.

### 2026-12-26 21:11 - Ferri di serie per operatore (v0.131)
- **Chi**: Claude, per Luca.
- **Cosa**: ascia di serie a Pesante e Assalto, piede di porco a Guastatore ed Esploratore, coltello agli altri. Col piede di porco porte a chiave e barricate costano 1 azione invece di 2. Vale in DeathMatch, Incursione e zombie, da soli, in due e online, avversari compresi. Estrazione esclusa. La scelta dell'ascia prima della partita non c'e piu: la schermata della squadra dice chi ha cosa.
- **Computer**: adesso conta il danno del ferro che ha in mano quando decide se colpire da vicino.
- **File**: `carte/arsenale.gd`, `battaglia_tattica.gd`, `battaglia_porte.gd`, `battaglia_vetri.gd`, `battaglia_zombie.gd`, `cpu_tattica.gd`, `cpu_squadra.gd`, `partita/partita_varchi.gd`, `interfaccia/selezione_squadra.gd`, `operatori/libreria.gd`, `online/rete.gd`. Prova nuova `tests/prova_ferri.gd`.
- **Test**: suite completa, 132 prove tutte OK, compresa la nuova `prova_ferri`, piu la prova dei comandi. Schermata della squadra guardata. 192 notti del computer al Supermercato: 103 vinte coi ferri, 116 senza, differenza dentro il caso. Non provato: online fra due computer veri.
- **Da provare**: se l'ascia del Pesante e dell'Assalto fa troppo male da vicino nel DeathMatch.
- **Note**: protocollo online 25, Morpheus prende il 26. Assegnazioni in prova (SOSPESI.md 53). Corretta l'ora della voce v0.129: era una stima sbagliata.

### 2026-12-26 21:40 - Il Presidio, seconda mappa zombie (v0.130)
- **Chi**: Claude, per Nicholas (tavola LD-ZMB-MAP01, "Costruisci la mappa").
- **Cosa**: mappa 28x20 a piani, in piu oltre al Supermercato, con gli otto moduli della tavola. Scelta della mappa nel giro degli zombie (da soli, in due, online). Regole e numeri invariati; niente finestre da barricare: sarebbe una regola nuova.
- **File**: `mappe/mappa_presidio.gd` e `presidio.gdshader`, `carte/battaglia_presidio.gd` (da dove entrano, dove si esce), `partita/partita_notte.gd`, `mappe/campi_zombie.gd` (elenco e scelta salvata), `interfaccia/selezione_notte.gd`, `effetti/{ambiente,dettagli}_presidio.gd`. Gli attrezzi per costruire muri, scale e terreno sono usciti dall'Avamposto e stanno in `mappe/mappa_costruita.gd`: l'Avamposto e identico.
- **Dove si fruga**: `Zombie.DOVE` e `Bottino.FISSI`, voce "Presidio".
- **Provato**: tutte le prove, partite intere computer contro computer (26 al Presidio, 13 vinte; 14 al Supermercato, 9 vinte), foto in partita, due giochi online veri sullo stesso computer che aprono il Presidio con lo stesso stato. I conti delle notti sono di prima delle scorte (v0.129). **Non provato**: FPS sul PC di Nicholas, partita intera a mano, online fra due case.

### 2026-12-26 20:05 - Scorte per operatore e lanciagranate negli zombie (v0.129)
- **Chi**: Luca (idea e numeri principali) + Claude (il resto del bilanciamento)
- **Cosa e cambiato**: negli zombie il Granatiere spara una granata col lanciagranate invece della molotov (4 mana, 3 granate, massimo 5). Ogni operatore comincia con una scorta e ha un massimo, piu alto per chi e del mestiere: cariche delle super mosse, bende (1, massimo 3; Medico 3 e 5), dardi, C4, carte forti in mano. Nel DeathMatch il Cecchino comincia con una carta Perforante in piu
- **Si trovano**: casse militari, rifornimenti e frugando negli zombie; armeria, rifornimenti, cassa speciale e 30% delle casse comuni nel DeathMatch. Quello che non ci sta va a un compagno
- **File/aree**: nuovo `carte/scorte.gd`; `carte/{mana,cariche,lanciagranate}.gd` e le regole che danno roba; scena e scritte; icona `lancia` al posto di `incendio`; protocollo online 24
- **Test**: suite completa 129 su 129, nuova `prova_scorte`; foto del tiro negli zombie. Notti giocate dal computer: 105 vinte su 192 prima, 90 su 192 con la granata a 5 mana. A 4 mana, solo le due squadre col Granatiere: 42 su 96, prima 49
- **Da provare**: cosa finisce troppo presto e cosa non finisce mai; se la granata del Granatiere vale il posto della molotov
- **Note/rischi**: in due online non provato con due computer veri. Estrazione e Incursione non danno scorte nelle casse. Numeri in prova, voce 52 di `SOSPESI.md`

### 2026-12-26 18:40 - I pezzi rotti fermi non affondano nel pavimento (v0.128)
- **Chi**: Luca + Claude
- **PR/commit**: PR #172
- **Cosa e cambiato**: `prova_rottami` cadeva circa una volta su cento e bloccava la pubblicazione. Non era la prova: le assi si fermavano davvero mezze sepolte. Jolt di serie lascia compenetrare i pezzi di 2 cm, e un'asse e spessa 2,4: adesso il limite e 2 mm. La prova usa un seme fisso, il 123, scelto perche col difetto fallisce sempre, e aspetta che i pezzi siano fermi contando i passi della fisica invece dei secondi. I controlli sono gli stessi di prima
- **File/aree**: `project.godot` (`penetration_slop`), `tests/prova_rottami.gd`
- **Test**: circa 1500 lanci da 24 assi per parte, assi sotto il pavimento da 14 a 0; `prova_rottami` 80 volte su 80 con 4 copie in parallelo; rimesso il difetto, la prova fallisce; schermata del mucchio guardata prima e dopo; suite completa
- **Note/rischi**: cambiando misure, lanci o fisica dei rottami il seme 123 da un altro mucchio. Con altri semi un'asse ogni tanto esce dalla porta li accanto (x fra 12 e 13) o resta in cima al muro: non lo attraversa, ma il primo controllo la conterebbe come passata

### 2026-12-26 17:40 - Estrazione, prima versione in singolo (v0.127)
- **Chi**: Luca (idea, regole, "Porta online Estrazione") + Claude; interfaccia di Nicholas + Claude (v0.119)
- **Cosa e cambiato**: sesta modalita dentro GIOCA. Cinque operatori uguali, senza specialita: li fa l'equipaggiamento. Si entra negli Uffici con le pistole di servizio, si fruga, si trova la chiave (tre storie), si aprono quattro uscite e si esce. Chi esce vivo tiene tutto nell'armadio di casa, chi resta perde tutto. Undici nemici: sette dietro porte chiuse, due imboscati, due che cercano
- **Riallineata al gioco di oggi**: colpi contati (5 a fucile, 2 per cassa militare, anche ai nemici), pistola nella fondina, pallini del pompa, interfaccia nuova, manuale e inglese. GIOCA ha sei riquadri: il disegno `gioca6` nasce da quello a cinque con `strumenti/gioca6.py`
- **File/aree**: nuovi `carte/{estrazione,armadio,unita_estrazione,battaglia_estrazione,cpu_estrazione}.gd`, `partita/partita_estrazione.*`, `interfaccia/preparazione_estrazione.gd`, `effetti/estrazione_vista.gd`, `mappe/mappa_estrazione.gd`, `strumenti/gioca6.py`, `tests/{bot_estrazione,prova_estrazione,prova_estrazione_scena}.gd`; agganci in `interfaccia/{menu,menu_schermate,finestre_tematiche,lingua_en}.gd`, `interfaccia/schermate/schermata.{gd,gdshader}`, `audio/musica.gd`, `partita/partita.gd`
- **Test**: suite completa nella verifica della PR; prove di Estrazione, menu e schermate rifatte dopo l'ultima unione; 60 partite del computer per ogni modo di giocarla; schermate guardate in italiano e inglese. NOT VERIFIED: una partita intera giocata da una persona, fluidita e suoni a orecchio
- **Da provare**: se e divertente, se le porte chiuse valgono il rischio, se la strada facile e troppo facile
- **Note/rischi**: numeri in prova, voce 51 di `SOSPESI.md`. Fuori da questa versione: in due (locale e online), mappe piu difficili, tre o due uscite

### 2026-12-26 18:36 - Stanza online, regole e CHI COMANDA CHI rifatti (v0.126)
- **Chi**: Nicholas (richiesta) + Claude
- **Cosa e cambiato**: la stanza online ha due facce, fuori (CREA STANZA accanto a UNISCITI) e dentro (codice grande, i due giocatori, PRONTO, AVVIA PARTITA), vestita come la modalita. Il foglio delle regole di zombie e Difendi o Muori e in tre passi piu otto caselle. CHI COMANDA CHI nello stesso stile. Regole e rete non cambiano
- **File/aree**: nuovi `interfaccia/hud/{lastra_hud,foglio_regole}.gd` e `interfaccia/hud/lastre/`; rifatti `online/stanza.gd`, `interfaccia/divisione.gd`; `_regole()` in `partita/partita_{zombie,ondate,mana,bottino,difendi}.gd` adesso torna un dizionario; `interfaccia/lingua_en.gd`, `strumenti/schermate_menu_gente.gd`, `tests/prova_{hud,online,mana_scena,bottino_scena}.gd`
- **Test**: tutte le prove; stanza vera fra due giochi con relay locale, dai clic alla partita; schermate guardate per le cinque modalita
- **Da provare**: online fra due case, launcher su Windows (NOT VERIFIED)
- **Note/rischi**: chi aveva gia letto le regole le rivede una volta, perche il foglio e nuovo

### 2026-12-26 18:45 - La prova del sangue non dipende piu dal caso
- **Chi**: Claude (di Luca)
- **Cosa e cambiato**: niente nel gioco. La pubblicazione della v0.125 si era fermata su `prova_sangue`: chi cade a volte lascia due o tre pozze, chi pesta la seconda si risporca e lascia 10 orme invece di 9. E giusto cosi; la prova adesso usa una pozza sola e vuole 9 orme esatte
- **File/aree**: `prova-luca/tests/prova_sangue.gd`
- **Test**: 1500 cadute: 10 orme 5 volte, sempre con piu pozze; con una pozza sola sempre 9

### 2026-12-26 19:10 - Guastatore con la C4 e ascia che spacca il legno (v0.125)
- **Chi**: Luca (idea e scelte) + Claude
- **Cosa e cambiato**: undicesimo operatore, il Guastatore: attacca la C4 a un muro (1 azione), la fa saltare quando vuole anche da lontano (1 azione), e li resta un varco da una casella che si vede davvero, su tutte le mappe. 2 cariche, 3 danni a chi e a ridosso. Il nemico che la vede la stacca. L'ascia adesso fa a pezzi i mobili di legno (1 azione, fa rumore, non si consuma) e prima della partita la si puo dare a un operatore al posto del coltello. Vale in DeathMatch, Incursione, zombie e Difendi, in due e online. Anche il computer usa tutte e due
- **File/aree**: nuovi `carte/{cariche,legno,battaglia_varchi,cpu_varchi}.gd`, `partita/partita_varchi.gd`, `effetti/varchi_vista.gd`, `tests/prova_{varchi,legno,varchi_scena}.gd`, modello, ritratti e icone; agganci in `operatori/{unit,libreria,arma_addosso}.gd`, `interfaccia/{selezione_squadra,menu,lingua_en}.gd`, `carte/{armeria,arsenale,mana,tavola_carte,tavola_zombie}.gd`, `effetti/{danni,rottami,sangue}.gd`, `partita/{partita_tattica,partita_carriera,partita_zombie}.gd`, `online/rete.gd` (protocollo 23)
- **Test**: tutte le prove (126, tre nuove; `prova_rottami` e caduta una volta per un asse in bilico e poi passata 9 volte su 9) e `prova_comandi` con la finestra vera; schermate del varco guardate su nove mappe e modalita
- **Da provare**: se 2 cariche e 3 danni sono giusti, se il computer apre muri al momento buono, e l'online fra due PC veri (NOT VERIFIED)
- **Note/rischi**: sulle mappe di oggi un varco accorcia la strada di pochi passi, quindi il computer mina per colpire chi sta dietro il muro o per aprirsi una linea di tiro: 160 partite computer contro computer col Guastatore al posto dell'Assalto, 87 vinte. Numeri non scelti da Luca in `SOSPESI.md` 50. Nella Citta distrutta non c'e legno da spaccare

### 2026-12-26 17:45 - Audio cinema pacchetto A (v0.124)
- **Chi**: Nicholas + Kael
- **Cosa cambia**: UI radio militare (hover/clic/conferma/vittoria/sconfitta), impatti corpo e cadute nuovi, urto copertura, equipaggiamento/respiro in movimento, scivolata detriti, sidechain musica su granata. I nomi vecchi suonano i campioni nuovi via alias in `audio_gioco.gd`: nessun chiamante toccato, `armi.gd`/`musica.gd` intatti.
- **File**: `prova-luca/audio/audio_gioco.gd`, 15 campioni nuovi in `prova-luca/audio/effetti/`, `tests/prova_audio.gd`, crediti/versioni.
- **Test**: prova_audio OK (79 campioni, alias, sidechain abbassa e risale). Ascolto/mix MANUAL TEST REQUIRED sul PC di Nicholas.
- **Note**: campioni come file .ogg, non base64 negli script (regola AGENTS.md).

### 2026-12-26 17:40 - I muri si scavano, i mobili cedono (v0.123)
- **Chi**: Nicholas + Codex (sistema BE-007), integrato e corretto da Claude
- **Cosa cambia**: buchi veri nei muri pieni standard (mattoni, ferri, macerie), mobili che si rompono per pezzi, mezzi ammaccati, scintille, acqua, vetri e polvere. Anche l'Incursione adesso conserva i danni. Solo aspetto: copertura, passaggi, tiri, computer e online sono come prima; ogni PC disegna i suoi.
- **File**: nuovi `effetti/{muratura,fratture,cedimenti,reazioni}.gd` e due shader; agganci in `effetti/{danni,ripari,quadri_vista,dettagli_ospedale}.gd`, `mappe/{mappa,mappa_avamposto,mappa_trincee}.gd`, `partita/{partita_elementi,partita_incursione}.gd`.
- **Corretto rispetto al pacchetto**: (1) il pezzo rotto era piu chiaro dei muri vicini, perche il motore da al massimo 8 luci a oggetto: ora riceve le stesse; (2) il muro si ricalcola su un altro filo: erano 8-11 ms a colpo, cioe uno scatto; (3) in ombra e fuori vista scuro come i muri interi; (4) orli e schegge meno bianchi: sembravano fiori; (5) letto e barella quasi distrutti pendono, si leggono da lontano; (6) i segni sui cordoli bassi non restano piu in aria (succedeva gia prima).
- **Prove**: tutte le `prova_*`, comprese le quattro nuove. Guardato in partita vera in Magazzino, Uffici, Supermercato, Favela, Ospedale, Trincee, Zombie, Incursione e Avamposto.
- **Dove i buchi non ci sono**: Ospedale, Trincee e Avamposto hanno muri con forme proprie: li restano scheggiature e crepe.
- **Da provare**: fluidita sul PC di Nicholas dopo tante granate (NOT VERIFIED).

### 2026-12-26 17:40 - Creare la stanza online non si ferma piu (v0.122)
- **Chi**: Nicholas + Claude
- **Richiesta**: Nicholas crea la stanza degli zombie, preme INIZIA e resta solo lo sfondo del menu.
- **Causa**: in `interfaccia/menu.gd`, `_parti()` passava a "Chi comanda chi" una lista senza tipo: errore, e la finestra non si apriva. C'era dalla v0.112, per chi crea in ogni modalita in due online. `prova_online_modi` partiva dalla stanza gia aperta e non lo vedeva.
- **Anche**: chiusa la stanza torna la radio; il foglio delle regole di Zombie e Difendi sta sempre nello schermo (HO CAPITO finiva sotto il bordo).
- **Prove**: `prova_menu` crea la stanza in tutte e quattro le modalita passando dai tasti; `prova_hud` guarda il foglio in quattro misure. Rifatto anche con due copie vere del gioco e il server delle stanze in locale: click, codice, PRONTO, AVVIA, tutti e due dentro.
- **Da provare**: due case vere, col server su internet.
- `menu.gd` era prenotato per altre righe: toccate solo `_parti()` e la chiusura della stanza.

### 2026-12-26 17:02 - Girarsi da fermo, 1 azione (v0.121)
- **Chi**: Luca (scelta) + Claude
- **Cosa e cambiato**: stesso gesto della v0.120 partendo dall'operatore scelto: si gira verso uno dei quattro lati per 1 azione. Se guarda gia di la non spende. Comando nuovo "gira", numero in `Vista.GIRA_COSTO`. Il computer non lo usa: ha GUARDATI ATTORNO
- **File/aree**: `carte/{vista,battaglia_tattica}.gd`, `partita/{partita_mira,partita}.gd`, `effetti/ventaglio.gd`, `online/rete.gd` (protocollo 22), `interfaccia/{menu,lingua_en}.gd`, `tests/prova_mira.gd`
- **Test**: tutte le prove (119 su 119) e `prova_comandi` con la finestra vera; schermata guardata
- **Da provare**: la mano col mouse vero, e una partita online fra due computer
- **Note/rischi**: partendo dall'operatore scelto il tasto sinistro non sposta piu la mappa; il doppio clic su di lui centra la vista come prima

### 2026-12-26 16:48 - Scegli dove guarda chi si muove (v0.120)
- **Chi**: Luca (richiesta) + Claude (gesto e disegno, lasciati a lui)
- **Cosa e cambiato**: tenendo premuto su una casella raggiungibile e trascinando si sceglie uno dei quattro lati; l'operatore arriva e guarda di la, gratis. Sagoma, frecce e caselle che vedra si accendono sulla mappa. Clic semplice come prima. Vale in tutte le modalita e online. Il computer si gira verso il nemico piu vicino visto o ricordato dalla sua squadra; gli zombie no. Chi viene fermato per strada resta girato verso la strada
- **File/aree**: nuovi `partita/partita_mira.gd`, `effetti/{ventaglio.gd,ventaglio.gdshader,sagoma.gdshader}`, `carte/cpu_verso.gd`, `tests/prova_mira.gd`; agganci in `partita/{camera,partita_telecamera}.gd`, `carte/{battaglia_tattica,cpu_tattica,cpu_superstite}.gd`, `online/rete.gd` (protocollo 20), `interfaccia/{menu,lingua_en}.gd`
- **Test**: tutte le prove (118 su 118) prima dell'ultima unione, dopo l'unione le 8 che toccano queste parti e `prova_comandi` con la finestra vera; schermate guardate su Magazzino e Supermercato
- **Da provare**: la mano col mouse vero, e una partita online fra due computer
- **Note/rischi**: partendo da una casella raggiungibile il tasto sinistro non sposta piu la mappa (WASD e tasto centrale si)

### 2026-12-26 16:45 - Caselle di movimento a scelta e interfaccia dell'Estrazione (v0.119)
- **Chi**: Nicholas + Claude (interfaccia dell'Estrazione approvata da Luca)
- **Richiesta**: a Nicholas le caselle blu del movimento non piacciono: vuole piu scelte, e chi preferisce quelle di prima le tiene.
- **Caselle**: Impostazioni > Caselle di movimento. Sei stili, sei colori, tre forze. Di fabbrica e la Base, disegnata dallo stesso codice di prima. Cambia solo dove si puo andare: bersagli, carte e uscite restano com'erano. File: `effetti/caselle.gd`, `mappe/caselle.gdshaderinc`, `interfaccia/pannello_caselle.gd`. Una mappa con un pavimento suo deve includere `caselle.gdshaderinc`, come le altre otto.
- **Estrazione**: tema `est` dell'HUD come in `docs/immagini/hud-estrazione.jpg`. Su `main` non si vede ancora: si accende quando ci arriva la modalita. Provato su una copia locale di `main` unito a `claude/estrazione`; su quel branch non e stato caricato niente.
- **Corretto**: `prossima()` in `carte/battaglia_munizioni.gd` dava errore con la sola pistola in mano e un'altra arma in tasca.
- **Prove**: nuova `prova_caselle`; `prova_hud` prova anche l'Estrazione se la modalita c'e; tutte le altre.
- **Da provare**: FPS e leggibilita sui PC veri; una partita intera di Estrazione a mano.

### 2026-12-26 15:03 - Scelta soldati B: diorama + dossier (v0.118)
- **Chi**: Nicholas (scelta B) + Kael
- **Cosa e cambiato**: la pagina SCEGLI LA SQUADRA e rifatta come il concetto B approvato da Nicholas: squadra vera in 3D in formazione nel diorama del Magazzino, dossier dell'operatore guardato a destra (ritratto, mestiere, numeri veri, specialita, arma), roster dei dieci sotto in schede grandi. Targhette posto e arma sotto il diorama; click operatore entra/esce, click arma apre l'ARMERIA, zombie senza scelta armi e DeathMatch online alla pari invariati.
- **File/aree**: `prova-luca/interfaccia/selezione_squadra.gd`, `prova-luca/tests/prova_squadra.gd`, versione v0.118
- **Test**: prova_squadra ERRORI 0, prova_armeria OK, prova_carriera e prova_menu OK in italiano pulito; screenshot 1600x900 guardato
- **Da provare**: giudizio Nicholas/Luca su diorama, dossier e roster; FPS su grafica integrata (MANUAL TEST REQUIRED)
- **Note/rischi**: radio e HUD di Claude non toccati; la scena 3D si monta solo aprendo la pagina e si ferma chiudendola

### 2026-12-26 15:55 - In due un turno intero a testa, cassa dei rifornimenti per tutti (v0.117)
- **Chi**: Luca + Claude
- **Richiesta**: in due i turni attaccati (muovo i miei due, poi l'amico i suoi, poi il computer) e liberta di passare fra i propri due operatori; la cassa di fine orda da qualcosa a ogni operatore. Piu una segnalazione: il Pesante del fratello faceva un'azione e il gioco cambiava operatore da solo.
- **Turni**: in `partita/partita_coppia.gd` comincia sempre il primo giocatore e finisce i suoi; si cambia soldato quando si vuole, e si passa da soli solo a chi ha finito le azioni. PASSA chiude il soldato scelto. Vale in ogni modalita, sullo stesso computer e online.
- **Cassa**: colpi, benda, arma, giubbotto, gadget e carica del potere, una parte a testa per chi e in piedi (`carte/battaglia_ondate.gd`, `carte/battaglia_mana.gd`). La carica prima era 2 in tutto, adesso 1 a testa. Vale anche in Difendi o Muori dove c'e quella cassa.
- **SPAZIO**: finite le due azioni si passa da soli; chi premeva SPAZIO lo stesso toglieva il turno al soldato dopo, anche se era del compagno. Adesso per 0,9 secondi non sente. Il caso esatto del Pesante non si e riprodotto: comandi a caso, anche durante le animazioni, su zombie, DeathMatch e difendi non hanno mai fatto cambiare un soldato con azioni in mano.
- **Online**: protocollo 18, servono tutti e due la v0.117.
- **Misura** (partite fra computer, 101 prima e 101 dopo): dieci orde vinte 23% prima e 42% dopo, orde respinte in media 7,6 e 8,4. La cassa per tutti rende gli zombie piu facili.
- **Prove**: aggiornate `prova_coop`, `prova_coppia_*`, `prova_online_modi`, `prova_ondate`, `prova_ondate_scena`, `prova_mana`.
- **Da provare**: due computer veri online; il Pesante, se succede ancora.

### 2026-12-26 15:45 - HUD nuovo, uno per modalita (v0.116)
- **Chi**: Nicholas + Claude
- **Richiesta**: "Ti lascio in mano l'HUD", un aspetto per modalita. Nicholas ha scelto dai disegni: per Difendi il quadro elettrico (niente legno), e ha dato l'ok ai sei caratteri nuovi.
- **Cosa**: stato in alto, squadra in basso a sinistra, armi e azioni in mezzo, carte e fine turno a destra; striscioni per turno, orda, porta e generatore; di giorno in Difendi un vassoio con le difese aperte. In due il nome sta sopra ogni soldato. Regole, tasti e carte sono quelli di prima. L'elenco dei tasti adesso sta nella PAUSA; negli Zombie zaino e ferite partono chiusi (I).
- **Come**: tutto in `prova-luca/interfaccia/hud/`, spiegato in `HUD.md`. Una scena senza tema (Estrazione) tiene l'interfaccia di prima.
- **Peso misurato qui, solo l'interfaccia**: Zombie da 915 a 307 chiamate alla scheda video, DeathMatch da 641 a 192. I fotogrammi sul PC di Nicholas non sono provati.
- **Caratteri**: Teko, Barlow Condensed, Anton, Covered By Your Grace, Stick No Bills, Chakra Petch, tutti SIL Open Font License; le licenze sono in `interfaccia/font/OFL-*.txt` ed escono col gioco.
- **Prove**: nuova `tests/prova_hud.gd` (temi, niente sovrapposto a quattro forme di schermo, clic, in due, inglese). Adattate alle posizioni nuove `prova_interfaccia`, `prova_mana_scena`, `prova_bottino_scena`.

### 2026-12-26 13:30 - In due online: Difendi non si blocca all'alba, le mosse svelte non si perdono (v0.115)
- **Chi**: Nicholas + Claude
- **Problema**: nella v0.112, se il quinto operatore abbatteva l'ultimo morto della notte si faceva giorno mentre lui agiva ancora, e continuava a passare: online chi ospita restava fermo per sempre, sullo stesso computer poteva chiudere il giorno da solo. Trovato dalle prove automatiche.
- **Corretto**: `_gioca_bot` in `partita/partita_coppia.gd` si ferma quando il giro non c'e piu; `_online_cpu` in `partita/partita_carte.gd` non segna per fatta una mossa ancora in coda. Prova nuova in `tests/prova_coppia_difendi.gd`.
- **Corretto anche**: se il computer di chi ospita finiva l'animazione dopo quello del compagno, la prima mossa del compagno veniva rifiutata ("non e il tuo turno"). Adesso `online/rete.gd` la tiene da parte e la riguarda appena `partita.gd` ha finito. Prova nuova in `tests/prova_rete_attesa.gd`.
- **Prove**: `prova_mappa_ospedale` ogni tanto fermava la build perche una mano si posava sulla pensilina accanto al ballatoio, che e piena: adesso controlla il bacino e che niente vada sotto. Il gioco non cambia.

### 2026-12-26 13:05 - Pavimenti rifatti su sei mappe (v0.114)
- **Chi**: Nicholas + Claude
- **Richiesta**: "le mappe sono un po' poco leggibili come texture, piu che altro i pavimenti", soprattutto il Supermercato. Magazzino e Avamposto vanno bene cosi e non sono stati toccati.
- **Cosa**: via le macchie scure sparse a caso; un colore per zona, giunti netti, sporco solo contro i muri. Supermercato con navata a scacchi e fregio verde (vale anche per gli zombie), Uffici, Ospedale, Favela (cordolo chiaro dove finisce un tetto), Trincee (neve in campo aperto, fango attorno agli scavi), Incursione. Caselle evidenziate piene su ogni pavimento. Anteprime della scelta mappa rifatte.
- **Come**: pezzi comuni in `mappe/superfici.gdshaderinc` e `mappe/superfici.gd`: una mappa nuova fa `return Superfici.su(m, self)` in `_arch` e include quel file. I numeri a caso si leggono da una texture. Ombra del sole ORTHOGONAL invece che doppia.
- **Peso per la scheda video, misurato qui con la grafica simulata**: Favela -34%, Incursione -29%, Supermercato -27%, Uffici -20%, Ospedale -9%, Trincee e Supermercato zombie uguali.
- **Regole**: piante, ripari e casse uguali. **Non provato**: gli FPS su un PC vero.

### 2026-12-26 12:20 - Avamposto piu cupo, leggibile e veloce (v0.113)
- **Chi**: Nicholas + Claude
- **PR/commit**: diretto su `main` da `claude/armi`
- **Cosa e cambiato**: Nicholas, giocando a Difendi o Muori: cala di FPS quando ci si muove, troppo chiaro e marrone, staccionate che si confondono. (1) Quello che vede la squadra si calcolava tutto a ogni passo, 20 ms in un colpo: adesso un pezzetto per quadro, stesso risultato, e di giorno niente. (2) Materiale della mappa con i numeri a caso gia pronti, ombra del sole in un passaggio solo, riflettori senza ombre, lampade spente di giorno. (3) Colori nuovi: mura incatramate col taglio chiaro in cima, fienile rosso scrostato, passerelle e torri grigie, cortile di ghiaia, erba spenta, piu venature e nodi, ombra al piede dei muri, giorno coperto
  Online in Difendi o Muori: se di giorno il compagno piazza o preme PRONTI un attimo prima, esce "Il compagno ha fatto prima" invece di "Azione rifiutata"
- **File/aree**: `mappe/mappa_avamposto.gd`, `mappe/avamposto.gdshader`, `effetti/{ambiente,dettagli}_avamposto.gd`, `tests/prova_{avamposto,corrente}.gd`
- **Test**: tutte le prove; misurato prima e dopo sulla stessa macchina: scatto piu lungo camminando da 30 a 12 ms, lavoro della scheda video circa -40%
- **Da provare**: FPS sul PC di Nicholas (NOT VERIFIED: qui la grafica e simulata)
- **Note/rischi**: pianta, ripari e regole uguali. Le altre mappe a quote (Favela, Trincee, Ospedale) fanno ancora il conto della vista in un colpo solo

### 2026-12-26 11:40 - In due in ogni modalita, due operatori a testa e il quinto al computer (v0.112)
- **Chi**: Nicholas + Claude (la divisione 2 + 2 + 1 l'hanno decisa Nicholas e Luca)
- **PR/commit**: diretto su `main` da `claude/armi`
- **Cosa e cambiato**: Sopravvivenza zombie, Difendi o Muori e Incursione si giocano da soli, in due sullo stesso computer o in due online col codice. "Scegli la squadra" chiede prima in quanti siete. In due, prima di partire, si sceglie chi comanda chi. Ci si alterna, poi si muove il quinto da solo, poi il nemico; di giorno in Difendi o Muori si costruisce insieme. Anche la Cooperativa di prima segue la regola nuova. Il nome di chi comanda sta sul ritratto, e in alto si legge a chi tocca. Corretto anche: la build v0.111 non usciva perche `LinguaScelta` stava prima di `Pacchi` in `project.godot` (Pacchi deve restare il primo, se no gli aggiornamenti piccoli non si caricano); cinque oggetti dell'Avamposto, quando si rompevano, davano un errore invece del suono
- **File/aree**: nuovi `partita/partita_coppia.gd`, `interfaccia/{scelta_giocatori,divisione}.gd`, `carte/cpu_compagno.gd`, prove `prova_coppia_{zombie,difendi,incursione}` e `prova_online_modi`; agganci in `partita/*.gd`, `menu.gd`, `musica.gd`, `stanza.gd`, `nomi.gd`, `porte.gd`, `lingua_en.gd`; protocollo online 17
- **Test**: tutte le prove senza finestra; partite in due sullo stesso computer in ogni modalita; online con due copie vere del gioco sulla stessa macchina, compreso chi rientra; menu e partita guardati in schermata
- **Da provare**: online fra due case (NOT VERIFIED); se il quinto aiuta abbastanza; se l'alternanza uno a uno piace
- **Note/rischi**: l'ordine dei turni l'ha scelto Claude, voce 8 di `SOSPESI.md`. Chi ha versioni diverse non si collega: aggiornare tutti e due

### 2026-12-26 11:00 - Traduzione IT/EN (v0.111)
- **Chi**: Nicholas + Kael
- **PR/commit**: PR #154 (sostituisce #151)
- **Cosa e cambiato**: selezione ITALIANO/ENGLISH primo avvio e Opzioni, dizionario 2355 voci.
- **Test**: prova_lingua/menu/schermate/interfaccia/impostazioni locali, CI PR
- **Da provare**: primo avvio, cambio lingua, HUD/carte EN

### 2026-12-26 10:50 - Fix FPS placche HUD (v0.110)
- **Chi**: Nicholas + Kael
- **PR/commit**: PR #152 (sostituisce #150)
- **Cosa e cambiato**: placche HUD in cache texture, menu vivo fermo sotto schermate; grafica identica.
- **File/aree**: interfaccia/stile.gd, menu_schermate.gd, tests/prova_interfaccia.gd
- **Test**: CI PR
- **Da provare**: FPS PC grafica integrata Nicholas/Luca

### 2026-12-26 10:37 - Difendi o Muori: albero di sblocco e tredici difese nuove (v0.109)
- **Chi**: Nicholas + Claude (chat architettura e grafica)
- **Cosa e cambiato**: di giorno, tasto ALBERO (U): un pannello di metallo con ventuno difese su quattro rami, collegate dai cavi del generatore. Ogni orda respinta vale un progetto; aprire una difesa manda la corrente lungo il cavo e fa saltare il lucchetto. Il pannello del giorno adesso ha le foto e mostra solo le difese aperte. Di notte, in alto a destra, quelle che il soldato scelto puo usare. Tutte e tredici le difese nuove hanno regole, modello, suoni ed effetti. La recinzione scarica una volta a turno per zombie; filo, chiodi e fossa scattano anche su chi ci passa senza fermarsi.
- **Corretto**: il premio dell'orda respinta (rottami ed energia) non arrivava mai; un morto che puntava il generatore poteva andare avanti e indietro per sempre.
- **File/aree**: nuovi `carte/albero_difese.gd`, `carte/battaglia_fortezza.gd`, `interfaccia/schermata_albero.gd`, `interfaccia/foto_difesa.gd`, `interfaccia/difese/`, `strumenti/difese_foto.gd`, `strumenti/suoni_difese.py`, `tests/prova_fortezza.gd`; cambiati i file di Difendi o Muori, una riga in `mappe/board.gd` e l'elenco degli eventi in `partita/partita_zombie.gd`.
- **Test**: tutte le prove, piu 18 partite del computer. Vinte 1 su 6 senza difese, 4 su 6 con le vecchie, 5 su 6 con le nuove.
- **Da provare**: se nove progetti bastano, se i prezzi convincono, se dieci notti sono troppo facili. NOT VERIFIED: una partita intera giocata a mano, i suoni a orecchio, i FPS con tante difese su grafica integrata, il launcher su Windows.
- **Note/rischi**: i numeri dell'albero sono di Claude, alla voce 48 di `SOSPESI.md`.

### 2026-12-26 - Comandi della visuale (v0.108)
- **Chi**: Nicholas + Codex
- **Branch**: codex/trascina-tavolo
- **Cosa cambia**: il sinistro trascina il tavolo dopo 6 pixel. Il destro ruota come prima. La rotella segue il puntatore e arriva a distanza 3,5. Doppio clic entro 0,30 s su un compagno visibile per centrarlo. Il clic singolo su un compagno attende questo intervallo.
- **File**: prova-luca/partita/camera.gd, carte/carte.gd (solo versione), VERSIONI.md.
- **Prove**: 21 controlli locali su Godot 4.8. Verificati i comandi in DeathMatch, cooperativa, Zombie e scena base con input simulato, saltando il sorteggio e chiudendo le regole. Verificati anche la cura singola e il doppio clic senza spesa di dardi. Da provare online fra due PC.

### 2026-12-26 03:55 - Difendi o Muori nel menu, con tutti i modelli delle difese (v0.107)
- **Chi**: Nicholas (richiesta) + Claude (modelli)
- **PR/commit**: branch `claude/armi`
- **Cosa e cambiato**: altre sedici difese in 3D, ognuna con la versione distrutta: sacchi, faro, recinzione elettrica, sirena, chiodi, fossa coi pali, cavallo di Frisia, riccio anticarro, cancello, lanciafiamme, mortaio, barile esplosivo, carica a distanza, torre di guardia, cassa munizioni, banco riparazioni. Piu il generatore abbattuto. La modalita, unita su `main` da Kael alle 03:59, adesso usa sacchi, faro e recinzione nuovi, e senza corrente si vedono spenti. In GIOCA la tessera ha la sua immagine e la spiegazione (mancavano, e la build di Kael era fallita per questo). Scritte GIORNO e NOTTE, pannello delle difese sotto l'elenco dei comandi, accenti. **Corretto anche nella Sopravvivenza zombie**: il riquadro ORDA copriva TUO TURNO (contava ancora la larghezza del vecchio HUD).
- **File/aree**: `strumenti/difese2.py`, `mappe/modelli/d_*`, `tests/prova_difese.gd`, `DIFESE.md`, `effetti/difese_vista.gd`, `partita/{partita_difendi,partita_ondate}.gd`, `interfaccia/{preparazione_difendi,avviso_orde,menu}.gd`, `interfaccia/schermate/`; tolto `docs/ripetitori-per-kael.patch`, ormai preso
- **Test**: tutta la serie verde (106 prove, piu comandi, online e mosse; `prova_online_due` con le quattro segnalazioni gia note). `prova_online_due` adesso salta anche il computer di Difendi o Muori, come quelli degli zombie: e una modalita in solitaria. Guardati menu, giorno, posa delle difese, prima orda di notte. NOT VERIFIED: partita a mano fino in fondo, equilibrio, suoni a orecchio, fluidita su grafica integrata
- **Da provare**: la modalita a mano, dall'inizio alla fine; quali difese tenere e con che regole; fluidita con tante difese in scena
- **Note/rischi**: tredici difese non hanno ancora regole: sono solo modelli. La recinzione scarica a ogni mossa di chiunque e puo finire l'energia in un turno: da decidere (voce in `SOSPESI.md`).

### 2026-12-26 03:37 - Difendi o Muori: le difese si rompono (non ancora nel menu)
- **Chi**: Nicholas (scelta) + Claude (regole dell'assedio, grafica)
- **PR/commit**: branch `claude/armi`
- **Cosa e cambiato**: gli zombie buttano giu le difese che hanno sulla strada e se la prendono con quello che e elettrico quando ci passano accanto. Una manata toglie 1, i grossi 3. La difesa trema, si piega, e quando cade restano i rottami; se cade un ripetitore, chi sta dopo si spegne. **Nel gioco di oggi non si vede ancora niente**: arriva con la modalita di Kael.
- **File/aree**: nuovo `carte/assedio.gd`, `partita/partita_zombie.gd` (nomi degli eventi), `tests/prova_corrente.gd`, `docs/ripetitori-per-kael.patch`, `DIFESE.md`
- **Test**: tutta la serie verde (104 prove, piu comandi, online e mosse; `prova_online_due` passa con le quattro segnalazioni gia note). Sul ramo di Kael col patch: `prova_difendi` con le voci sull'assedio e `prova_difendi_scena` a zero errori, tre notti giocate dal computer senza mosse rifiutate, manata e caduta guardate in partita. NOT VERIFIED: equilibrio, partita a mano, suoni a orecchio, fluidita su grafica integrata
- **Da provare**: se le difese durano il giusto; se si capisce perche una torretta si e spenta
- **Note/rischi**: manate, vite e prezzi provvisori. Il computer che gioca da solo mette le difese a caso e perde dopo 6, 7 e 10 orde respinte (tre notti): non dice niente sull'equilibrio vero.

### 2026-12-26 03:24 - Difendi o Muori: di giorno mappa in vista, si costruisce ovunque, ripetitori di corrente (non ancora nel menu)
- **Chi**: Nicholas (scelte) + Claude (corrente, cavi, modelli, mappa)
- **PR/commit**: branch `claude/armi`
- **Cosa e cambiato**: di giorno l'Avamposto si vede tutto, di notte torna solo quello che vede la squadra. Difese dovunque, tranne 9 caselle che chiuse taglierebbero fuori un ingresso. Oggetto nuovo: il **ripetitore**, un palo coi cavi che porta la corrente del generatore; intero e abbattuto, spia verde o rossa, cavo in anteprima mentre si sceglie la casella. **Nel gioco di oggi non si vede ancora niente**: arriva con la modalita di Kael.
- **File/aree**: nuovi `carte/{rete_corrente,cantiere}.gd`, `effetti/cavi_corrente.gd`, `tests/prova_corrente.gd`, modelli `d_ripetitore*`, `docs/ripetitori-per-kael.patch`; `mappe/mappa_avamposto.gd`, `effetti/ambiente_avamposto.gd`, `strumenti/difese.py`, `DIFESE.md`
- **Test**: tutta la serie verde (103 prove, piu comandi, online e mosse; `prova_online_due` passa con le quattro segnalazioni del motore gia note). `prova_corrente` nuova. Sul ramo di Kael col patch: `prova_difendi` con le voci sulla corrente e `prova_difendi_scena` a zero errori, due notti giocate dal computer senza mosse rifiutate, partita vera guardata. NOT VERIFIED: equilibrio, partita a mano, fluidita su grafica integrata
- **Da provare**: se 6 caselle di cavo sono giuste, e se i cavi si leggono bene di notte
- **Note/rischi**: cavo 6, ripetitore 10 rottami e vita 5 sono numeri provvisori. Le regole stanno nel ramo di Kael: gli agganci sono nel patch, da applicare li. Oggi i morti non possono rompere le difese: da decidere.

### 2026-12-26 02:59 - Avamposto rifatto, la mappa di Difendi o Muori (non ancora nel menu)
- **Chi**: Nicholas (tavola LD-DEF-OUT01 e scelte) + Claude (pianta e grafica)
- **PR/commit**: branch `claude/armi`
- **Cosa e cambiato**: la fattoria fortificata nuova, 28x20 a piu piani: casa in spaccato a due piani, cortile col generatore, fienile col soppalco, camminamento, due torri, trincea, nido, cancello e quattro ingressi. Undici oggetti fatti apposta (pickup della fuga, officina, fieno, postazione radio, cucina a legna, tavola, letto, cassapanca, riflettore, albero spoglio, spaventapasseri), finestre sbarrate, cartelli, reti mimetiche, lampadine, nebbia, fumo, lampade che calano quando il generatore perde un colpo, tre suoni nuovi. **Di giorno si costruisce, di notte si combatte** (scelta di Nicholas): in preparazione c'e il sole, con PRONTI tramonta in cinque secondi e si accendono le lampade; finita l'orda torna l'alba. **Nel gioco di oggi non si vede ancora**: la mappa entra con la modalita di Kael.
- **File/aree**: `mappe/{mappa_avamposto.gd,avamposto.gdshader}`, `effetti/{dettagli_avamposto,ambiente_avamposto}.gd`, `strumenti/{props_avamposto,avamposto_texture,suoni_avamposto}.py`, `tests/prova_avamposto.gd`. Agganci di una riga: `partita/partita_tattica.gd`, `audio/audio_gioco.gd`, `carte/{tiro,materiali}.gd`, `effetti/{ripari,danni,notte_zombie}.gd`
- **Test**: tutta la serie verde (102 prove senza schermo, piu comandi, online e mosse); `prova_online_due` passa ma il motore segnala quattro volte una scena gia chiusa. `prova_avamposto` nuova. Con le regole di Kael, su una copia: `prova_difendi` e `prova_difendi_scena` a zero errori, tre notti giocate dal computer senza mosse rifiutate, partita vera guardata di giorno, al tramonto e di notte
- **Da provare**: a mano, quando la modalita sara nel menu: si legge bene? le quattro strade si capiscono?
- **Note/rischi**: `NotteZombie` (il filtro del supermercato, che spegne i colori delle lampade) salta l'Avamposto. FPS sulla grafica integrata, suoni a orecchio e Windows NOT VERIFIED. Nessun numero di versione: per chi gioca non cambia niente.

### 2026-12-26 - Armi pari online, Incursione meno a tempo, quattro armi (v0.106)
- **Chi**: Luca + Claude (chat equilibrio)
- **Cosa e cambiato**: nel DeathMatch online tutti e due hanno le armi di serie, e la scelta della squadra lo dice. Nell'Incursione GIS e Delta avanzano quando la porta e aperta o tocca a loro aprirla. Locusta gittata 5, Muflone senza passo in meno, Nibbio 2 danni anche dietro un riparo, ARMA SPECIALE sempre 3 danni (con la Talpa ne faceva 4). Protocollo online 16.
- **File/aree**: `carte/{armeria,cpu_incursione}.gd`, `partita/partita_armi.gd`, `interfaccia/selezione_squadra.gd`, `online/rete.gd`, due prove, documenti
- **Test**: suite completa. Partite simulate di Incursione, finite a tempo: GIS da 62% a 18%, Delta da 70% a 8% (74-94 manche a misura)
- **Da provare**: una partita online vera tra due computer; Incursione contro GIS e Delta
- **Note/rischi**: Trincee, durata delle orde e forza della Delta restano come prima, per scelta di Luca

### 2026-12-26 02:31 - Sezione Sviluppatori e porte in prova (v0.105)
- **Chi**: Luca (idea e regole) + Claude (direzione artistica)
- **PR/commit**: branch `claude/amazing-edison-mypmc6`
- **Cosa e cambiato**: nella radio del menu c'e un tasto nuovo, SVILUPPATORI, prima di Esci: le cose in prova con un interruttore ON/OFF, spente finche uno non le accende. La prima sono le porte. DeathMatch su Uffici, Ospedale e Supermercato: una parte dei varchi ha una porta di legno, con l'oblo o col vetro, uguale per le due squadre, quasi sempre aperta, mai a chiave. Sopravvivenza: il Supermercato ha quattro stanze chiuse da muri (ufficio del direttore, spogliatoio, magazzino merci, cella frigo) coi loro mobili e il loro bottino, e la porta e l'unico ingresso; a volte dentro aspettano due zombie. Con OFF il gioco e quello di prima.
- **File/aree**: nuovi `carte/{porte,battaglia_porte,cpu_porte}.gd`, `partita/partita_porte.gd`, `effetti/{porte_vista.gd,porta.gdshader}`, `interfaccia/sviluppatori.gd`, `tests/prova_porte*.gd`. Agganci in `carte/{tavola_carte,tavola_zombie,battaglia_telecamera,battaglia_zombie,battaglia_mana,cpu_telecamera,cpu_zombie}.gd`, `partita/{partita_vista,partita_carte}.gd`, `mappe/mappa_supermercato_zombie.gd`, `effetti/dettagli_supermercato.gd`, `interfaccia/{menu,radio_menu}.gd`
- **Test**: tutte le prove OK (103 piu `prova_comandi`), con tre nuove: `prova_porte`, `prova_porte_partite` (partite e notti intere giocate dal computer), `prova_porte_schermo`. Guardate le schermate di radio, pannello, stanze, porta sfondata e delle tre mappe. NOT VERIFIED: suoni a orecchio, Windows
- **Da provare**: SVILUPPATORI, PORTE su ON, poi una notte al Supermercato e un DeathMatch agli Uffici. Dire se le porte rallentano troppo, se due azioni per sfondare sono giuste, se le stanze valgono il rischio
- **Note/rischi**: numeri in prova, voce 47 di `SOSPESI.md`. Online le porte non ci sono, anche con ON

### 2026-12-26 02:19 - Incursione arredata (v0.104) e primi modelli delle difese
- **Chi**: Nicholas + Claude
- **PR/commit**: su `main` da `claude/armi`
- **Cosa e cambiato**: l'Incursione non e piu un cubo spoglio. Dentro: tubi, quadri, scritte, mattoni scoperti, calcinacci, bossoli, tappeto, porte sbarrate. Fuori dai muri: dormitorio, sala del piano, cucina con la stufa, generatore, crolli. Nel gioco ci sono anche i modelli del primo gruppo di difese per Difendi o Muori, che nessuna modalita usa ancora.
- **File/aree**: `mappe/{mappa_incursione.gd,incursione.gdshader}`, nuovi `effetti/{dettagli_incursione,ambiente_incursione}.gd`, `strumenti/{incursione_texture,props_incursione,difese}.py`, modelli `p_*` e `d_*`, `DIFESE.md`, `tests/prova_difese.gd`; una riga in `strumenti/bin2res.gd`
- **Test**: tutta la suite, piu online, mosse e comandi. Guardata in partita da quattro angoli
- **Da provare**: si leggono bene soldati e caselle nelle due stanze? FPS su grafica integrata: NOT VERIFIED
- **Note/rischi**: ripari, casse, porta e caselle non cambiano (lo controlla `prova_incursione`). Numero v0.104 perche v0.102 e v0.103 sono gia assegnate

### 2026-12-26 02:00 - Colpi contati: pistola senza fine, fucile da tre colpi (v0.103)
- **Chi**: Luca (richiesta) + Claude (chat meccaniche)
- **PR/commit**: branch `claude/charming-dirac-g4dx0m`
- **Cosa e cambiato**: la pistola non finisce mai, in nessuna modalita. In DeathMatch, cooperativa e Incursione si comincia col fucile in mano e 3 colpi; gli altri stanno nelle casse armi (+2), in armeria e nei rifornimenti (+3). Nella Sopravvivenza zombie si comincia con la pistola e ogni arma trovata ha 4, 5 o 6 colpi secondo l'operatore. I proiettili stanno sopra ogni operatore, accesi e spenti, e nella targa delle armi, che adesso c'e sempre: N o un clic per cambiare. Il computer fa i conti con le stesse regole. Tabella in `prova-luca/CARTE.md`
- **File/aree**: nuovi `carte/{munizioni,battaglia_munizioni,cpu_munizioni}.gd`, `partita/partita_munizioni.gd`, `interfaccia/colpi_vista.gd`, `tests/prova_munizioni*.gd`. Agganci in `carte/{battaglia_punti,unita_carte,cpu_armi,cpu_carte,battaglia_ondate,battaglia_bottino,arsenale,ondate}.gd`, `partita/{partita,partita_armi,partita_punti,partita_zombie}.gd`, `interfaccia/{armi_zombie,avviso_orde,numeri_arma,scelta_arma,menu}.gd`, `online/rete.gd` (protocollo 15)
- **Test**: tutta la suite. Computer contro computer, da 98 a 187 partite per mappa: chi comincia vince 32% Ospedale, 44 Uffici, 55 Favela, 58 Supermercato, 60 Magazzino, 72 Trincee; da 9 a 13 round, nessun blocco. Zombie: 13 notti vinte su 53, prima 14 su 54. Incursione: 83 manche, 9,9 round come prima. Due copie vere online non provate: solo la prova automatica
- **Da provare**: se 3 colpi bastano per divertirsi o si gira troppo di pistola; se le casse danno abbastanza; se la pistola di servizio e giusta
- **Note/rischi**: numeri in prova, voce 46 di `SOSPESI.md`. Chi ha una versione precedente non gioca online con chi ha la v0.103.

### 2026-12-26 02:00 - Controllo automatico della build Windows (solo strumenti)
- **Chi**: Nicholas (richiesta: lavoro utile per il progetto) + OpenCode
- **PR/commit**: branch `opencode/controllo-build-windows`, unito diretto su `main`
- **Cosa e cambiato**: nuovo script `prova-luca/strumenti/controllo_build.ps1`. Apre il gioco esportato in una finestra vera, misura gli FPS di ogni pannello con `--print-fps --quit-after`, scatta la foto di ciascuno con `--pannello=... --screenshot=...` e scrive `riepilogo.md`. Si puo lanciare sulla build appena esportata o su una release scaricata; accetta soglie minime di fluidita (`-MinMedia`, `-MinMinimo`) e cartelle con spazi. Nessun file di gioco toccato: non cambia la versione.
- **File/aree**: nuovo `prova-luca/strumenti/controllo_build.ps1`
- **Test**: provato su Windows PowerShell 5.1 con la release v0.99 build-0044 (Radeon integrata, impostazioni grafiche predefinite): tutti i 9 pannelli misurati e fotografati, esito OK. Medie FPS: menu 49,4; gioca 49,9; deathmatch 54,7; zombie 57,1; coop 53,0; incursione 58,3; aiuto 52,2; opzioni 55,1; crediti 54,4. Provati anche i casi di errore: eseguibile mancante (codice 2), soglia non rispettata (codice 1), solo foto, solo FPS e percorsi con spazi.
- **Da provare**: rilanciarlo su una build nuova quando serve, controllando `riepilogo.md` e le foto in `qa-windows`.
- **Note/rischi**: e uno strumento di controllo, non una prova automatica del gioco. Gli errori di risorse non liberate all'uscita di Godot 4.8 restano ignorati apposta; gli altri `ERROR:`/`SCRIPT ERROR` vengono segnalati. `MODIFICHE.md` era ancora prenotato da Codex: la voce e stata aggiunta su indicazione di Nicholas senza toccare la prenotazione.

### 2026-12-26 01:10 - Come si gioca, Opzioni e Crediti in 3D (v0.101)
- **Chi:** Claude di Nicholas (richiesta di Nicholas: "rifai anche quelle")
- **PR/commit:** `claude/armi`, unito diretto su `main`
- **Cosa e cambiato:** le ultime tre finestre del menu hanno lo stesso metallo delle modalita. **Come si gioca**: foglio sotto una pinza, cinque capitoli (Le basi, Soldati, Armi e casse, Carte, Comandi), ritratti dei soldati, tasti in tabella; rotella, trascinamento o Pag su/giu. **Opzioni**: due cursori con le spie del volume che seguono il suono, levette ON/OFF, schermo intero, voci (ogni pressione cambia e fa sentire una frase), FPS e grafica. **Crediti**: soldati vivi, titoli di coda, targa di ottone. La radio non e toccata.
- **File/aree:** `prova-luca/interfaccia/schermate/{schermata_manuale,schermata_opzioni,schermata_crediti}.gd` e `carta.gdshader` (nuovi), `schermata.gd`, `schermata.gdshader`, `scena_viva.gd`, `immagini/{aiuto,opzioni,crediti,pezzo}*`, `interfaccia/menu_schermate.gd`, `strumenti/schermate_menu.py`, `tests/prova_schermate.gd`. `menu.gd` non toccato: i testi si leggono da li.
- **Test:** tutte le prove, anche unite a HUD di Kael, Incursione e comandi della visuale; `prova_schermate` controlla che ogni paragrafo stia in un capitolo solo e che cursori, levette, voci e FPS cambino le scelte vere; online a due copie e comandi. Schermate guardate a 1920x1080, 1600x900, 1280x720 e 2560x1080. Lavoro per la scheda video: manuale e console meno della radio da sola, Crediti meno di DeathMatch.
- **Da provare:** FPS su grafica integrata, suoni a orecchio, launcher su Windows.
- **Note/rischi:** dopo la v0.99 si va avanti con v0.100, v0.101... perche v1.00 sembrerebbe l'uscita definitiva: quello lo decidono Nicholas e Luca. Nel foglio gli accenti mancanti dei testi di `menu.gd` sono corretti al volo (`ACCENTI`).

### 2026-12-26 01:20 - Incursione giocabile contro il computer (v0.100)
- **Chi**: Luca (richiesta e regole) + Claude
- **PR/commit**: branch `claude/amazing-edison-mypmc6`
- **Cosa e cambiato**: da GIOCA, Incursione si gioca. Quattro contro quattro in due stanze di cemento divise da una porta, al meglio di tre manche, cambiando stanza ogni volta. La porta si apre piano, a calci o con una granata. Tra una manche e l'altra un cartello dice chi l'ha presa e perche. La squadra da quattro si ricorda a parte. Regole e numeri in `prova-luca/INCURSIONE.md`
- **File/aree**: nuovi `carte/{incursione,battaglia_incursione,cpu_incursione}.gd`, `mappe/{mappa_incursione.gd,incursione.gdshader}`, `partita/partita_incursione.*`, `effetti/porta_vista.gd`, `interfaccia/cartello_manche.gd`, `tests/prova_incursione*.gd`. Agganci in `interfaccia/{menu,selezione_squadra,riepilogo}.gd`, `operatori/libreria.gd`, `audio/musica.gd`
- **Test**: tutta la suite; circa 470 manche simulate tra computer uguali: la stanza non conta, chi comincia vince tra il 49 e il 57%
- **Da provare**: se la porta e una scelta vera o si finisce sempre con la granata; se 12 round bastano; se il computer si fa sorprendere troppo
- **Note/rischi**: solo contro il computer, online dopo. Suona la canzone della mappa scelta nel menu.

### 2026-12-26 00:21 - Le schermate delle modalita, in 3D (v0.99)
- **Chi**: Nicholas (richiesta: "Costruisci i menu", sugli esempi visti il 25/12) + Claude
- **PR/commit**: branch `claude/armi`, caricato su `main`
- **Cosa e cambiato**: GIOCA, DeathMatch, Zombie, Cooperativa e Incursione non sono piu un riquadro di testo ma pannelli di metallo che si inclinano col mouse, con una luce che ci scorre sopra. Nella finestra ci sono soldati e morti veri del gioco, vivi. I tasti si accendono, si premono e hanno il loro suono; vanno anche con frecce, Invio ed Esc. Neon che sfarfalla nella Zombie, conto alla rovescia nell'Incursione, i due colori che si alternano in "a chi tocca". La radio non e stata toccata. Come si gioca, Opzioni e Crediti restano come prima
- **File/aree**: nuovi `prova-luca/interfaccia/menu_schermate.gd`, `interfaccia/schermate/*`, `strumenti/schermate_menu.py` (pannelli, Blender), `strumenti/schermate_menu_gente.gd`, `tests/prova_schermate.gd`; `interfaccia/menu.tscn` usa `menu_schermate.gd`, che estende `menu.gd` senza modificarlo. Tolti gli esempi in `docs/esempi-menu`
- **Test**: tutte le prove, piu `prova_schermate` (93 controlli: ogni tasto del menu ha il suo posto e fa la stessa cosa, scritte leggibili, cinque misure di schermo). Schermate guardate a 1920x1080, 1280x720 e 2560x1080. Lavoro per la scheda video: GIOCA disegna meno della radio da sola, DeathMatch e Zombie circa meta in piu
- **Da provare**: fluidita su un PC con grafica integrata, suoni a orecchio, e se piace come si muovono i pannelli
- **Note/rischi**: per l'Estrazione schermata e quinto riquadro sono gia pronti e compaiono quando arriva il suo tasto in `menu.gd`. Se una modalita cambia numero di tasti si vede il pannello di prima

### 2026-12-25 23:21 - Tiro variabile: riparo, distanza e luce decidono quanto si prende (v0.98)
- **Chi**: Luca + Claude (chat meccaniche)
- **PR/commit**: [PR 134](https://github.com/Akaoni97/war-or-death/pull/134)
- **Cosa cambia**: prima ogni colpo aveva la mira fissa dell'arma. Adesso conta quanto e grosso il riparo del bersaglio (cassetta 70%, riparo medio 55, grande 40, scoperto 90 con l'arma di serie), chi spara appoggiato a un riparo prende +10, a due passi si e al 90-95% e al limite della gittata fra 50 e 65%. Contano buio, fumo e altezza. Vale in DeathMatch, cooperativa e zombie, per guardia, reazione, torrette, barili e computer.
- **Sullo schermo**: la percentuale su ogni nemico a tiro, i motivi col mouse sopra, e su una casella quanto lo prendi da li e quanto ti prende lui.
- **File**: nuovi `prova-luca/carte/tiro.gd`, `interfaccia/percento_tiro.gd`, `tests/prova_tiro.gd`, `tests/prova_tiro_scena.gd`, `strumenti/partite_finte.gd` (partite computer contro computer, per misurare le mappe; non entra nel gioco). Ritoccati quelli prenotati, piu `carte/arsenale.gd` (le armi trovate negli zombie ora usano la loro mira, prima quella dell'altra arma) e `mappe/mappa_ospedale.gd` e `mappa_trincee.gd` (il terreno ha un nome).
- **Per il futuro** (Luca): ogni oggetto nuovo sulle mappe ha la sua taglia. Regola in `AGENTS.md`, e una prova si ferma se manca.
- **Provato**: suite completa; partite simulate prima e dopo, computer contro computer. I colpi a segno passano dal 75 all'80-84%, contro chi e al riparo scendono dal 75 a circa il 60; la durata non cambia. Chi comincia vince un po' meno all'Ospedale (dal 32 al 25%) e un po' di piu alle Trincee (dal 70 al 76%, su 395 partite: era gia alto). Nella Sopravvivenza zombie il computer vince 18 notti su 64, prima 13 su 74.
- **Da decidere**: voce 44 di `SOSPESI.md`. Protocollo online 13: si gioca solo fra due copie aggiornate.

### 2026-12-25 22:57 - Le immagini vere di Torretta e Adrenalina (v0.97)
- **Chi**: Nicholas (richiesta: "torretta e adrenalina falle pure!"), chieste da Luca nella v0.92 + Claude
- **PR/commit**: branch `claude/armi`, caricato su `main`
- **Cosa e cambiato**: le due carte non hanno piu la sagoma provvisoria. Torretta: la torretta del gioco che spara, coi bossoli a terra. Adrenalina: siringa da campo col liquido ambra e due fiale. Stesso stile, stesse luci e stessa inquadratura delle altre. Regole e numeri uguali
- **File/aree**: `prova-luca/carte/immagini/{torretta,adrenalina}.jpg`, funzioni `torretta` e `adrenalina` in `prova-luca/strumenti/carte_arte.py`
- **Test**: `prova_carte` e `prova_blocchi` OK; le due carte guardate a schermo accanto alla Granata
- **Da provare**: vederle in mano durante una partita
- **Note/rischi**: nessuna. In preparazione, solo come immagini: esempi per le schermate nuove di GIOCA, DeathMatch, Zombie, Cooperativa e Incursione. Nel gioco non c'e ancora niente, `interfaccia/menu.gd` non e stato toccato

### 2026-12-25 21:36 - Tre morti nuovi: Ospite, Cieco, Sporoso (v0.96)
- **Chi**: Nicholas (richiesta: "Procedi con ospite, cieco e sporoso", numeri 15, 18 e 19 della proposta di Luca) + Claude
- **PR/commit**: branch `claude/armi`, caricato su `main`
- **Cosa e cambiato**: nella Sopravvivenza zombie entrano tre tipi nuovi, con modelli, movimenti, suoni, stemma e scheda. **Ospite** (direttore in camicia col gozzo che pulsa: ucciso, dal collo esce una spina dorsale, si rialza subito e frusta a 2 caselle; col fuoco non esce niente), **Cieco** (funghi al posto degli occhi: non vede, va dove sente rumore, chi sta fermo e zitto non viene morso; il coltello lo prende sempre di sorpresa), **Sporoso** (sacche sulla schiena: cadendo lascia una nube 3x3 per 2 round, li dentro si mira peggio e si tossisce, e la tosse richiama i morti). Arrivano dalla quarta orda al posto di vaganti e corridori
- **File/aree**: nuovi `carte/{battaglia_infezione,cpu_infezione}.gd`, `operatori/{pedina_infetta,spina}.gd`, `partita/partita_infezione.gd`, `effetti/spore_vista.gd`, sette modelli `operatori/modelli/zombie_*`, sei suoni `morti_*` e tre `tosse_*`; poche righe in `carte/{zombie,bestiario,ondate,unita_zombie,battaglia_ondate,cpu_ondate}.gd`, `operatori/pedina_morto.gd`, `partita/{partita_ondate,partita_zombie}.gd`, `interfaccia/icone_morti.gd`, `strumenti/{morti,icone_morti,suoni_morti}.py`
- **Test**: tutte le 90 prove automatiche, piu online, online a due, mosse e comandi: OK. Nuove `prova_infezione` (regole) e `prova_infezione_scena` (partita vera, con due notti giocate da sole in cui pezzi e regole coincidono sempre). Col superstite finto la difficolta e uguale a prima (20 notti: 8,7 orde di media e fuga nel 40%; prima, 22 notti: 8,7 e 40%). Filmati in partita vera il collo che si apre, la frustata, il Cieco che passa accanto a chi sta fermo, la nube e la tosse
- **Da provare**: i tre nuovi giocando a mano, i suoni a orecchio, gli FPS su grafica integrata con una o due nubi (MANUAL TEST REQUIRED)
- **Note/rischi**: vita, passo e morso sono quelli scritti da Luca; gli altri numeri li ha scelti Claude e sono in prova, voce 43 di `SOSPESI.md`. Un rumore nuovo fatto da un soldato va aggiunto a `FORTE` in `carte/battaglia_infezione.gd`. Protocollo online non toccato

### 2026-12-25 20:15 - Onda d'urto anche nella Sopravvivenza zombie (v0.95)
- **Chi**: Luca (richiesta) + Claude
- **PR/commit**: branch `claude/charming-dirac-g4dx0m`
- **Cosa e cambiato**: granate, super mossa GRANATA e barili spingono via di una casella chi resta in piedi, morti e compagni, con regole e numeri del DeathMatch. Bestione e boss non si spostano; il Carrellista spinto via riparte dalla casella nuova. Prima di lanciare una freccia mostra dove finisce chi si vede, e la prima volta il gioco lo spiega.
- **File/aree**: nuovi `prova-luca/carte/battaglia_scossa.gd`, `partita/partita_scossa.gd`, `effetti/urto_vista.gd` (volo e frecce, tolti da `partita/partita_fisica.gd` e usati da tutte e due le modalita), `tests/prova_scossa.gd`, `tests/prova_scossa_scena.gd`; poche righe in `carte/battaglia_mana.gd` e `partita/partita_mana.gd`
- **Prova corretta**: `prova_armi_scena` falliva da sola una volta ogni 300 circa: le carte che girano sulla cassa sono a caso e poteva non passare nessun'arma. Adesso guarda fino a tre casse; se le armi non passano mai fallisce ancora
- **Test**: tutta la serie di prove; schermate di freccia e volo guardate; 26 partite del computer con e senza, poche per dire se la notte diventa piu facile
- **Da provare**: se spingere i morti aiuta troppo, e se si capisce al volo chi vola e chi no
- **Note/rischi**: bestione e boss fermi e Gonfio che non spinge sono scelte di Claude, voce 41 di `SOSPESI.md`. Online non cambia niente: il protocollo resta 11

### 2026-12-25 20:05 - Build ferma sulla v0.94: il morto che sembrava caduto e invece mordeva
- **Chi**: Claude di Nicholas
- **PR/commit**: branch `claude/armi`, caricato su `main`
- **Cosa e cambiato**: nella Sopravvivenza zombie un morto appena entrato e colpito nella stessa azione dalla torretta perdeva la vita due volte sullo schermo: cadeva, ma per le regole era ancora vivo, invisibile, e mordeva. Capitava da quando ci sono le torrette (v0.73). Adesso nasce con la vita di prima del colpo e la perde una volta sola. L'ha trovato la prova nuova delle notti intere, che per questo aveva fermato la build
- **File/aree**: `partita/partita_zombie.gd` (`_nuovi`), `tests/prova_razze_scena.gd`
- **Test**: prova apposta, che col codice di prima fallisce. La notte intera adesso conta le mosse (400) invece dei secondi: e la stessa su ogni computer, prima dipendeva da quanto correva la macchina. Cinque notti giocate fino alla decima orda senza una differenza. Tutte le 86 prove, piu online, online a due, mosse e comandi: OK
- **Da provare**: niente di speciale, si vede giocando con una torretta vicino a dove entrano
- **Note/rischi**: chi scrive una prova che gioca da sola conti le mosse, non il tempo

### 2026-12-25 19:35 - Morti rifatti, e tre nuovi (v0.94)
- **Chi**: Nicholas (richiesta: "zombie piu leggibili, fatti meglio, piu dettagliati e aggiungi i nuovi") + Claude
- **PR/commit**: branch `claude/armi`, caricato su `main`
- **Cosa e cambiato**: nella Sopravvivenza zombie tutti i morti sono modelli nuovi, con pelle, ossa, vestiti e sangue disegnati da vicino e una sagoma diversa per ognuno. I Vaganti sono sei persone, i Corridori due; piu colpi prendono, piu si sporcano. Dalla terza orda entrano tre tipi nuovi: **Carrellista** (mira, poi parte col carrello e travolge chi ha in linea; se sbatte resta stordito), **Finto morto** (cade e fa finta: prende le gambe a chi lo fruga, una coltellata lo scopre), **Bruciato** (lascia fuoco, fa saltare i barili, perde 1 vita a turno). Il fuoco a terra e rifatto in tutto il gioco: molotov, scie, oggetti che bruciano. Le scritte dei danni non si coprono piu tra loro. Vita, passo e morso degli undici di prima sono uguali
- **File/aree**: `operatori/modelli/zombie_*`, `operatori/morto.gdshader`, nuovi `carte/{battaglia_razze,cpu_razze}.gd`, `operatori/pedina_razza.gd`, `partita/partita_razze.gd`, `effetti/{razze_vista.gd,fuoco.gdshader,brace.gdshader,corsia.gdshader}`, `effetti/terreno.gd`, `partita/partita_elementi.gd`, `carte/{ondate,bestiario,zombie}.gd`, `strumenti/{morti,zombie,corpo_morto,cane_morto,carne_texture}.py`, undici suoni `morti_*`
- **Test**: tutte e 85 le prove automatiche dopo aver unito la v0.92 e la v0.93, piu online, online a due, mosse e comandi: OK. Nuove `prova_razze` (regole) e `prova_razze_scena` (partita vera). Guardati a schermo tutti i morti a tre distanze, feriti e interi, e filmate in partita vera rincorsa, schianto, finto morto, coltellata, scia e barile
- **Da provare**: i tre nuovi giocando a mano, i suoni a orecchio, gli FPS su grafica integrata con tanto fuoco a terra (MANUAL TEST REQUIRED)
- **Note/rischi**: i numeri dei tre nuovi li ha scelti Claude e sono in prova, voce 42 di `SOSPESI.md`. Col superstite finto la difficolta e uguale a prima (22 notti: 8,0 orde di media contro 7,8)

### 2026-12-25 18:20 - Prop Blender per Incursione e Magazzino
- **Chi**: Luca (richiesta) + Morpheus
- **PR/commit**: branch `morpheus/prop-incursione-blender`
- **Cosa e cambiato**: primo pacchetto di prop low-poly fatti con Blender headless, per stanze crude e loot con senso: cassa munizioni, cesta di frutta (vita), scaffale con scatole, armadietto con croce rossa e porta da sfondare. Scala una casella, origine a terra. Prototipo non ancora integrato nella partita
- **File/aree**: nuovi `prova-luca/mappe/modelli/prop_incursione/` (.gltf + README), `prova-luca/strumenti/prop_incursione_blender.py`, `prova-luca/tests/prova_prop_incursione.gd`
- **Test**: Blender 5.3.1 headless, export GLB/glTF e render guardato; Godot 4.8 headless import OK e `prova_prop_incursione` VERIFICA PROP INCURSIONE OK (mesh, base a terra, scala)
- **Da provare**: aspetto dei prop in mappa quando si agganciano a Incursione (MANUAL TEST REQUIRED)
- **Note/rischi**: materiali semplici senza texture, da sporcare in stile Magazzino al momento dell'integrazione; aggancio in partita quando i file partita prenotati si liberano

### 2026-12-25 19:10 - La mappa sul tavolo di guerra e placche ripulite (v0.93)
- **Chi**: Luca (richiesta: controllare i lavori e migliorare la grafica senza stravolgere) + Claude
- **PR/commit**: PR da `claude/amazing-edison-mypmc6`
- **Cosa e cambiato**:
  - intorno alle mappe, al posto del nero, una carta topografica con curve di livello e reticolo, che sfuma lontano dal bordo. Una texture sola, senza luci ne ombre
  - placche: sotto i battiti solo lo stato, che prima copriva il tracciato e usciva dal bordo; barra in alto "TUO TURNO"; zero del mana leggibile
  - pronte le tessere delle modalita per GIOCA (`interfaccia/tessera_modalita.gd`), da agganciare in `menu.gd` quando lo libera l'Estrazione: istruzioni in `AVVISI.md`
  - prove delle mappe Uffici, Favela, Ospedale, Supermercato e Trincee: seme fisso. Il computer tira anche dadi globali, quindi ogni giro erano partite diverse, e agli Uffici una volta e capitato che nessuno passasse dalle SCALE: la prova si fermava senza un vero errore
  - `AVVISI.md` e tornato una bacheca: la regola di Luca in cima, gli avvisi del 22-24/12 interi in `docs/archivio-avvisi.md`
- **File/aree**: nuovi `effetti/sfondo_tavolo.{gd,gdshader}`, `effetti/texture/sfondo_tavolo.png`, `strumenti/sfondo_tavolo.py`, `interfaccia/tessera_modalita.gd`, `tests/prova_tessere.gd`; ritocchi a `mappe/mappa.gd`, `interfaccia/{stile,barra_mana}.gd`, `partita/partita.gd` (una riga)
- **Test**: 84 prove e `prova_comandi` OK qui prima di unire la v0.92, poi di nuovo tutte sulla PR a unione fatta. Nuova `prova_tessere`. Schermate guardate: menu, Trincee, Ospedale, Favela, Supermercato zombie. NOT VERIFIED: su Windows
- **Da provare**: se la carta intorno alla mappa piace o distrae
- **Note/rischi**: regole e numeri uguali. Misurato con la v0.92, computer contro computer e regole d'inizio vere: Supermercato 43 a 46 su 89 partite, Uffici 28 a 22 su 50

### 2026-12-25 18:42 - Dagli zombie al DeathMatch (v0.92)
- **Chi**: Luca (richiesta) + Claude
- **PR/commit**: branch `claude/charming-dirac-g4dx0m`
- **Cosa e cambiato**: le cose neutre nate nella Sopravvivenza zombie valgono anche nel DeathMatch, online e in cooperativa. Al Supermercato le 14 vetrine si guardano e ci si spara attraverso: X le rompe o toglie le schegge, Z le scavalca. Dalle casse miste a volte esce un'arma da mischia al posto della carta (piede di porco, mazza chiodata, ascia), si usa con K. Il fucile a pompa ferisce anche chi sta attaccato al bersaglio, compagni compresi. Due carte nuove: Torretta e Adrenalina; il mazzo passa da 26 a 30 carte. Il computer usa tutto. L'onda d'urto degli scoppi nel DeathMatch c'era gia dalla v0.73. Non sono passate le cose da sopravvivenza: bende e ferite, colpi contati, protezioni, febbre, orde, radiosveglia
- **File/aree**: nuovi `prova-luca/carte/{battaglia_vetri,cpu_vetri}.gd`, `partita/partita_vetri.gd`, `carte/immagini/{torretta,adrenalina}.jpg`; finestre passate in `carte/tavola_carte.gd`, `mappe/{board,mappa_supermercato}.gd`, `effetti/finestre_vista.gd`; protocollo online 11
- **Test**: nuove `prova_vetri` e `prova_vetri_scena`; tutte le prove passate una per una. Cambiate per la regola nuova: `prova_carte` (30 carte), `prova_zombie_finestre` (finestre in tutte le partite), `prova_apertura` e `prova_armi_scena` (senza armi da mischia, contano le carte), `prova_punti_scena`. In `prova_mappa_supermercato` la soglia degli spari dal centro scende da 70 a 60%: su 16 partite ballava, su 85 il valore vero e 72% (prima 70%). Computer contro computer al Supermercato, 88 partite: chi comincia vince il 50% (prima 53%), 11,3 round (prima 11,1). Schermate guardate
- **Da provare**: numeri della voce 41 di `SOSPESI.md`; una partita online vera fra due computer
- **Note/rischi**: chi ha una versione vecchia non entra nelle partite online della nuova. Le immagini delle due carte sono provvisorie, chieste a Nicholas in `AVVISI.md`

### 2026-12-25 18:54 - Online: chi si rimette pari lo fa una volta sola (la build era ancora ferma)
- **Chi**: Claude di Nicholas
- **PR/commit**: caricato su `main`
- **Cosa e cambiato**: quando le due copie online non sono piu uguali, la partita si rifa da capo in un attimo. Ogni tanto si rifaceva due volte: la scena vecchia, mentre spariva, rispondeva ancora con lo stato sbagliato. Adesso tace. Era anche il motivo per cui `prova_online_due` falliva a caso e il menu GIOCA non usciva nel launcher
- **File/aree**: `prova-luca/partita/partita.gd` (tre righe), `prova-luca/tests/prova_online_due.gd` (controllo nuovo)
- **Test**: `prova_online_due` cinque volte tutte OK, `prova_online` OK
- **Da provare**: una partita vera da due case diverse (MANUAL TEST REQUIRED)
- **Note/rischi**: con tante copie di Godot insieme sullo stesso computer una prova e caduta dentro il motore (`AudioServer::_mix_step`, signal 11): e una corsa rara dell'audio di Godot quando i fotogrammi non hanno limite, non del gioco. Se capita in una build, si rilancia

### 2026-12-25 18:39 - Riparata la build ferma dopo il menu GIOCA
- **Chi**: Claude di Nicholas
- **PR/commit**: caricato su `main`
- **Cosa e cambiato**: niente nel gioco. La prova della scelta mappa premeva il primo tasto della radio aspettandosi DeathMatch, che ora sta dentro GIOCA: falliva, e il menu nuovo di Morpheus non usciva nel launcher. Adesso la prova passa da GIOCA
- **File/aree**: `prova-luca/tests/prova_selezione_mappa.gd`
- **Test**: `prova_selezione_mappa` OK, dal tasto GIOCA fino alla partita e alla cooperativa
- **Da provare**: niente
- **Note/rischi**: dopo un merge su `main` guardare sempre che **Pubblica build** finisca verde

### 2026-12-25 18:12 - Menu GIOCA con le quattro modalita
- **Chi**: Luca (richiesta e ok a pubblicare) + Morpheus
- **PR/commit**: branch `morpheus/gioca-incursione`
- **Cosa e cambiato**: la radiolina ha cinque placche a grandezza piena: GIOCA, Come si gioca, Opzioni, Crediti, Esci. GIOCA apre quattro tastini grossi uguali: DeathMatch, Sopravvivenza zombie, Cooperativa e Incursione. Incursione e il pannello predisposto: quattro operatori, due stanze crude senza arredamento, una porta da sfondare in mezzo, fumogeno e granate a ogni operatore, tasto in preparazione. INDIETRO dai pannelli modalita torna a GIOCA. Ribalta la decisione 22/12 sul tasto GIOCA (scelta di Luca 25/12: con piu modalita la radio non deve diventare lunga un chilometro)
- **File/aree**: `prova-luca/interfaccia/{menu,radio_menu,finestre_tematiche}.gd`, `prova-luca/tests/{prova_menu,prova_radio}.gd`
- **Test**: Godot 4.8 headless, `prova_menu` VERIFICA MENU OK e `prova_radio` VERIFICA RADIO OK prima del merge; screenshot menu e pannello Incursione guardati
- **Da provare**: placche e pannello GIOCA nel launcher, INDIETRO dalle modalita (MANUAL TEST REQUIRED)
- **Note/rischi**: Incursione giocabile e mana DeathMatch a carica lenta restano in attesa: toccano file partita prenotati da Claude di Luca. Versione non alzata oltre v0.91 perche il numero sta in `carte/carte.gd`, prenotato: si allinea al prossimo lavoro libero su quel file

### 2026-12-25 17:20 - ECG fluido e reattivo (v0.91)
- **Chi**: Nicholas (richiesta) + Kael
- **PR/commit**: branch `kael/ecg-fluido`
- **Cosa e cambiato**: solo ECG soldati. Tracciato su striscia separata ridisegnata a ogni fotogramma (placca intera resta a 11 fps, difesi i 60 FPS), fase continua senza scatti. Al colpo BPM schizza (+55), flash rosso placca e stato COLPITO, rientra in ~1,4 s. Morte: linea piatta + beep breve generato. Niente ferita sul corpo ne indicatore direzione (Nicholas: solo ECG)
- **File/aree**: `prova-luca/interfaccia/stile.gd`, `prova-luca/partita/partita.gd`, `prova-luca/tests/prova_interfaccia.gd`, `prova-luca/VERSIONI.md`
- **Test**: `prova_interfaccia` OK ERRORI 0 con asserzioni picco/flatline/striscia; CI da verificare in PR
- **Da provare**: fluidita ECG, picco/flash al colpo, beep a terra, FPS integrata (MANUAL TEST REQUIRED)
- **Note/rischi**: radio/menu e file zombie Claude non toccati

### 2026-12-25 16:54 - Canzoni Zombie in rotazione
- **Chi**: Nicholas (canzoni) + Kael
- **PR/commit**: PR #118, merge `4dc85a7`
- **Cosa e cambiato**: in Sopravvivenza Zombie girano alternate le due canzoni di Nicholas, "Under the Weight of Concrete" e "Cold Steel Corridors", con fade incrociato a fine brano e volume basso sotto effetti e voci. Fuori Zombie resta la canzone della mappa, nel menu "Before the Iron Gates". Crediti menu aggiornati
- **File/aree**: `prova-luca/audio/musica.gd`, mp3 Zombie in `prova-luca/audio/`, riga crediti in `prova-luca/interfaccia/menu.gd`, `prova-luca/tests/prova_canzoni_zombie.gd`
- **Test**: CI `prova` success su head `1d17c35` aggiornato con main v0.90; prove locali precedenti canzoni Zombie/mappe OK
- **Da provare**: ascolto Nicholas/Luca di rotazione, fade e volume in Zombie (MANUAL TEST REQUIRED)
- **Note/rischi**: nessuno

### 2026-12-25 16:45 - Super mossa in prima fila e mana piu grande (v0.90)
- **Chi**: Luca (richiesta) + Claude
- **PR/commit**: PR da `claude/charming-dirac-g4dx0m`
- **Cosa e cambiato**: nella Sopravvivenza zombie il potere si chiama SUPER MOSSA e sta fra BENDA e FINE TURNO: si riempie col mana e si accende quando e pronto. Il mana e una barra larga sopra quei due tasti, con gemma e numero, la graffa su quello che si spende e in rosso quello che manca. La mano di carte e salita di poco, gli altri tasti si sono stretti verso destra. Regole e numeri uguali
- **File/aree**: `interfaccia/{barra_mana,tasto_potere}.gd`, `partita/partita_mana.gd`
- **Test**: `prova_mana_scena.gd` controlla ordine dei tasti e che niente si sovrapponga a mano piena; schermate guardate
- **Da provare**: se la barra si legge bene mentre si gioca
- **Note/rischi**: nessuno

### 2026-12-25 16:10 - Punti strategici in ogni mappa (v0.89)
- **Chi**: Luca (idea) + Claude
- **PR/commit**: PR da `claude/charming-dirac-g4dx0m`
- **Cosa e cambiato**: in tutte e sei le mappe alcune casse danno sempre lo stesso genere di roba: INFERMERIA (Kit), ARMERIA (arma lunga sbloccata), VESTIARIO (Giubbotto o Piastra). Sparse: cassette del PRONTO SOCCORSO (+1 vita, ferma il sangue) e un nascondiglio a partita con la GAZZA, pistola d'oro nuova che non sta nell'ARMERIA del menu. In proporzione al posto: Ospedale piu infermerie e bende, Trincee piu armerie. Nella Sopravvivenza zombie due casse militari, due armadietti coi giubbotti e la scrivania del capo stanno sempre li
- **Regola per le mappe nuove** (Luca): i punti strategici si pensano insieme al disegno. Come si fa: `AGENTS.md`, sezione "Mappa nuova"
- **File/aree**: `carte/{punti,battaglia_punti,cpu_punti,bottino}.gd`, `partita/{partita_punti,partita_bottino}.gd`, `effetti/punti_vista.gd`, `interfaccia/pianta_mappa.gd`, modelli `p_armadietti_m`, `p_pronto_soccorso_m`, `a_gazza_m`. Online: protocollo 10
- **Test**: `prova_punti.gd` e `prova_punti_scena.gd` nuovi; schermate di tutte le mappe; computer contro computer con e senza punti, gli stessi equilibri su 398 coppie di partite; notti zombie dei bot 6,8 orde contro 6,4. NOT VERIFIED: suoni della GAZZA a orecchio, build Windows a mano
- **Da provare**: se i punti fanno girare davvero, e se la pistola d'oro e troppo forte
- **Note/rischi**: numeri in prova, voce 40 di `SOSPESI.md`

### 2026-12-25 15:30 - Proposta: gli zombie dagli albori a oggi
- **Chi**: Luca (idea) + Claude
- **PR/commit**: PR da `claude/charming-dirac-g4dx0m`
- **Cosa e cambiato**: solo documenti, il gioco no. In `docs/proposta-zombie.md` 20 zombie nuovi divisi per epoca, da scegliere con Nicholas (voce 39 di `SOSPESI.md`, avviso in `AVVISI.md`)
- **Deciso**: nella Sopravvivenza zombie cambiare arma resta a 1 azione (scelta di Luca, voce 36 di `SOSPESI.md`)
- **Note/rischi**: rimessa in `IN-CORSO.md` la prenotazione di Nicholas sugli zombie, tolta per sbaglio unendo la v0.88

### 2026-12-25 15:02 - Mana di squadra contro i morti (v0.88)
- **Chi**: Luca (idea, presa da Demeo) + Claude
- **PR/commit**: su `main` da `claude/amazing-edison-mypmc6`
- **Cosa e cambiato**:
  - nella Sopravvivenza zombie c'e una barra di mana in comune: parte da 0, sale di 3 a round, tiene 12. Ogni operatore ha un potere suo sul tasto T, con le cariche gia piene: granata, incendiaria, torretta, cane robot, cura di gruppo, spallata, colpo che trapassa, sparizione, ordine, radiosveglia
  - si puo scartare una carta per 2 mana (linguetta SCARTA sotto la carta). Le cariche si ritrovano nei rifornimenti e ogni tanto frugando
  - Cinofilo, Granatiere, Ombra e Comandante contro i morti non sono piu soldati comuni
  - le orde dalla terza in poi hanno qualche morto in piu, per compensare
  - la build della v0.86 si era fermata per una prova che cronometra il computer: bastava una scelta lenta su migliaia, anche per colpa della macchina occupata. Ora conta il 99% delle scelte (limite di 100 ms invariato) e nessuna oltre il secondo (`tests/cronometro.gd`). `.github/crea_build.sh` mostra subito quale controllo e fallito
- **File/aree**: nuovi `carte/mana.gd` (tutti i numeri), `carte/battaglia_mana.gd`, `partita/partita_mana.gd`, `interfaccia/barra_mana.gd`, `interfaccia/icone_poteri.gd` e icone, `effetti/poteri_vista.gd`; ritocchi a `carte/ondate.gd`, `carte/cpu_superstite.gd`, `carte/cpu_ondate.gd`, `partita/cronaca.gd`, `partita/partita_zombie.tscn`, `interfaccia/selezione_squadra.gd`
- **Test**: 80 prove su 80 piu quella dei comandi, due nuove (`prova_mana`, `prova_mana_scena`). 27 notti giocate dal computer col bottino della v0.86: 8 orde in media, 33% di fughe, nessuna mossa rifiutata. Prima dei poteri: 7,1 orde e 14%
- **Da provare**: Luca: se il mana sale troppo piano o troppo in fretta, e se le orde piu piene pesano. Numeri nella voce 38 di `SOSPESI.md`
- **Note/rischi**: il computer usa poco cura, sparizione e spallata, quindi la misura vale poco per quelle. Regole scritte in `prova-luca/MORTI.md`. Il mana sta sopra il bottino della v0.86: `BattagliaMana` estende `BattagliaBottino`, `partita_mana.gd` estende `partita_bottino.gd`

### 2026-12-25 15:00 - Finestre destre del menu a tema per modalita
- **Chi**: Nicholas (scelta) + Kael
- **PR/commit**: branch `kael/finestre-tematiche`
- **Cosa e cambiato**: la radio del menu principale non e stata toccata. La finestra a destra ora ha il tema della voce scelta: Deathmatch blu contro rosso con VS, Sopravvivenza zombie verde tossico con pericolo biologico, Cooperativa oliva/ambra stessa squadra, Opzioni tecnico, Come si gioca manuale da campo, Crediti piastrina. Banda decorativa, titolo, sottotitolo, bordo e bottoni seguono il tema.
- **File/aree**: `prova-luca/interfaccia/menu.gd`, nuovo `prova-luca/interfaccia/finestre_tematiche.gd`, `prova-luca/tests/prova_menu.gd`
- **Test**: `prova_menu` OK con asserzioni sui sei temi e radio intatta; screenshot zombie guardato, altri in corso. VERSIONI non alzata: prenotata da Claude.
- **Da provare**: Nicholas/Luca le sei finestre dal menu, leggibilita e tema
- **Note/rischi**: solo grafica finestra destra, funzioni invariate

### 2026-12-25 14:48 - Supermercato e Ospedale alla pari (v0.87)
- **Chi**: Nicholas (scelta) + Claude
- **PR/commit**: su `main` da `claude/armi`
- **Cosa e cambiato**:
  - in queste due mappe il primo turno e corto: una sola azione a soldato, per tutte e due le squadre. Prima al Supermercato rallentava solo chi cominciava, all'Ospedale nessuno
  - chi comincia ha una carta in piu a testa: col solo turno corto vinceva ancora il 40-42%
  - si legge nella finestra della radio prima di scegliere, e in alto quando tocca per la prima volta. Chi viene soppresso nel turno corto resta fermo
- **File/aree**: `carte/inizio.gd`, `carte/battaglia_tattica.gd` (`accorcia`), `partita/partita_carriera.gd`, `interfaccia/sorteggio.gd`, `online/rete.gd` (`PROTOCOLLO` 9), `tests/prova_mosse.gd`, nuova `tests/prova_primo_turno.gd`, `CARTE.md`
- **Test**: 78 prove automatiche OK e comandi 10 OK. Due copie online giocate anche all'Ospedale. 400 partite del computer per mappa: chi comincia vince il 49% al Supermercato (prima 66%) e il 51% all'Ospedale (prima 39%). Rimisurate le altre quattro, 200 partite l'una: fra 46% e 55%, lasciate come sono
- **Da provare**: se il primo turno cosi corto diverte; se la carta in piu si sente
- **Note/rischi**: i numeri vengono dal computer contro se stesso, fra persone possono cambiare. La carta in piu e una scelta di Claude, in prova (voce 37 di `SOSPESI.md`). Online la v0.87 non si collega con quelle di prima. La Sopravvivenza zombie non cambia

### 2026-12-25 14:20 - Sopravvivenza zombie: ogni cosa al suo posto, e armi nell'equipaggiamento (v0.86)
- **Chi**: Luca (idea e scelta) + Claude
- **PR/commit**: PR da `claude/charming-dirac-g4dx0m`
- **Cosa e cambiato** (solo Sopravvivenza zombie, il DeathMatch non cambia):
  - **scaffale dei farmaci** con la croce verde, uno per meta mappa: solo roba medica, mai vuoto
  - **casse militari** basse e rettangolari, 4 a partita in posti sempre diversi: il coperchio si alza, l'arma esce e gira. E sempre un'arma adatta a chi apre. Le armi da fuoco ormai stanno solo li e nella cassa della pausa
  - riquadro **ARMI** a sinistra, sopra le ferite: pistola, due armi trovate, ferro. L'arma trovata va li, non in mano: imbracciarla costa **1 azione** (clic, o N). Scarica, si torna alla pistola gratis
  - ogni posto ha la sua roba: colpi nelle casse di legno, ferri nei furgoni, cibo ai banchi. Da lontano un segno dice dove sono farmaci e armi
  - i tasti in alto a sinistra stanno in due colonne, per far posto al riquadro
  - **corretto un difetto gia pubblicato**: un morto in capo alla mappa poteva restare fermo per sempre, e l'orda non finiva
- **File/aree**: nuovi `carte/{bottino,battaglia_bottino}.gd`, `partita/partita_bottino.gd`, `effetti/cassa_militare.gd`, `interfaccia/armi_zombie.gd`, `strumenti/bottino.py`, `mappe/modelli/p_cassa_militare*`; cambiati `carte/{zombie,cpu_zombie}.gd`, `partita/{partita_zombie,partita_superstiti}.gd`, `partita/partita_zombie.tscn`, `interfaccia/zaino_zombie.gd`, `mappe/mappa_supermercato_zombie.gd`
- **Test**: 77 prove automatiche OK, due nuove: `prova_bottino` (regole) e `prova_bottino_scena` (cassa che si apre, riquadro, cambio, due orde giocate). 44 notti del computer: 27% vinte, uguale a prima, 7,9 orde in media contro 7,2. Guardati a schermo cassa, riquadro, scaffale e mappa. NOT VERIFIED: la build su Windows e i suoni a orecchio
- **Da provare**: se 1 azione per cambiare arma e il prezzo giusto; se 4 casse militari bastano; se il riquadro si legge bene
- **Note/rischi**: numeri scelti da Claude, in prova (voce 36 di `SOSPESI.md`). Per Nicholas: le casse armi di metallo della v0.85 nella mappa zombie tornano legno e frutta, perche li il posto dice cosa contiene; le altre mappe non cambiano. Per chi fa il mana: la catena ora e `BattagliaOndate` -> `BattagliaBottino` e `partita_ondate` -> `partita_bottino`; chi arriva secondo si aggancia in cima

### 2026-12-25 14:12 - Armi nelle casse, cassa nuova e online che non si blocca (v0.85)
- **Chi**: Nicholas (idea e scelta) + Claude
- **PR/commit**: su `main` da `claude/armi`
- **Cosa e cambiato**:
  - le armi sbloccate vincendo si trovano anche in partita: una cassa armi su tre ne da una, fra quelle che il ruolo puo portare. Chi la trova la impugna subito e la sua gli resta addosso, sulla schiena o nella fondina. N le scambia, gratis, una volta a turno. Due armi a testa, non di piu. Le trova e le usa anche il computer
  - si apre un contenitore nuovo, la **cassa armi** di metallo: quattro petali, una ruota che salta via, luce ambra dalle fessure finche e piena. L'arma esce dalla carta in 3D, gira e fa vedere i numeri contro quelli della vecchia. La **cassa di legno** resta sulle sei mappe solo come riparo che si rompe. Scelta di Nicholas
  - sopra le carte c'e la targa delle due armi; col mouse sul nemico si legge anche cosa ha addosso
  - **online: corretti difetti gia pubblicati**, trovati facendo giocare due copie vere del gioco. DeathMatch si bloccava a fine primo turno e la cooperativa al primo round, i comandi dei quattro operatori nuovi venivano rifiutati, il soldato scelto saltava a ogni mossa, chi caricava la mappa piu tardi perdeva le prime mosse. Se le due partite diventano diverse, si rimettono pari da sole
  - le foto nella scelta mappa sono rifatte con le casse nuove: le scatta `strumenti/scatta_mappe.gd`
- **File/aree**: nuovi `carte/{battaglia_armi,cpu_armi}.gd`, `partita/partita_armi.gd`, `effetti/cassa_armi.gd`, `operatori/arma_addosso.gd`, `interfaccia/{foto_arma,numeri_arma}.gd`, `strumenti/cassa_armi.py`; cambiati `effetti/{apertura_cassa,piede_di_porco}.gd`, `carte/{battaglia_carte,unita_carte,cpu_tattica,carta_vista}.gd`, `operatori/{pedina,scheletro}.gd`, `mappe/*.gd`, `strumenti/suoni_casse.py`; online: `partita/{partita,partita_coop,partita_carriera}.gd`, `online/rete.gd` (`PROTOCOLLO` 8), `audio/musica.gd`; una riga in `interfaccia/stile.gd` (`sfuma`) e in `partita/partita_zombie.gd` (`_rombo`) contro due avvisi che ogni tanto uscivano in console
- **Test**: 75 prove automatiche OK e comandi 10 OK, col lavoro di Luca della v0.83 e v0.84 gia dentro. Tre nuove: `prova_casse_armi` (regole e computer), `prova_armi_scena` (scoperta, targa, tasto N), `prova_online_due` (due copie, 60 mosse per modalita, una che carica in ritardo, una guastata apposta, chi rientra). Due partite intere online fra due copie: 98 e 142 mosse, nessuna rifiutata, stesso stato. 720 partite del computer: numeri in `CARTE.md`. Guardati a schermo scoperta, targa, cambio arma, casse su tutte le mappe
- **Da provare**: se una cassa su tre e il numero giusto; se si capisce che il legno non si apre; l'online da due case, NOT VERIFIED
- **Note/rischi**: i numeri li ha scelti Claude, in prova (voce 34 di `SOSPESI.md`). Online la v0.85 non si collega con quelle di prima. Supermercato e Ospedale non sono pari fra chi comincia e chi no, ed era cosi anche prima (voce 35). NOT VERIFIED: i suoni nuovi a orecchio, la build su Windows, i fotogrammi al secondo con la grafica integrata

### 2026-12-25 13:45 - Zombie senza neon e versi nuovi (v0.84)
- **Chi**: Luca + Claude
- **PR/commit**: PR da `claude/amazing-edison-mypmc6`
- **Cosa e cambiato** (richiesta di Luca, solo grafica e suoni: regole e numeri uguali):
  - gli zombie non hanno piu il contorno acceso, la luce per terra e la pedana: resta un cerchiolino viola sottile. Nome e stemma restano. I boss passano dal rosa al viola, riconoscibili da corona e barra della vita
  - il supermercato della Sopravvivenza ha colori piu spenti e luce fredda, con sangue secco, strisciate e sporco sul pavimento. In DeathMatch la mappa e uguale a prima
  - i versi sintetizzati sono sostituiti da registrazioni vere: lamenti, rantoli, ringhio quando si accorgono di qualcuno, piedi trascinati a ogni passo, morsi, pasto, cadute, orda. Le razze grosse hanno una voce bassa
- **File/aree**: `operatori/pedina_morto.gd`, `effetti/orda_vista.gd`, `effetti/notte_zombie.gd` e `effetti/versi_morti.gd` (nuovi), `partita/partita_{zombie,orda,ondate}.gd`, `interfaccia/icone_morti*`, `strumenti/icone_morti.py` (tre colori dei boss), `audio/effetti/morto_*` (nuovi)
- **Test**: 71 prove del gioco OK, con `prova_versi_zombie` nuova e `prova_orda_scena` che ora controlla che il neon non ci sia; schermate guardate. Non provato: i suoni a orecchio
- **Da provare**: i versi a orecchio, volumi compresi: qui l'audio non si sente
- **Note/rischi**: la musica della modalita non e stata toccata, la chiede Luca a Nicholas. I modelli degli zombie si rifaranno piu avanti. Le fonti sono CC0; se Nicholas vuole nominarle anche nel gioco, vanno in `audio/crediti.gd` (occupato, non toccato)

### 2026-12-25 13:40 - Il gioco non si blocca piu: memoria e cambi di scena (v0.83)
- **Chi**: Luca (segnalazione: gioco e Godot inchiodati all'avvio) + Claude
- **PR/commit**: branch `claude/charming-dirac-g4dx0m`
- **Cosa e cambiato**:
  - **memoria**: `interfaccia/anteprime_mappa.gd` teneva le foto delle mappe come testo (650 KB) e Godot ci spendeva 2 GB a ogni avvio. Ora sono JPG in `interfaccia/anteprime/`. Picco all'avvio: gioco pubblicato da 1321 a 370 MB, lanciato dal progetto da 2,3 GB a meno di 0,5, editor da 2,9 a 1 GB
  - **cambi di scena**: entrando o uscendo da una partita le azioni a meta continuavano fuori dall'albero e davano SCRIPT ERROR. Lanciando il gioco da Godot il debugger si ferma li e la finestra non risponde piu. Ora la scena vecchia si butta subito: `Musica.cambia_scena(percorso)`
  - **online**: chiudere il gioco appena aperta la stanza aspettava il router per 9 secondi, ora meno di 3; chiudere e riaprire la stanza di fretta non avvia piu due ricerche insieme
- **File/aree**: `interfaccia/anteprime_mappa.gd` e `interfaccia/anteprime/`, `audio/musica.gd`, `partita/partita.gd` (`_cambia_mappa`), `online/rete.gd` (`_avvia_upnp`, `_lavoro_upnp`), `strumenti/anteprime_mappa.py`, `tests/prova_blocchi.gd` (nuova)
- **Test**: 71 prove automatiche OK. La prova nuova prima dava 2575 MB e 147 errori, ora 290 MB e nessuno. Altre 21 partite su tutte le mappe, contro il computer, in cooperativa e zombie, lasciate a meta: nessun errore, nessun blocco, fotogramma peggiore 76 ms senza grafica
- **Da provare**: Luca sul suo PC, da dove si era bloccato
- **Note/rischi**: il blocco di Luca non e stato visto sul suo PC, solo riprodotte due cause che lo spiegano. NOT VERIFIED: Windows e scheda video vera

### 2026-12-25 12:05 - Build di nuovo verde con l'online acceso, e due ritocchi (v0.82)
- **Chi**: Nicholas + Claude
- **PR/commit**: su `main` da `claude/armi`
- **Cosa e cambiato**:
  - la build col relay acceso (`1a70d53`) era fallita, quindi l'online di Kael non era ancora nel launcher: ci arriva con questa. Il gioco era a posto, sbagliava la prova: `prova_online` chiamava il server vero di Render, che rispondendo cambiava il codice a meta prova. Adesso le prove dell'online restano dentro il PC
  - chi vince e preme subito Rigioca, Menu o un altro pulsante di fine partita prima vede cosa ha sbloccato, poi va dove voleva. Prima quella finestra andava persa: succedeva anche con le mosse
  - l'Ombra che chiude la partita da nascosta restava velata nel finale: era un errore in `_riappare`, ora si rivede
- **File/aree**: `tests/prova_online.gd`, `partita/partita_carriera.gd` (`_button`, `_prima_lo_sblocco`), `carte/battaglia_operatori.gd` (`_riappare`), `tests/prova_{mosse,operatori}.gd`
- **Test**: 70 prove automatiche OK, comandi 10 OK, finale dell'Ombra guardato. In piu due copie del gioco si sono parlate passando dal server vero di Render, col solo codice di 6 caratteri, in cooperativa e in DeathMatch: codice in 0,4 secondi a server sveglio, mosse in circa 0,15
- **Da provare**: Nicholas e Luca da due case, NOT VERIFIED
- **Note/rischi**: una prova non deve mai dipendere da un server su internet: per il relay c'e `prova_relay.gd`, che ne accende uno sul PC

### 2026-12-25 11:33 - Armi da sbloccare vincendo (v0.81)
- **Chi**: Nicholas (scelta) + Claude
- **PR/commit**: su `main` da `claude/armi`
- **Cosa e cambiato**: le armi di serie ci sono da subito, le altre 16 si aprono vincendo contro il computer, anche in cooperativa. Ogni vittoria apre due cose nuove, contando GUARDIA e REAZIONE di Luca: in 9 vittorie si ha tutto, e quelle gia fatte valgono. Dopo la vittoria, finito il riepilogo (prima la finestra lo copriva quasi subito; un click sul riepilogo lo salta), si apre una finestra con l'arma in 3D che gira, i numeri, chi la porta e PROVALA per sentirla sparare. In SCEGLI LA SQUADRA chi puo usare l'arma appena aperta ha il segno ARMA NUOVA. Nell'ARMERIA quelle chiuse hanno il lucchetto e quante vittorie mancano: si guardano e si provano, ma in partita resta quella scelta prima. Il nemico pesca solo fra le armi aperte da chi gioca, come gia faceva con le mosse. La sopravvivenza zombie non cambia. **Corretto**: a fine partita la finestra di cio che si sblocca non rispondeva al mouse (in cooperativa dalla v0.49, in partita singola dalla v0.78; solo i tasti), perche lo sfondo di fine partita veniva rimesso per ultimo nella scena e prendeva lui i click. **Corretto**: la vampa dello sparo nell'ARMERIA usciva bianca e tagliata, ora e di fuoco come in partita.
- **File/aree**: `interfaccia/carriera.gd` (la scala), `interfaccia/sblocco.gd` e `vetrina_arma.gd` (la finestra), `effetti_vetrina.gd` e `vampa_vetrina.gdshader` (la vampa nelle vetrine), `scelta_arma.gd`, `selezione_squadra.gd`, `stile.gd` (lucchetto), `menu.gd` (aiuto), `operatori/libreria.gd`, `carte/armeria.gd` (`a_caso`), `partita/partita_carriera.gd`, `riepilogo.gd` (`finito()`, e via un avviso in console)
- **Test**: 70 prove automatiche OK, piu `prova_comandi` (10 OK). Nuova `tests/prova_carriera.gd`: la scala, i lucchetti, cosa pesca il computer, la finestra. `prova_mosse` adesso preme PROVALA e RICEVUTO con un click vero, anche in cooperativa: senza la correzione si ferma. Guardati a schermo, con un mouse che si muove davvero: fine partita con le due finestre, ARMERIA con tre vittorie, SCEGLI LA SQUADRA, COME SI GIOCA
- **Da provare**: se il ritmo piace, due cose a vittoria; se l'ordine e giusto; se all'inizio il nemico con le sole armi di serie va bene
- **Note/rischi**: ordine e ritmo li ha scelti Claude, in prova (voce 29 di `SOSPESI.md`). Chi usava un'arma ancora chiusa si ritrova quella di serie. NOT VERIFIED: i suoni a orecchio, la build su Windows, l'online fra due PC

### 2026-12-25 11:18 - Relay online acceso su Render
- **Chi**: Nicholas + Kael (deploy Render fatto da Nicholas, gratis).
- **PR/commit**: branch `kael/relay-render`.
- **Cosa e cambiato**: il relay e acceso davvero: `RELAY_URL` punta a `wss://war-or-death.onrender.com`. Chi crea la stanza online riceve un codice breve di 6 caratteri da passare all'altro; entrambi si collegano in uscita al relay, niente port forwarding, niente porte sul router, CGNAT non blocca. Resta anche la strada diretta ENet: chi incolla il codice completo la prova per 4 secondi e passa da solo al relay se non entra. Nota Render gratis: dopo un po' di inattivita il relay dorme e la prima stanza puo metterci circa un minuto a svegliarlo.
- **File/aree**: `prova-luca/online/rete.gd` (solo `RELAY_URL` e commento), `MODIFICHE.md`.
- **Test**: health Render verificato live (`ok`, servizio `war-or-death-relay`); prove relay/online in locale prima del merge.
- **Da provare**: Nicholas e Luca da due case: crea stanza, codice 6 caratteri, entra, pronti, avvia, in cooperativa e in DeathMatch; anche rientro dopo chiusura.
- **Note/rischi**: prima stanza lenta se Render dorme; prova da due case MANUAL TEST REQUIRED.

### 2026-12-25 10:50 - Roster: tabella con i nuovi operatori ed equilibrio rimisurato
- **Chi**: Claude per Nicholas.
- **PR/commit**: branch `claude/armi`, unito su `main`.
- **Cosa e cambiato**: solo documenti, il gioco resta alla v0.80. In `prova-luca/CARTE.md` la tabella delle armi dice quali portano Cinofilo, Granatiere, Ombra e Comandante, e che contro gli zombie si trovano frugando. La voce 29 di `SOSPESI.md` ora chiede solo i numeri e se sbloccarle vincendo.
- **File/aree**: `prova-luca/CARTE.md`, `SOSPESI.md`.
- **Test**: equilibrio rimisurato con fisica, crolli e fuoco (v0.80): 120 partite del computer per ognuna delle 16 armi nuove, su Magazzino, Uffici e Ospedale, un soldato con quell'arma contro una squadra di serie. Vince fra il 43% (MUFLONE) e il 61% (ISTRICE, NIBBIO), margine 9 punti: come prima della fisica (41-61%), nessun numero toccato. Guardati i quattro operatori nuovi nell'ARMERIA con sedici armi in mano: impugnature giuste, testa e canna sempre nel quadro.
- **Da provare**: come si sentono le armi in mano a una persona: il computer non gioca come noi.
- **Note/rischi**: nessuno.

### 2026-12-25 04:40 - Ombra e Comandante (v0.80)
- **Chi**: Luca + Claude (idea di Luca, "ed altri così, vedi tu"; numeri e dettagli scelti da Claude, `docs/proposta-operatori.md`)
- **PR/commit**: branch `claude/charming-dirac-g4dx0m`
- **Cosa e cambiato**: altri due operatori nella libreria, che ora ne ha dieci. L'**Ombra** (T, 1 azione) sparisce: il nemico e le sue telecamere non la vedono fino all'inizio del suo turno dopo. Si scopre se attacca, se si ferisce, se un nemico le sta accanto (la vede solo finche resta li) o se c'e il drone. Non puo sparire nel turno in cui ha attaccato. Il suo coltello fa 1 danno in piu. Il **Comandante** (T, 1 azione, una volta per turno) da un'azione in piu a un compagno entro 3 caselle. Il computer li usa e li pesca per le sue squadre a caso.
- **File/aree**: nuovi `carte/{ombra,comando}.gd`, `operatori/ombra.gdshader`, modelli, ritratti e suoni `ombra`, `comandante`, `op_{sparisce,riappare,ordine}`. Cambiati `carte/{battaglia_operatori,cpu_operatori,battaglia_carte,battaglia_tattica,coltello,cpu_squadra,unita_carte,armeria}.gd`, `partita/{partita_operatori,partita_coop,partita_coltello,partita_carte,partita}.gd`, `operatori/{unit,libreria,pedina}.gd`, `interfaccia/{stile,menu,selezione_squadra}.gd`, `strumenti/`. `PROTOCOLLO` online da 6 a 7.
- **Test**: 69 prove automatiche e quella dei comandi, tutte OK, con casi nuovi per sparizione, guardia, telecamera, drone, granata, coltello, ordine e cooperativa; 8 partite intere fra computer coi due nuovi senza mosse rifiutate. Forza, 40 partite a confronto (margine 15 punti): Ombra 23, Comandante 24, insieme 27. Guardate le schermate di scelta squadra, sparizione e ordine
- **Da provare**: se l'Ombra e troppo forte in mano a una persona, se si capisce quando e nascosta e quando no, se il Comandante vale il posto. In cooperativa un soldato che ha gia agito rientra nel giro se riceve l'ordine.
- **Note/rischi**: numeri in prova, raccolti in `carte/ombra.gd` e `carte/comando.gd`. Suoni mai ascoltati da una persona, online tra due PC NOT VERIFIED. Parlano con le voci del Cecchino e dell'Assalto.

### 2026-12-25 02:42 - Cinofilo col cane robot, Granatiere e cassa speciale (v0.79)
- **Chi**: Luca + Claude (idee di Luca; numeri e dettagli scelti da Claude su sua delega, `docs/proposta-operatori.md`)
- **PR/commit**: branch `claude/charming-dirac-g4dx0m`
- **Cosa e cambiato**: due operatori nuovi nella libreria. Il **Cinofilo** mette a terra un cane robot (T, 1 azione) che a fine turno corre da solo dal nemico e morde. Il **Granatiere** ha un lanciagranate (T, al posto del tiro) con tre tipi di colpo: esplosivo, incendiario, stordente. Altri colpi arrivano dalla carta COLPO SPECIALE, nel mazzo solo se in squadra c'e lui. Dal round 3 arriva la **cassa speciale**: chi la apre ricarica colpi, dardi, telecamera e cane di tutta la squadra. Il computer usa tutto quanto, e li pesca anche per le sue squadre a caso.
- **File/aree**: nuovi `carte/{cane,lanciagranate,battaglia_operatori,cpu_operatori}.gd`, `partita/partita_operatori.gd`, `operatori/{unita_cane,pedina_cane}.gd`, `effetti/operatori_vista.gd`, `strumenti/{cane_robot,suoni_operatori,carta_colpo}.py`, modelli, ritratti, `audio/effetti/op_*`, `audio/armi/*lancia*`, due prove. `partita.tscn` e `partita_coop.gd` ora partono da `partita_operatori.gd`. Poche righe in `operatori/{unit,libreria,pedina}.gd`, `carte/{unita_carte,armeria,carte,carta_vista}.gd`, `partita/{partita,partita_carte,cronaca}.gd`, `interfaccia/{menu,stile,selezione_squadra}.gd`. `PROTOCOLLO` online da 5 a 6.
- **Test**: tutte le prove automatiche, comprese le due nuove (regole e scena). Guardate le schermate di cane, morso, mira, scoppio, fuoco, stordente e cassa. Partite del computer: vedi `CARTE.md`.
- **Da provare**: se il cane che fa da solo piace o si vuole comandare; se il Granatiere e troppo forte; i suoni a orecchio; online tra due computer veri.
- **Note/rischi**: online la v0.78 e la v0.79 non si collegano. Nella Sopravvivenza zombie i due nuovi combattono senza cane e senza lanciagranate. I due nuovi usano le voci di Genio e Pesante. L'immagine della carta COLPO SPECIALE e provvisoria: se Nicholas vuole, la fa lui (`carte/immagini/colpo.jpg`, 640x904).

### 2026-12-25 03:22 - Fuoco vivo, benzina, acqua e corrente (v0.78)
- **Chi**: Luca + Claude (regole e numeri scelti da Luca, `docs/proposta-fisica.md` §4 e §5)
- **PR/commit**: branch `claude/amazing-edison-mypmc6`
- **Cosa e cambiato**: terza e ultima parte della fisica che conta. Legno, cartone e stoffa accanto alle fiamme prendono fuoco a fine round, fanno fumo e finiscono in cenere. Cliccando un barile si sceglie se farlo saltare o bucarlo: bucato lascia una scia di benzina da accendere. Frigoriferi, distributori e serbatoi colpiti allagano il pavimento; quello che e elettrico, se si rompe accanto all'acqua, da la scossa. Pozze, benzina, scariche e fiamme sugli oggetti si vedono e si sentono, e l'anteprima dice dove arrivano.
- **File/aree**: nuovi `carte/{incendio,corrente,battaglia_elementi}.gd`, `partita/partita_elementi.gd`, `effetti/liquidi.{gd,gdshader}`, `strumenti/suoni_elementi.py`, `audio/effetti/el_*.ogg`, `tests/prova_elementi.gd`, `tests/prova_elementi_scena.gd`. `BattagliaFisica` ora estende `BattagliaElementi`, `partita_fisica.gd` estende `partita_elementi.gd`. Poche righe in `carte/{battaglia_fisica,crolli,tavola_carte,cpu_fisica,cpu_tattica,reazione}.gd`, `mappe/{board,mappa_ospedale}.gd`, `partita/{partita_fisica,partita_tattica,cronaca}.gd`
- **Test**: tutte le prove automatiche, comprese le due nuove. `prova_tattica_schermo` ora clicca anche FAI SALTARE, perche il barile chiede cosa fare. 600 partite del computer, 100 per mappa: chi comincia vince il 51% (tra 46 e 56 a seconda della mappa, margine 10), 10,2 round, la fisica fa il 3,2% dei danni.
- **Da provare**: se la scelta sul barile rallenta; se il fuoco si allarga abbastanza; i suoni nuovi a orecchio; online tra due computer veri.
- **Note/rischi**: online la v0.77 e la v0.78 non si collegano. Il computer usa la benzina di rado. Un oggetto prende fuoco, o qualcosa si allaga, una partita su quattro. Le righe per COME SI GIOCA mancano finche `interfaccia/menu.gd` e occupato.

### 2026-12-25 03:16 - Crolli e corsie del Supermercato (v0.77)
- **Chi**: Luca + Claude (regole e numeri scelti da Luca, `docs/proposta-fisica.md`)
- **PR/commit**: branch `claude/amazing-edison-mypmc6`
- **Cosa e cambiato**: seconda parte della fisica che conta. Scaffali, librerie, armadi, schedari, distributori, server, mattoni, bancarelle, fari e lampioni, quando si rompono, cadono di una casella (il lampione due) lontano da chi ha sparato: 2 danni a chi c'e sotto, che finisce li accanto. Resta un mucchio che ripara e chiude il passo, e regge 3 attacchi; se taglierebbe in due la mappa ci si cammina sopra. Se tocca un'altra cosa alta cade anche quella. Le corsie del Supermercato sono 18 pezzi che si rompono e cadono come il resto. Puntando un nemico o una granata si vedono le caselle dove cade e su chi. Il computer lo usa e lo teme.
- **File/aree**: nuovi `carte/crolli.gd`, `tests/prova_crolli.gd`, `tests/prova_crolli_scena.gd`. Toccati `carte/{battaglia_fisica,tavola_carte,cpu_fisica,cpu_tattica}.gd`, `mappe/{board,mappa_supermercato}.gd` (`Board.corsie`), `partita/{partita_fisica,partita_tattica}.gd`, `effetti/{danni,ripari,dettagli_supermercato}.gd`, `audio/suoni_materiali.gd`. `PROTOCOLLO` online da 3 a 4.
- **Test**: tutte le prove automatiche, comprese le due nuove. 600 partite del computer, 100 per mappa: chi comincia vince il 52%, 10,3 round, la fisica fa il 2,7% dei danni. Guardate le schermate di anteprima, caduta e mucchio al Supermercato e negli Uffici. NOT VERIFIED: online tra due PC veri, suoni a orecchio.
- **Da provare**: se 2 danni sono giusti; se il mucchio che chiude il passo aiuta o da fastidio.
- **Note/rischi**: online la v0.76 e la v0.77 non si collegano. Il computer fa cadere qualcosa addosso a qualcuno una volta ogni 12 partite circa: una persona che lo cerca di piu. Le corsie tra loro non fanno domino, sono a 3 caselle (voce 28 di `SOSPESI.md`). Al Supermercato chi comincia vince il 44% (margine 10 punti). Mancano fuoco che si allarga, acqua e corrente.

### 2026-12-25 03:15 - Il colpo decisivo segue il corpo (v0.76)
- **Chi**: Claude per Nicholas (difetto visto registrando il video delle armi).
- **PR/commit**: branch `claude/armi`, unito su `main`.
- **Cosa e cambiato**: da quando i corpi cadono con la fisica, un colpo grosso li butta indietro anche di 1,2 metri. La camera del colpo decisivo restava sulla casella: con NIBBIO e TALPA il corpo usciva dallo schermo, col MASTINO finiva sul bordo. Ora la camera lo segue con dolcezza e lo tiene al centro, sopra la scritta. Scegliendo da dove guardare controlla anche che il punto in cui cade non sia coperto.
- **File/aree**: `effetti/colpo_decisivo.gd`, `tests/prova_finale.gd` (nuovo controllo con quattro armi). Vale anche per la Sopravvivenza zombie, che usa la stessa camera.
- **Test**: tutte le prove automatiche OK. Corpo sullo schermo a 0,54 e 0,52 con tutte e quattro le armi (prima a 1,11 e 0,74 col NIBBIO). Guardato il filmato.
- **Da provare**: se in partita si legge bene chi cade, anche vicino ai muri.
- **Note/rischi**: nessuno.

### 2026-12-25 03:10 - Sopravvivenza zombie a orde (v0.75)
- **Chi**: Claude per Luca ("vorrei che la giocata si svolgesse in orde man mano piu difficili... si inizia tutti con la pistola e poi man mano si trovano armi. Giubbotti anti proiettile. E altri gadget utili").
- **PR/commit**: branch `claude/charming-dirac-g4dx0m`, unito su `main`.
- **Cosa e cambiato**: al posto dei 15 round ci sono dieci orde contate, un round di pausa tra una e l'altra (scelta di Luca), nessun avviso su cosa arriva, l'uscita dopo la decima. Si parte tutti con la pistola GRILLO del roster di Nicholas, che non finisce mai i colpi. Le altre armi del roster si trovano frugando: ognuno trova solo quelle del suo ruolo, le migliori nelle orde piu avanti, coi colpi contati; scarica, l'arma resta in attesa di altri colpi. Nuovi: giubbotto leggero e pesante, torretta, radiosveglia, adrenalina, cassa della pausa, tasto PRONTI, contatore delle orde. Un boss alla quinta orda, due alla decima. DeathMatch e cooperative non cambiano.
- **File/aree**: nuovi `carte/{ondate,battaglia_ondate,cpu_ondate}.gd` (numeri in `ondate.gd`), `partita/partita_ondate.gd`, `effetti/gadget_vista.gd`, `interfaccia/{avviso_orde,tasca_ondate,icone_gadget}.gd`, `strumenti/{gadget,icone_gadget,suoni_gadget}.py`, otto suoni `audio/effetti/orde_*`, tre modelli. Agganci in `carte/{arsenale,battaglia_zombie,cpu_superstite,zombie}.gd`, `partita/{partita_zombie,partita_superstiti}.gd`, `operatori/pedina_superstite.gd`, `interfaccia/{zaino_zombie,menu}.gd`.
- **Test**: `prova_ondate` e `prova_ondate_scena` nuove; tutte le altre OK. Schermate guardate. Partite finte del computer: 5 vinte su 28, nessuna bloccata.
- **Da provare**: quanto e dura davvero giocata da una persona, e quanto dura una partita. I suoni dei gadget a orecchio.
- **Note/rischi**: numeri in prova, voce 30 di `SOSPESI.md`. Le regole a 15 round restano nel codice come base (`partita_orda.gd`), fuori dal menu.

### 2026-12-25 03:05 - ARMERIA: soldato e canna interi anche con le armi lunghe (v0.74)
- **Chi**: Claude per Nicholas (difetto della v0.72, visto registrando il video).
- **PR/commit**: branch `claude/armi`, unito su `main`.
- **Cosa e cambiato**: con NIBBIO e AIRONE la camera della vetrina seguiva la canna e tagliava la faccia del soldato, con ORSO e MOLOSSO quasi. Ora si allarga quanto serve all'arma e li tiene dentro tutti e due, a riposo, in ricarica e mentre sparano. Le armi corte si vedono come prima.
- **File/aree**: `interfaccia/scelta_arma.gd`, `tests/prova_armeria.gd` (nuovo controllo su tutte le armi di tutti i ruoli).
- **Test**: tutte le prove automatiche OK. Guardate le foto di NIBBIO, AIRONE, GHEPPIO, ORSO, MUFLONE e CINGHIALE in ricarica, a riposo e allo sparo.
- **Da provare**: niente di particolare.
- **Note/rischi**: nessuno.

### 2026-12-25 02:40 - Colpi veri e onda d'urto (v0.73)
- **Chi**: Luca + Claude (regole e numeri scelti da Luca, `docs/proposta-fisica.md`)
- **PR/commit**: branch `claude/amazing-edison-mypmc6`
- **Cosa e cambiato**: prima parte della fisica che conta. Un tiro mancato contro chi e allo scoperto prosegue per 4 caselle: puo prendere un altro soldato (50%, 1 danno, compagni compresi), far saltare un barile, rovinare un riparo, staccare un quadro, e sulla lamiera rimbalza una volta. Granate e barili spingono di una casella chi resta in piedi: contro muri, ripari e altri soldati 1 danno in piu, giu di un piano 2, trappole e fuoco scattano. Puntando un nemico o una granata si vede prima cosa puo succedere, senza svelare chi e nascosto. Scatoloni, divani e fioriere non riparano piu.
- **File/aree**: nuovi `carte/{battaglia_fisica,traiettoria,urto,materiali,cpu_fisica}.gd`, `partita/partita_fisica.gd`, `effetti/traiettoria_vista.gd`, `tests/prova_fisica.gd` e `prova_fisica_scena.gd`. Agganci di una riga in `partita/{partita_carte,partita_tattica,partita_coop}.gd`, `partita.tscn`, `carte/cpu_{carte,squadra,tattica}.gd`. Le mappe ora dicono alla tavola come si chiama ogni oggetto (`Board.cose`). `PROTOCOLLO` online da 2 a 3.
- **Test**: tutte le prove automatiche, comprese le due nuove. 1200 partite del computer, 100 per mappa con e senza: chi comincia vince il 52% (prima 55%), 10,2 round, la fisica fa il 2,5% dei danni. Guardate le schermate di linea, colpo vagante, frecce e spinta. NOT VERIFIED: online tra due PC veri, suoni a orecchio.
- **Da provare**: se si capisce subito la linea del colpo; se la spinta si vede bene; se il 50% ai compagni da fastidio.
- **Note/rischi**: online la v0.72 e la v0.73 non si collegano. In COME SI GIOCA mancano ancora le due voci sulla fisica: `interfaccia/menu.gd` e prenotato dalle orde, arrivano quando si libera. Nella Sopravvivenza zombie la fisica non c'e. Il Supermercato e la mappa piu sbilanciata: vince chi comincia il 43% (senza fisica 48%, margine 10 punti). Mancano crolli, fuoco che si allarga, acqua e corrente.

### 2026-12-25 02:28 - Roster di armi (v0.72)
- **Chi**: Claude per Nicholas ("fammi un roster di armi, ma senza problemi di licenze").
- **PR/commit**: branch `claude/armi`, unito su `main`.
- **Cosa e cambiato**: 22 armi in sei famiglie (5 pistole, 4 mitra, 5 fucili d'assalto, 3 a pompa, 3 di precisione, 2 mitragliatrici), con nomi di animali dei boschi. Forme disegnate da noi, nessun marchio, nessuna copia di un'arma vera; suoni nuovi tutti CC0. Sotto ogni operatore, in SCEGLI LA SQUADRA, c'e la sua arma: click e si apre l'ARMERIA, con il soldato che la impugna, i numeri a confronto con quella di serie e PROVALA. Cambiano danno, danno ai ripari, mira, gittata e passo; due sono silenziate e non svegliano nessuno. Ognuna ha il suo sparo e i suoi suoni di ricarica; revolver, doppietta e pompa si ricaricano con gesti loro, i fucili a pompa buttano cartucce rosse. L'avversario arriva con armi a caso, e col mouse si legge cosa imbraccia. Chi non sceglie gioca come prima.
- **File/aree**: nuovi `carte/armeria.gd` (tutti i numeri), `operatori/arma.gd`, `operatori/ricarica.gd`, `operatori/armi/`, `interfaccia/scelta_arma.gd`, `interfaccia/armi/`, `strumenti/armi.py`, `strumenti/icone_armi.gd`, `tests/prova_armeria.gd`, 16 voci in `audio/armi/`. L'arma e ora un pezzo a parte dal soldato: riesportati i sei modelli (aspetto uguale), scheletro da 14 a 19 ossa. Agganci in `operatori/`, `partita/`, `carte/`, `regole/`, `effetti/`, `audio/`, `interfaccia/`. `online/rete.gd`: solo `PROTOCOLLO` 2.
- **Test**: tutte le prove automatiche OK dopo aver unito i mostri di Luca (nuova `prova_armeria`), comandi veri nella finestra 10 su 10. Gli undici mostri confrontati con la v0.71: fermi, all'attacco e in marcia sono identici. Equilibrio: oltre 3000 partite del computer, chi cambia arma vince fra il 41 e il 61% (tabella in `CARTE.md`). Schermate guardate: ARMERIA, le 22 armi mentre sparano, ricariche, cadute, soldati alla distanza di gioco, infetti e superstiti. Una prova si e chiusa di colpo una volta su circa 700 lanci, per un difetto dell'audio di Godot che esce solo senza schermo e a fotogrammi liberi: rifatta 4 volte, sempre buona.
- **Da provare**: se i numeri convincono e quali armi non usa nessuno; suoni e ricariche a orecchio; se da lontano si capisce chi ha cosa.
- **Note/rischi**: numeri scelti da Claude, in prova (voce 29 di `SOSPESI.md`, tabella in `CARTE.md`). I nomi li ho cercati sul web e non risultano armi vere, ma non e un controllo legale dei marchi. Online: le due versioni devono essere uguali, una versione di prima e la v0.72 non si collegano; chi si unisce ha ancora le armi di serie. Sopravvivenza zombie: armi di serie, numeri di prima. `strumenti/posa_per_carta.gd` ora esporta il soldato senza arma: da completare quando servira un'altra illustrazione. NOT VERIFIED: suoni ascoltati da una persona, FPS su grafica integrata, Windows, online tra due PC.

### 2026-12-25 02:00 - Zombie: undici mostri, due boss, tutti viola (v0.71)
- **Chi**: Luca + Claude
- **PR/commit**: [PR 91](https://github.com/Akaoni97/war-or-death/pull/91)
- **Cosa e cambiato**: nella Sopravvivenza zombie i morti sono viola sulla mappa (pedana, anello, luce per terra e sul bordo del corpo), i boss magenta. Accanto al nome c'e lo stemma della razza, anche nei segnaposto di chi e stato visto prima. Otto razze nuove: Cane, Strisciante, Bestione, Vomitatore, Gonfio, Corazzato e i boss Macellaio e Vedova. La prima volta che se ne vede una esce la sua scheda; il boss ha l'annuncio e la vita in alto. Tabella con vita, passo e mestieri in `prova-luca/MORTI.md`. Bilanciamento: 5 colpi a testa, meno morti all'inizio. DeathMatch e Cooperativa non cambiano.
- **File/aree**: nuovi `carte/{battaglia_orda,bestiario,cpu_orda}.gd`, `operatori/{pedina_morto,scheletro_cane}.gd`, `effetti/orda_vista.gd`, `partita/partita_orda.gd`, `interfaccia/{icone_morti,avviso_morti}.gd`, 7 modelli, 12 stemmi, 10 suoni, `strumenti/{morti,icone_morti,suoni_morti}.py`; toccati `carte/{zombie,unita_zombie}.gd`, `partita/partita_zombie.gd` e `.tscn`
- **Test**: tutte le prove OK, con le nuove `prova_orda` (regole) e `prova_orda_scena` (ogni mossa speciale e due notti intere in scena). Guardate le schermate. Il superstite finto vince 22 notti su 80. NOT VERIFIED: i suoni sono stati generati e misurati, non ascoltati
- **Da provare**: se si distinguono bene a colpo d'occhio, se i boss ai round 6 e 12 sono giusti, volume e tono dei versi nuovi
- **Note/rischi**: numeri da confermare, voce 26 di `SOSPESI.md`. Il nuovo codice non usa il numero fisso delle ossa, in vista del roster di armi di Nicholas

### 2026-12-25 00:39 - Relay online senza port forwarding, pronto da accendere (v0.70)
- **Chi**: Nicholas + Kael
- **PR/commit**: branch `kael/online-relay` (release automatica da main se le prove passano)
- **Cosa e cambiato**: online pronto senza toccare il router. Server relay nuovo in `relay/` (Node zero dipendenze, Dockerfile, Render/Fly): codice stanza di 6 caratteri, entrambi collegati in uscita via wss, host autoritativo invariato (ospite intenti, host valida e conferma), ruolo mittente marcato dal relay, token rientro hashato, rate limit, stanze scadute pulite. Nel gioco `prova-luca/online/relay_client.gd` + doppio trasporto in `rete.gd`: con relay attivo l'host apre ENet e relay, mostra il codice di 6 caratteri e COPIA copia relay+diretto insieme; chi incolla prova ENet diretto 4 secondi poi passa da solo al relay, chi detta solo i 6 caratteri va dritto al relay. Rientro automatico con token e snapshot (messaggi lunghi spezzati sotto i 64 KB del relay). Stanza UI aggiornata (codice 6, nota relay). **`RELAY_URL` resta vuoto**: relay disattivato e online diretto identico a prima finche Nicholas sceglie l'hosting (Render gratis consigliato, passi in `relay/README.md`); nessuna iscrizione/spesa fatta.
- **File/aree**: nuovi `relay/server.mjs`, `relay/prova_relay.mjs`, `relay/Dockerfile`, `relay/render.yaml`, `relay/fly.toml`, `relay/README.md`, `prova-luca/online/relay_client.gd`, `prova-luca/tests/prova_relay.gd`; modifiche `prova-luca/online/rete.gd`, `stanza.gd`, versione v0.70 in `VERSIONI.md`/`carte/carte.gd`.
- **Test**: `node relay/prova_relay.mjs` 14/14 OK; Godot `prova_relay` OK (server locale vero, due istanze, codice 6, fallback diretto morto->relay, pronti/avvia/intenti, snapshot 90 KB spezzato e ricomposto, caduta+rientro token, solo codice 6); `prova_online` OK invariata.
- **Da provare**: MANUAL TEST REQUIRED dopo deploy: Nicholas crea account Render, deploy `relay/`, si valorizza `RELAY_URL`, poi prova Nicholas/Luca da due case (codice 6, fallback, rientro). Risveglio Render Free ~1 min alla prima stanza.
- **Note/rischi**: senza deploy il relay non e live e non va promesso come attivo. Lockstep come prima: non e anti-cheat da memoria.

### 2026-12-24 22:45 - Zombie: vetri, ferite e armi trovate (v0.69)
- **Chi**: Claude per Luca (mano libera sui dettagli, idea sua).
- **PR/commit**: branch `claude/charming-dirac-g4dx0m`, unito su `main`.
- **Cosa e cambiato**: solo la Sopravvivenza zombie. 14 finestre al Supermercato: si rompono col calcio del fucile, si ripuliscono dalle schegge, si scavalcano; con le schegge ci si taglia le braccia 3 volte su 4. Le rompe anche un colpo che ci passa, e da li entrano e mordono i morti. Ferite su testa, braccia, busto e gambe: taglio, morso o frattura, ognuna toglie qualcosa e vuole il suo rimedio. Bende, disinfettante e stecche si tengono e si passano al compagno. Si trovano piede di porco, mazza chiodata, ascia, fucile a pompa, mitraglietta silenziata, elmetto, guanti, giacca e stivali. Zaino a sinistra col corpo disegnato. Animazioni nuove per rompere, pulire, scavalcare e colpire, anche per i morti; suoni nuovi creati da zero.
- **File/aree**: nuovi `carte/finestre.gd`, `ferite.gd`, `arsenale.gd`, `tavola_zombie.gd`, `mappe/mappa_supermercato_zombie.gd`, `effetti/finestre_vista.gd`, `gesti_zombie.gd`, `vetro_zombie.gdshader`, `operatori/pedina_superstite.gd`, `partita/partita_superstiti.gd`, `interfaccia/zaino_zombie.gd`, `strumenti/suoni_finestre.py`, suoni `audio/effetti/vetr*`, `scavalca`, `osso`, `taglio`, `ferro_*`, `audio/armi/*pompa*`, `*silenziata*`, `tests/prova_zombie_finestre.gd`, `prova_zombie_ferite.gd`. Modifiche ai file zombie gia presenti. In comune una riga sola: `_voce_arma` in `partita/partita.gd`.
- **Test**: 55 prove su 55, comprese le due nuove (regole dei vetri, regole delle ferite) e la partita intera nella scena vera, dove ora si provano anche vetri, armi trovate, zaino e cure. Giocatore finto: 10 vittorie su 45. Schermate guardate: vetro che si rompe, pulizia, scavalco di soldati e zombie, armi in mano, zaino, regole, riepilogo. NOT VERIFIED: suoni ascoltati da una persona, fluidita su Windows.
- **Da provare**: se le ferite danno fastidio il giusto o solo fastidio, e se vale la pena passare dalle finestre. I suoni, a orecchio.
- **Note/rischi**: numeri di partenza in `finestre.gd`, `ferite.gd`, `arsenale.gd`; voce 25 di `SOSPESI.md`. Le finestre degli zombie non c'entrano con le vetrate dell'Ospedale: sono due cose separate.

### 2026-12-24 23:45 - Ospedale (v0.68)
- **Chi**: Claude per Nicholas.
- **PR/commit**: branch `claude/mappa-ospedale`, unito su `main`.
- **Cosa e cambiato**: sesta mappa, Ospedale 24x16 dalla tavola di Nicholas (LD-WAR-OSP05), su tre piani: corsie, atrio con accettazione, pronto soccorso, terapia intensiva e farmacia a terra; quattro sale operatorie al primo piano, con ballatoio, da cui si sale con le scale o sulle macerie di un crollo; un tunnel sotto il cortile, aperto a meta da un cratere. Nel cortile tenda da campo, ambulanza e sacchi. Dieci mobili nuovi si rompono a pezzi, le vetrate scoppiano dove passa il colpo, i monitor si spengono se colpiti. Pioggia solo nel cortile, lampi morbidi col tuono dopo, neon che cedono, corridoi che risuonano. Nessuna regola nuova: valgono quelle di Favela e Trincee.
- **File/aree**: nuovi `mappe/mappa_ospedale.gd`, `muratura_ospedale.gd`, `ospedale.gdshader`, 16 modelli `p_*`, `effetti/ambiente_ospedale.gd`, `dettagli_ospedale.gd`, `vetrate.gd`, `strumenti/ospedale*.py`, `suoni_ospedale.py`, 8 suoni, `tests/prova_mappa_ospedale.gd`; modifiche a `mappe/board.gd` (`muri_su`: muri che poggiano sul primo piano), `mappa.gd` (`livello`, `piede`), `carte/tavola_carte.gd`, `effetti/danni.gd` (segnali `traccia` e `scoppiato`), `ripari.gd`, `rottami.gd`, audio, scelta mappa e pianta, `partita_tattica.gd`.
- **Test**: 54 prove automatiche su 54, compresa quella dei comandi (10 su 10); online tra due istanze sullo stesso computer OK; 40 partite tra computer finite tutte, 17 a 23, primo sparo al round 2; costo del disegno alla pari col Magazzino; schermate da ogni lato, confronto col Magazzino, vetri e lampo guardati in video.
- **Da provare**: se tunnel e primo piano si capiscono al volo, i suoni a orecchio, FPS sui PC veri.
- **Note/rischi**: scelte di Claude da confermare nella voce 24 di `SOSPESI.md`. Caricata due volte a pochi minuti di distanza, stesso numero: nella seconda un colpo sul montante di una vetrata rompe anche le lastre accanto (prima, un colpo su tre non rompeva niente). Croce verde al posto della croce rossa: quel simbolo e protetto dalla Convenzione di Ginevra e nei giochi viene contestato. Manca la canzone: suona quella del Magazzino. FPS su grafica integrata, suoni ascoltati e online tra due PC NOT VERIFIED.

### 2026-12-24 22:00 - Sopravvivenza zombie (v0.67)
- **Chi**: Claude per Luca.
- **PR/commit**: branch `claude/charming-dirac-g4dx0m`, unito su `main`.
- **Cosa e cambiato**: modalita nuova, sotto DeathMatch nel menu. Da soli contro i morti nel Supermercato di notte: 15 round da resistere, poi si apre un'uscita. Colpi contati, bende e munizioni da frugare o passarsi, spari che attirano i morti, orda quando il rumore si riempie, morsi che sanguinano finche non si fasciano, caduti che si rialzano zombie. Tre morti con modello, movimenti e voci loro. Non c'e sorteggio ne scelta di mappa e avversario. La radio del menu ha sette tasti, un po piu bassi. DeathMatch e Cooperativa restano uguali.
- **File/aree**: nuovi `carte/zombie.gd`, `battaglia_zombie.gd`, `unita_zombie.gd`, `cpu_zombie.gd`, `cpu_superstite.gd`, `partita/partita_zombie.gd` e `.tscn`, `interfaccia/riepilogo_zombie.gd`, `operatori/pedina_zombie.gd`, `operatori/modelli/zombie_*`, `audio/effetti/zombie_*`, `strumenti/zombie.py`, `strumenti/suoni_zombie.py`, `tests/prova_zombie.gd`, `prova_zombie_scena.gd`. Agganci in `interfaccia/menu.gd`, `radio_menu.gd`, `audio/musica.gd`, `regole/battle.gd`, `carte/battaglia_tattica.gd`, `carte/allarme.gd`, `tests/prova_menu.gd`, `prova_radio.gd`.
- **Test**: tutte le prove OK, piu due nuove: le regole, e una partita intera nella scena vera. Schermate guardate: menu, partita, morso, rialzo, uscita, riepilogo. NOT VERIFIED: suoni ascoltati da una persona, fluidita su Windows con 16 morti in campo.
- **Da provare**: se e troppo dura o troppo facile, e se i morti fanno paura anche a orecchio.
- **Note/rischi**: numeri di partenza, tutti in `carte/zombie.gd`; voce 23 di `SOSPESI.md`. La canzone in partita e quella del Supermercato. Cooperativa, altre mappe e partita a oltranza dopo.

### 2026-12-24 21:48 - Armi vere e operatori che parlano (v0.66)
- **Chi**: Claude per Nicholas.
- **PR/commit**: branch `claude/audio-armi-voci`.
- **Cosa e cambiato**: ogni arma (sei ruoli e arma speciale) ha il suo sparo, preso da registrazioni di armi vere: la raffica e un suono solo, con i colpi al passo dei lampi, piu l'eco del posto e i bossoli. Chi e nascosto si sente lontano e senza direzione. Dopo ogni attacco si ricarica, con un suono per arma e il gesto del soldato: solo scena, i colpi non si contano. Gli operatori parlano in 25 momenti della partita, una voce per ruolo. In inglese 147 battute di persone vere. In italiano le registrazioni dei volontari non andavano ("inascoltabili", Nicholas): ora sono **sei voci create** per il gioco, tutte di uomini adulti, 326 battute scritte da noi e 10 grida di dolore di una persona vera (CC0), con Qwen3-TTS (Apache 2.0) a partire da una descrizione: nessuna persona vera copiata. Vale solo per le voci italiane: gli spari restano registrazioni vere. Il nemico nascosto non parla. In Opzioni si sceglie Italiano, Inglese o Mute. Nuovi anche granata, coltello, dardo, colpi che passano vicino. Crediti completi nel gioco.
- **File/aree**: nuovi `audio/armi.gd`, `voci.gd`, `battute.gd`, `crediti.gd`, `audio/armi/`, `audio/voci/`, `strumenti/suoni_armi.py`, `voci.py`, `voci_battute.txt`, `voci_crea.py`, `voci_copione.txt`, `voci_it/` (originali puliti), `tests/prova_armi.gd`, `prova_voci.gd`; modifiche a `audio/audio_gioco.gd`, `partita/partita*.gd`, `operatori/pedina.gd`, `scheletro.gd`, `interfaccia/menu.gd`, `radio_menu.gd`, `docs/CREDITI-AUDIO.md`.
- **Test**: 51 prove automatiche su 51, compresa quella dei comandi (10 su 10); battute finite ricontrollate col riconoscimento vocale; volumi misurati; opzioni, crediti e gesti guardati in schermata e in video.
- **Da provare**: tutto a orecchio (Claude misura, non sente): quale arma stona, quale voce non convince, se parlano troppo.
- **Note/rischi**: i vecchi campioni `sparo_*`, `voce_*`, `granata`, `dardo`, `ricarica_arma` e `bossolo` in `audio/effetti/` non servono piu: lasciati dove sono. **Per Steam** le voci italiane vanno dichiarate come contenuto fatto con l'intelligenza artificiale: scritto in `docs/CREDITI-AUDIO.md`.

### 2026-12-24 17:47 - Gittata delle armi allungata (v0.65)
- **Chi**: Claude per Luca.
- **PR/commit**: branch `claude/charming-dirac-g4dx0m`, unito su `main`.
- **Cosa e cambiato**: Cecchino da 5 a 10 caselle, Pesante da 4 a 7, Assalto, Medico, Genio ed Esploratore da 3 a 6. Dall'alto resta +1. Il computer usava la gittata anche per decidere dove fermarsi e con le armi lunghe aspettava dietro i muri: ora le due cose sono separate. La Spetsnaz pesa di piu la distanza, cosi continua a correre addosso.
- **File/aree**: `operatori/unit.gd`, `regole/cpu.gd`, `carte/cpu_squadra.gd`, `tests/prova_squadra.gd`, `prova_area_carico.gd`, `CARTE.md`.
- **Test**: tutte le prove; 500 partite tra computer prima e 500 dopo sulle cinque mappe; 400 per le squadre avversarie. Numeri in `CARTE.md`. In `prova_area_carico` la soglia e scesa da 3 a 2 soldati insieme: il computer ci passa piu spesso, ma in meno alla volta perche lo scontro comincia prima.
- **Da provare**: Favela e Trincee contro una persona, e se il Cecchino domina.
- **Note/rischi**: granate, fumogeni e dardi restano a 5 (voce 21 di `SOSPESI.md`). La v0.64 e del lavoro su spari e voci, ancora aperto: per questo qui e v0.65.

### 2026-12-24 15:28 - Trincee, passo di montagna (v0.63)
- **Chi**: Claude per Nicholas.
- **PR/commit**: branch `claude/trincee`, unito su `main`.
- **Cosa e cambiato**: quinta mappa, Trincee 24x16 dalla tavola di Nicholas (LD-WAR-BNK06), a cinque livelli: burrone, trincea, terreno, pendio, collina. Due bunker con feritoie, due ruderi, ponte rotto, postazione d'artiglieria con rete mimetica, ingresso del rifugio, filo spinato, cavalli di frisia, neve che scende. Regole nuove solo dove servono: la trincea copre da chi sta sul terreno ma non dalla collina e si esce dalle scalette; dalle feritoie si vede e si spara ma non si passa; il filo spinato ferma i passi e non i colpi. Sette modelli nuovi, due si rompono (carro, casse di munizioni). Passi nella neve e vento di montagna fatti da noi; ogni tanto un colpo d'artiglieria lontano fa cadere terra nelle trincee. In pausa si va da Favela a Trincee a Magazzino.
- **File/aree**: nuovi `mappe/mappa_trincee.gd`, `trincee.gdshader`, modelli `p_*`, `effetti/dettagli_trincee.gd`, `ambiente_trincee.gd`, `strumenti/trincee.py`, `trincee_texture.py`, `suoni_trincee.py`; modifiche a `mappe/board.gd` (feritoie), `mappa.gd`, `carte/tavola_carte.gd`, `effetti/danni.gd`, `ripari.gd`, audio, scelta mappa e pianta, `partita_tattica.gd`.
- **Test**: 47 prove automatiche su 47 senza errori e prova dei comandi 10 su 10; prova online tra due istanze sullo stesso computer su questa mappa OK; partite tra computer equilibrate; vista, coperture e partite delle altre quattro mappe identiche alla v0.62; schermate guardate da tutti i lati.
- **Da provare**: se si capisce al volo chi e coperto in trincea, se la collina e troppo forte, FPS sui PC veri.
- **Note/rischi**: numeri e regole scelti da Claude, voce 20 di `SOSPESI.md`. FPS su grafica integrata e online tra due PC su questa mappa NOT VERIFIED.

### 2026-12-24 14:50 - Favela e piani alti (v0.62)
- **Chi**: Claude per Nicholas.
- **PR/commit**: branch `claude/favela`, unito su `main`.
- **Cosa e cambiato**: quarta mappa, Favela 24x16 dalla tavola di Nicholas (LD-WAR-FAV04), con tetti, scale, passerelle e torretta giocabili. Regole dei piani in `mappe/quota.gd`: si sale solo dalle scale, vista ad altezza vera, dall'alto +1 di gittata e niente riparo da casse e sacchi, dal basso il bordo del tetto copre; coltello, cure, casse ed esplosioni non passano di piano. Danni, sangue, caduti, passi e mouse seguono l'altezza. Otto modelli nuovi, cinque si rompono. In pausa il cambio mappa passa anche dalla Favela.
- **File/aree**: nuovi `mappe/mappa_favela.gd`, `favela.gdshader`, `quota.gd`, modelli `p_*`, `effetti/dettagli_favela.gd`, `ambiente_favela.gd`, `strumenti/favela.py`, `favela_texture.py`; modifiche a `mappe/board.gd`, `mappa.gd`, regole, CPU, `effetti/`, `partita_tattica.gd`, scelta mappa e pianta.
- **Test**: suite completa e `prova_comandi`; nuove `prova_quote` e `prova_mappa_favela`. Vista, coperture e partite a seme fisso su Magazzino, Supermercato e Uffici identiche alla v0.60. 48 partite CPU contro CPU sulla Favela: 25 a 23.
- **Da provare**: FPS su grafica integrata, NOT VERIFIED. Favela online tra due PC, NOT VERIFIED.
- **Note/rischi**: i numeri dei piani li ha scelti Claude, da confermare (`SOSPESI.md`, voce 19). Non si salta giu dai tetti.

### 2026-12-24 14:05 - Online insieme e contro (v0.61)
- **Chi**: Nicholas + Kael
- **PR/commit**: branch `kael/online-v061b` (PR #78; release automatica da main se le prove passano.
- **Cosa e cambiato**: Cooperativa Online insieme contro CPU (un soldato a testa a ruota, CPU mossa dall'host) e DeathMatch Online uno contro l'altro con nebbia/carte separate. Stanza con codice invito e pulsante COPIA, nomi salvati, PRONTO, avvio host. ENet UDP 27815 host autoritativo: il client manda intenti, l'host valida turno/unita/CPU, numera e conferma le azioni; stessa config/seme, hash di controllo, snapshot config+registro per disconnessione/rientro e desync. UPnP prova ad aprire la porta; senza relay CGNAT/firewall possono bloccare e serve port-forward UDP 27815 o relay futuro. Locale invariato; tornando al menu o partendo in locale la radio online si chiude, in pausa online niente ricomincia/cambio mappa. Versione successiva libera dopo la v0.60 tre mappe di Claude, come da suo avviso.
- **File/aree**: nuovi `prova-luca/online/rete.gd`, `stanza.gd`, `tests/prova_online.gd`; agganci `interfaccia/menu.gd`, `audio/musica.gd`, `project.godot`, `partita/partita.gd`, `partita_carte.gd`, `partita_coop.gd`, `partita_carriera.gd`; versione v0.61, prove menu/selezione mappa aggiornate.
- **Test**: `prova_online` due istanze locali (trasporto WebSocket solo nella prova perche la sandbox blocca UDP loopback; in gioco ENet), codice, pronti, intenti validi/fuori turno, CPU, hash/snapshot, disconnessione/rientro, aggancio coop/DeathMatch e validazione partita. Suite completa esclusa `prova_comandi`: tutto OK; `prova_mappa_citta` in parallelo ha sforato il tempo CPU (112 ms) ed e passata da sola (43 ms). Screenshot stanza controllato.
- **Da provare**: MANUAL TEST REQUIRED Nicholas/Luca da case diverse: creazione codice, UPnP/firewall, coop CPU, DeathMatch turni/nebbia/carte, disconnessione/rientro, FPS grafica integrata.
- **Note/rischi**: niente relay/signaling: il codice contiene IP/porta/PIN. Lockstep deterministico: fog/carte non sono spedite in chiaro ma lo stato completo esiste su entrambi i PC, quindi non e anti-cheat da memoria. ENet internet vero NOT VERIFIED finche Nicholas/Luca non provano.

### 2026-12-24 13:57 - Via dalla scelta Citta distrutta e Cittadina (v0.60)
- **Chi**: Claude per Nicholas.
- **PR/commit**: branch `claude/via-citta`, unito su `main`.
- **Cosa e cambiato**: le due mappe grandi non si scelgono piu, ne escono con CASUALE. I file restano; chi le aveva salvate riparte dal Magazzino (`Mappa.RITIRATE`).
- **File/aree**: `interfaccia/selezione_mappa.gd`, `mappe/mappa.gd`, prove. Con l'ok di Nicholas anche tre file prenotati da Kael: `partita/partita.gd` (solo `_prossima_mappa`), `carte/carte.gd` e `VERSIONI.md` (solo la versione).
- **Test**: tutte le prove automatiche, schermata della scelta.
- **Da provare**: niente di particolare.
- **Note/rischi**: Kael, quando unisci l'online la tua versione diventa la successiva libera.

### 2026-12-24 12:50 - Radio del menu in 3D e scelta mappa nuova (v0.59)
- **Chi**: Claude per Nicholas.
- **PR/commit**: branch `claude/menu-3d`, unito su `main`.
- **Cosa e cambiato**: la radio del menu e un oggetto 3D che segue il mouse, con sei tasti che si abbassano, schermo, volumi musica/effetti, levetta della musica, microfono e sintonia: quattro canali, uno per scena del menu. La scelta mappa mostra la mappa vera in 3D (si trascina, rotella per avvicinarsi), con pianta, caselle, casse e ripari letti dalla mappa; il primo click mostra, il secondo o GIOCA QUI sceglie. Tolta `menu_radio.gd` (la radio disegnata): resta in git.
- **Mappe grandi**: Citta distrutta e Cittadina creavano uno shader per ogni colore. Ora uno solo: il primo fotogramma della Citta, misurato senza scheda video, passa da 40,8 a 2,5 secondi e la memoria del processo da 10,4 a 2,0 GB. L'aspetto non cambia.
- **File/aree**: nuovi `interfaccia/radio_menu.gd`, `radio_schermo.gd`, `radio.gdshader`, `pianta_mappa.gd`, `segnale.gdshader`, `tavolo.gdshader`, `mappe/modelli/r_*`, `strumenti/radio.py`, `tests/prova_radio.gd`; `interfaccia/selezione_mappa.gd`, `menu.gd` (solo la radio), `scene_menu.gd` (`chiedi`), `mappe/mappa_tavola.gd`, `decorazioni_citta.gd`, `decorazioni_cittadina.gd`, `strumenti/bin2res.gd`.
- **Test**: tutte le prove automatiche, comandi con mouse e tastiera, schermate del menu, delle opzioni e delle cinque mappe.
- **Da provare**: FPS del menu e della scelta mappa su grafica integrata; suoni della radio a orecchio.
- **Note/rischi**: per una voce nuova nel menu basta `radio.aggiungi(nome, riga, funzione)`, ma la radio e fatta per sei tasti.

### 2026-12-24 12:05 - Canzone menu Before the Iron Gates
- **Chi**: Nicholas + Kael
- **PR/commit**: PR #77
- **Cosa e cambiato**: la canzone di Nicholas Before the Iron Gates (2:59) suona nel menu principale e nelle scelte pre-partita in loop, con dissolvenza e stop a inizio partita e ripresa tornando nel menu. Crediti e piede menu aggiornati.
- **File/aree**: `prova-luca/audio/musica.gd`, nuovo `prova-luca/audio/Before_the_Iron_Gates.mp3` (+`.import`), `prova-luca/interfaccia/menu.gd` (crediti/piede), `prova-luca/tests/prova_menu.gd`
- **Test**: Godot 4.8 prova_menu, prova_audio e prova_selezione_mappa verdi; branch aggiornata con main v0.58 Uffici senza conflitti, CI sulla PR.
- **Da provare**: ascolto Nicholas/Luca volume, loop e dissolvenza a inizio partita dal launcher.
- **Note/rischi**: nessuna; VERSIONI non toccata.

### 2026-12-24 11:52 - Uffici: grafica completa e ripari che si rompono (v0.58)
- **Chi**: Nicholas + Claude
- **PR/commit**: branch `claude/uffici-grafica`
- **Cosa e cambiato**: la pianta della v0.57 e arredata. 16 modelli nuovi, pavimento e pareti diversi per stanza, 21 luci, neon che cede, fasci dalle finestre, spie dei server, polvere, fogli, porte divelte, brecce di mattoni. 12 tipi di mobile hanno i tre stadi di danno, nome, materiale e suono; pilastri, macerie, scale e gruppo di continuita resistono. Muri e grandezza invariati; in piu solo una coppia specchiata di ripari: scatoloni (2,15) e server (21,0). La mappa non e piu "in prova" ed esce anche con CASUALE.
- **File/aree**: nuovi `effetti/ambiente_uffici.gd`, `effetti/dettagli_uffici.gd`, `effetti/texture/uffici.png`, 16 `mappe/modelli/p_*`, `strumenti/props_uffici.py`, `strumenti/uffici_texture.py`; `mappe/mappa_uffici.gd`, `uffici.gdshader`, `mappe/mappa.gd` (colore degli stipiti e misura dei quadri di pavimento, le altre mappe restano uguali), `effetti/ripari.gd`, `effetti/danni.gd`, `audio/suoni_materiali.gd`, `partita/partita.gd`, `partita/partita_tattica.gd`, `interfaccia/selezione_mappa.gd`, `anteprime_mappa.gd`, `tests/prova_mappa_uffici.gd`, `tests/prova_selezione_mappa.gd`
- **Test**: 42 prove senza schermo OK, comandi veri 10 su 10; guardata a schermo intera e danneggiata. 160 partite tra computer: 88 blu, 72 rosso; chi comincia ne vince 68; primo sparo al round 3,2, durata 11 round.
- **Da provare**: FPS sulla grafica integrata (438 mila triangoli contro i 686 mila del Magazzino, 830 disegni contro 714); suoni a orecchio; leggibilita dei soldati nell'atrio.
- **Note/rischi**: chi comincia vince un po meno della meta (68 su 160): da tenere d'occhio giocando. Niente barili ne quadri elettrici: cambiano il gioco, li scelgono Nicholas e Luca.

### 2026-12-24 15:30 - Uffici: pianta grigia giocabile (v0.57)
- **Chi**: Nicholas + Claude
- **PR/commit**: branch `claude/mappa-uffici`
- **Cosa e cambiato**: mappa nuova dalle tavole di Nicholas, 24x16, un piano solo (scale e ascensore bloccati). Moduli da 4x4 caselle; girata di 180 gradi la pianta e uguale. Solo muri, porte e ripari: gli oggetti lisci lasciano il posto ai modelli quando la pianta va bene. Nel menu e nel cambio mappa, segnata "in prova"; CASUALE non la prende. Il computer sceglie tra tre strade (`giri` in `mappa.gd`, vale per ogni mappa).
- **File/aree**: nuovi `mappe/mappa_uffici.gd`, `mappe/uffici.gdshader`, `tests/prova_mappa_uffici.gd`; `mappe/mappa.gd`, `partita/partita.gd`, `partita/partita_carte.gd`, `interfaccia/selezione_mappa.gd`, `anteprime_mappa.gd`, `strumenti/anteprime_mappa.py`, `tests/prova_selezione_mappa.gd`
- **Test**: 120 partite tra computer con la pianta finale: 54 blu, 66 rosso; chi comincia vince 50 volte; primo sparo al round 3,2 (Magazzino 3,1), durata 12,2 round (Magazzino 13,4). Tutte le prove senza schermo OK.
- **Da provare**: giocarla: grandezza, porte, posti dove ripararsi.
- **Note/rischi**: scale e server sono stanze poco usate dal computer (circa 2% dei passi). I danni che restano non sono ancora attivi qui. `_build_walls` in `mappa.gd` perdeva i muri oltre l'ultimo quadrante se la mappa non era multipla di 8x9.

### 2026-12-24 14:00 - Piede di porco, ganci e luce vera nelle casse (v0.56)
- **Chi**: Nicholas + Claude
- **PR/commit**: branch `claude/casse-piede-di-porco`
- **Cosa e cambiato**: le casse di legno si forzano col piede di porco (due leve, poi il coperchio salta); quelle militari si aprono sganciando due ganci, dal lato di chi apre. Il fascio di luce non e piu disegnato sullo schermo: e un volume dentro la scena che nasce dal vano. Suoni rifatti con registrazioni vere, diversi per legno e plastica. La scena dura circa 1 secondo in piu; un clic la salta sempre. Regole invariate.
- **File/aree**: nuovi `effetti/piede_di_porco.gd`, `effetti/fascio.gdshader`, `strumenti/suoni_casse.py`, 7 suoni `mat_cassa_*` (tolto `mat_cassa_apre`); `effetti/apertura_cassa.gd`, `partita/partita_carte.gd`, `operatori/scheletro.gd` (due mani libere), `operatori/pedina.gd`, `strumenti/suoni_materiali.py`, `docs/CREDITI-AUDIO.md`
- **Test**: vedi prova_apertura (16 controlli); tutte le prove senza schermo e i comandi veri OK; guardata a schermo nel Magazzino.
- **Da provare**: suoni a orecchio; FPS su grafica integrata durante la scena; le altre mappe a occhio.
- **Note/rischi**: scaffali, bancali e banchi della frutta non hanno coperchio: il soldato fruga come prima.

### 2026-12-24 - HUD vita/turno radio ECG (concept C)
- **Chi**: Nicholas + Kael
- **PR/commit**: branch `kael/hud-ecg`
- **Cosa e cambiato**: barra radio in alto con TURNO, TOCCA A operatore, TUO TURNO/TURNO NEMICO, grande numero d'ordine e coda 1-5 con icone ruolo (corrente ambra, fatti spenti con spunta, morti barrati). Placche operatori con ritratto, numero, nome, vita a segmenti, ECG animato e BPM (stabile verde, ferito rosso veloce, morto piatto e barrato), scudo, azioni LED, carte, luce calda sotto la placca scelta, esaurito spento.
- **File/aree**: `prova-luca/interfaccia/stile.gd`, `prova-luca/partita/partita.gd`, `prova-luca/tests/prova_interfaccia.gd`
- **Test**: prova_interfaccia ERRORI 0, prova_squadra ERRORI 0, prova_menu OK; screenshot 1280x720 guardato
- **Da provare**: leggibilita HUD, coda turno, ECG/BPM e FPS su grafica integrata (MANUAL TEST REQUIRED)
- **Note/rischi**: animazione HUD a circa 11 fotogrammi/s per difendere 60 FPS; file Claude apertura casse intoccati

### 2026-12-24 12:30 - Le casse si aprono con le carte che girano (v0.55)
- **Chi**: Nicholas + Claude
- **PR/commit**: branch `claude/apertura-casse`
- **Cosa e cambiato**: scena di circa 3 secondi (poco piu di 4 per i rifornimenti): vista vicina, coperchio che si alza davvero su casse di legno e militari, carte che girano, l'ultima si scopre e va in mano. Un clic, spazio, invio o Esc saltano. Le regole non cambiano: la carta e gia decisa, le altre che passano sono solo spettacolo. Nicholas ha scelto questa (A); restano idee la scelta tra 2 carte (B, da decidere con Luca) e le carte rare (C).
- **File/aree**: nuovi `effetti/apertura_cassa.gd`, `tests/prova_apertura.gd`, 4 suoni `mat_cassa_apre`, `mat_carta_*`; `partita/partita_carte.gd`, `strumenti/suoni_materiali.py`
- **Test**: vedi prova_apertura; tutte le prove senza schermo e i comandi veri OK; guardata a schermo nel Magazzino.
- **Da provare**: suoni e ritmo a orecchio; le altre mappe a occhio.
- **Note/rischi**: scaffali, bancali e banchi della frutta non hanno coperchio: solo luce e polvere. Le casse gia colpite pure.

### 2026-12-24 09:20 - Supermercato allo standard visivo Magazzino
- **Chi**: Nicholas + Kael
- **PR/commit**: branch `kael/supermercato-standard`
- **Cosa e cambiato**: corsie con cappelli consumati, listelli prezzi, insegne sospese e neon; prodotti caduti; casse con rulli/divisori/sacchetti; frigoriferi con brina e guide; ufficio e deposito freddo arredati ai muri; piazzali con paracolpi, coni, fermaruote e mezzi leggibili; pavimento/muri piu vissuti, luci caldo/freddo piu contrastate, polvere e freddo alle porte. Solo grafica: pianta, coperture, casse carte e regole invariate.
- **File/aree**: `prova-luca/mappe/mappa_supermercato.gd`, `mappe/supermercato.gdshader`, `effetti/dettagli_supermercato.gd`, `effetti/ambiente_supermercato.gd`, `tests/prova_mappa_supermercato.gd`
- **Test**: `prova_mappa_supermercato` ERRORI 0, 16 partite 8-8, dettaglio vissuto 649 pezzi in un solo mesh senza ombre; screenshot prima/dopo guardati e iterati. Suite locale completa verde al secondo giro di `prova_finale` (primo giro parallelo ERRORI 1 poligono `colpo_decisivo`, da sola ERRORI 0)
- **Da provare**: giudizio Nicholas/Luca contro il Magazzino, leggibilita corsie/insegne, FPS su grafica integrata
- **Note/rischi**: sangue/personaggi Claude v0.52, `VERSIONI.md` e `carte/carte.gd` intoccati

### 2026-12-24 11:10 - Carta Scatto e filo a strappo con i soldati nuovi (v0.54)
- **Chi**: Nicholas + Claude
- **PR/commit**: branch `claude/carta-scatto`
- **Cosa e cambiato**: la carta Scatto mostra l'Assalto black ops in corsa con scia di luce; nel filo a strappo il nemico sullo sfondo e quello nuovo. Nicholas ha approvato i soldati della v0.53; ne riparla con Luca.
- **File/aree**: `carte/immagini/scatto.jpg`, `filo.jpg`; `strumenti/carte_arte.py`, nuovi `strumenti/carta_scatto.gd` e `carta_scatto.py`
- **Test**: prove delle carte OK; guardate dentro le carte del gioco.
- **Da provare**: niente di particolare.
- **Note/rischi**: regole e numeri invariati.

### 2026-12-24 10:20 - Soldati in stile black ops (v0.53)
- **Chi**: Nicholas + Claude
- **PR/commit**: branch `claude/soldati-blackops`
- **Cosa e cambiato**: divise scure con pannelli e luci tattiche nel colore della squadra (visori, spalle, elmetto, petto, schiena); volti coperti e copricapo proprio per ogni ruolo; pieghe, cordura, fettucce e graffi da texture; base sotto i piedi grigia, cosi le gambe scure si staccano. Ritratti fatti nel gioco invece che in Blender.
- **File/aree**: `strumenti/man.py`, `ruoli.py`, `sdf.py`, `carte_arte.py`; nuovi `strumenti/tessuti_texture.py`, `strumenti/ritratti.gd` (sostituisce `ritratti.py`), `operatori/texture/`; `operatori/modelli/`, `operatori/ritratti/`, `operatori/pedina.gd`; `mappe/uber.gdshader`, `mappe/mappa.gd` (solo `make_material`)
- **Test**: tutte le prove OK, compresa quella dei comandi; guardati nel Magazzino, dentro e nel piazzale buio.
- **Da provare**: se da lontano si capisce subito chi e di chi, soprattutto al buio e nelle altre mappe.
- **Note/rischi**: FPS su grafica integrata e altre mappe NOT VERIFIED. La carta Scatto mostra ancora il soldato vecchio. Regole e numeri invariati.

### 2026-12-24 09:10 - Soldati piu leggibili e dettagliati, sangue piu vero (v0.52)
- **Chi**: Nicholas + Claude
- **PR/commit**: branch `claude/sangue-soldati`
- **Cosa e cambiato**: le divise tirano al blu o al rosso, con spalle imbottite nel colore della squadra che si vedono anche dall'alto; contorno meno acceso, mimetica a macchie larghe, base sotto i piedi non piu nera. Volti diversi per ruolo (Medico, Genio ed Esploratore a viso scoperto), armi piu chiare, carabine senza silenziatore staccato, cappuccio, cappello, gomitiere e cinghie rifatti. Sangue con spessore, riflessi, grumi, alone nel cemento e asciugatura. Ritratti rifatti.
- **File/aree**: `strumenti/man.py`, `ruoli.py`, `sdf.py`, `carte_arte.py`, `ritratti.py`, `sangue_texture.py`; `operatori/modelli/`, `operatori/ritratti/`, `operatori/pedina.gd`; `mappe/uber.gdshader`, `mappe/mappa.gd` (solo `make_material`); `effetti/sangue.gd`, `sangue.gdshader`, `texture/`
- **Test**: tutte le prove OK, compresa quella dei comandi. Triangoli per immagine tra -10% e +15% rispetto a prima, stesse chiamate di disegno.
- **Da provare**: se da lontano si capisce subito chi e di chi; il sangue in partita.
- **Note/rischi**: FPS su grafica integrata NOT VERIFIED. La carta Scatto mostra ancora il soldato vecchio. Regole e numeri invariati.

### 2026-12-24 04:00 - Scene di gioco dietro al menu (v0.51)
- **Chi**: Luca + Claude
- **PR/commit**: [PR 91](https://github.com/Akaoni97/war-or-death/pull/91)
- **Cosa e cambiato**: al posto della pattuglia, tre operatori e tre nemici recitano quattro scene con la nebbia della partita. A fine scena cala il buio e si riparte in un'altra stanza. La camera e piu vicina e segue la scena.
- **File/aree**: nuovi `prova-luca/interfaccia/scene_menu.gd`, `interfaccia/stipiti_menu.gdshader`, `tests/prova_scene_menu.gd`; `interfaccia/menu_vivo.gd`, `tests/prova_menu.gd`
- **Anche**: il conto delle strade del computer (`Cpu.distances` in `regole/cpu.gd`) e piu veloce del 40% e da gli stessi risultati. `prova_mappa_citta` era a 97-99 ms sul limite di 100, ora sta sotto i 50
- **Test**: tutte le prove OK, schermate guardate a 1600x900 per tutte e quattro le scene
- **Da provare**: fluidita e ritmo su un computer vero; se il buio e troppo o troppo poco (`SPENTO` in `menu_vivo.gd`, `BUIO` in `scene_menu.gd`)
- **Note/rischi**: le scene sono mute, per non coprire la musica. Per aggiungerne una basta una voce in `SCENE`

### 2026-12-24 03:00 - Cinque squadre avversarie, una per livello di difficolta (v0.50)
- **Chi**: Luca + Claude
- **PR/commit**: [PR 91](https://github.com/Akaoni97/war-or-death/pull/91)
- **Cosa e cambiato**: dopo la mappa si sceglie l'avversario: SWAT, GIS, SPETSNAZ, SAS, DELTA FORCE, dal piu facile al piu duro, ognuno con tattiche sue. Schede con schema animato, consiglio per batterli e livello. A fine partita c'e "Cambia avversario". Il nome si legge in alto durante la partita. Vale anche in cooperativa.
- **File/aree**: nuovi `prova-luca/carte/avversari.gd`, `carte/cpu_squadra.gd`, `interfaccia/selezione_avversario.gd`, `interfaccia/schema_tattico.gd`, `tests/prova_avversari.gd`; agganci in `interfaccia/menu.gd`, `partita/partita.gd`, `partita/partita_carte.gd`
- **Test**: tutte le prove OK, schermate guardate a 1600x900 e 1024x768. Forza misurata tra computer (tabella in `CARTE.md`)
- **Da provare**: se i livelli si sentono giusti contro una persona; se le tattiche si riconoscono giocando
- **Note/rischi**: in partita il computer ora e `CpuSquadra`; `crea_cpu` resta com'era e lo usano le prove. Sulla Citta la GIS e piu debole della SWAT. Finche la guardia e chiusa (v0.49) SWAT e GIS non la usano. Gli stemmi sono inventati

### 2026-12-24 02:00 - Chi comincia, allarme, reazione, mosse da sbloccare (v0.49)
- **Chi**: Luca + Claude
- **PR/commit**: branch `claude/amazing-edison-mypmc6`
- **Cosa cambia per chi gioca**: a inizio partita un minigioco radio decide chi comincia; una barra di allarme si riempie con spari ed esplosioni e fa arrivare due casse; mossa nuova REAZIONE; GUARDIA e REAZIONE si sbloccano con la prima e la seconda vittoria contro il computer, con una finestra che le spiega. Chi giocava gia riparte con la guardia chiusa: le vittorie si contano da questa versione.
- **Bilanciamento**: Supermercato, Citta distrutta e Cittadina pareggiate tra chi comincia e chi no (`carte/inizio.gd`, risultati in `CARTE.md`).
- **File**: nuovi `carte/allarme.gd`, `carte/reazione.gd`, `carte/inizio.gd`, `interfaccia/sorteggio.gd`, `interfaccia/sblocco.gd`, `interfaccia/carriera.gd`, `partita/partita_allarme.gd`, `partita/partita_reazione.gd`, `partita/partita_carriera.gd` (ora e lo script di `partita.tscn`), `tests/prova_mosse.gd`; agganci in `battaglia_tattica.gd`, `unita_carte.gd`, `cpu_tattica.gd`, `partita_tattica.gd`, `partita_coop.gd`.
- **Per chi scrive un computer nuovo**: prima di scegliere `guard` controllare `puo_guardia`, perche la mossa puo essere chiusa.
- **Prove**: nelle prove il minigioco e saltato e le mosse sono aperte, se la prova non chiede il contrario (`Sorteggio.attivo`, `Carriera.attiva`).

### 2026-12-24 01:00 - Ultima posizione vista dei nemici, azioni accanto al nome (v0.48)
- **Chi**: Luca + Claude
- **PR/commit**: branch `claude/amazing-edison-mypmc6`
- **Cosa e cambiato**: un nemico perso di vista lascia una sagoma rossa dove era; dal suo turno in poi diventa un punto di domanda, che si sia mosso o no. Passandoci sopra col mouse lo spiega. Accanto al nome dei propri soldati ci sono due quadratini blu: le azioni rimaste.
- **File/aree**: nuovi `prova-luca/partita/partita_ricordi.gd` (ora e lo script di `partita.tscn`, la cooperativa lo estende) e `tests/prova_ricordi.gd`; `carte/battaglia_tattica.gd`, `partita/partita_carte.gd`
- **Test**: tutte le prove OK, schermata guardata
- **Da provare**: se i segni si leggono bene con molti nemici vicini
- **Note/rischi**: il computer usava gia una sua memoria, che non cambia

### 2026-12-24 00:30 - Mappa Supermercato (v0.47)
- **Chi**: Luca (con Claude)
- **PR/commit**: [PR 91](https://github.com/Akaoni97/war-or-death/pull/91)
- **Cosa e cambiato**: quarta mappa, 24x18 come il Magazzino. Corsie al posto dei muri, navata al centro, casse con il nastro a ovest, frigoriferi e deposito a est, ufficio e reparto frutta. Un portone doppio e due porte per lato, nessuna strada per girare intorno all'edificio. Nel menu e nel giro delle mappe in pausa viene dopo il Magazzino
- **File/aree**: nuovi `mappe/mappa_supermercato.gd`, `mappe/supermercato.gdshader`, `effetti/ambiente_supermercato.gd`, `effetti/dettagli_supermercato.gd`, `strumenti/supermercato_texture.py`, 7 modelli in `mappe/modelli/`, `tests/prova_mappa_supermercato.gd`; `interfaccia/selezione_mappa.gd` (quattro carte), `anteprime_mappa.gd`, `effetti/ripari.gd`, `effetti/danni.gd` e `audio/suoni_materiali.gd` (banco della frutta), `mappe/mappa.gd`, `partita/partita.gd`, `partita/partita_tattica.gd`
- **Test**: tutte le prove OK. 120 partite tra computer: blu 45%, rossi 55%, 10,8 round, primo sparo al round 2,3, 96% degli spari dal terzo centrale (Magazzino, stesso conto: 12,2 round, 2,9, 80%). Schermate guardate accanto a quelle del Magazzino. A tutta mappa 486 disegni contro 698
- **Da provare**: se le corsie si leggono bene come muri, luci, FPS su un PC vero
- **Note/rischi**: `supermercato.gdshader` ripete nebbia, griglia ed evidenziazioni di `arch.gdshader`: se cambiano la, cambiarle anche li. Niente quadri elettrici: per ora solo nel Magazzino. I suoni di ambiente e i passi sono quelli del Magazzino

### 2026-12-23 23:45 - Scheda degli operatori nella scelta della squadra (v0.46)
- **Chi**: Luca (con Claude)
- **PR/commit**: branch `claude/amazing-edison-mypmc6`
- **Cosa e cambiato**: sotto ogni operatore scelto, una didascalia ("Esperto in...") e un riquadro con le specialita. Mobilita, gittata, vita e scudo sono in confronto all'Assalto
- **File/aree**: `interfaccia/selezione_squadra.gd`, `operatori/libreria.gd`, `tests/prova_squadra.gd`
- **Test**: tutte le prove OK, piu una schermata
- **Da provare**: leggibilita su schermi piccoli
- **Note/rischi**: i numeri sono letti dalle regole e si aggiornano da soli. Operatore nuovo: aggiungere `esperto` alla sua riga e le specialita in `speciali()`

### 2026-12-23 23:20 - Coltellata, attacco corpo a corpo (v0.45)
- **Chi**: Luca (con Claude)
- **PR/commit**: branch `claude/amazing-edison-mypmc6`
- **Cosa e cambiato**: a un nemico attaccato si puo sparare e poi dare una coltellata: 2 danni, 3 se e girato dall'altra parte, 1 azione, una per turno, non sbaglia
- **File/aree**: nuovi `carte/coltello.gd`, `partita/partita_coltello.gd` (ora e la scena della partita), `tests/prova_coltello.gd`; `carte/battaglia_tattica.gd`, `carte/unita_carte.gd`, `carte/cpu_tattica.gd`, `operatori/pedina.gd`, `operatori/scheletro.gd`, `partita/partita_tattica.gd`, `partita/partita_coop.gd`, `partita/cronaca.gd`
- **Test**: tutte le prove OK. `prova_tattica` gioca piu partite finche scatta una trappola: succede una volta ogni 13 partite e 16 non bastavano sempre. 120 partite tra computer: blu 62, rossi 58, circa 9 round l'una (prima 10)
- **Da provare**: coltello di sorpresa piu sparo nello stesso turno toglie fino a 5: basta per mettere a terra il Cecchino
- **Note/rischi**: numeri in `carte/coltello.gd`

### 2026-12-23 22:55 - Blackout: quadri elettrici nel Magazzino (v0.44)
- **Chi**: Luca (con Claude)
- **PR/commit**: branch `claude/amazing-edison-mypmc6`
- **Cosa e cambiato**: tre quadri (capannone, uffici, piazzale). Da accanto, 1 azione: spegne o riaccende le luci della zona. In una zona spenta ci si vede solo entro 2 caselle, per tutti. Il fuoco fa luce. La v0.43 e lasciata libera per la scheda degli operatori
- **File/aree**: nuovi `carte/quadri.gd`, `effetti/quadri_vista.gd`, `partita/partita_quadri.gd` (ora e la scena della partita), `tests/prova_quadri.gd`; `carte/tavola_carte.gd` (buio), `mappe/board.gd` (`si_distingue`), `carte/battaglia_tattica.gd`, `carte/battaglia_telecamera.gd`, `carte/cpu_tattica.gd`, `mappe/mappa.gd`, `effetti/ambiente.gd`, `partita/partita_tattica.gd`, `partita/partita_coop.gd`
- **Test**: tutte le prove OK (34), piu una schermata col capannone spento
- **Da provare**: il gioco con piu zone spente insieme
- **Note/rischi**: il computer riaccende se trova spento, ma quasi mai spegne lui. Cittadina e Vicolo Nord non hanno quadri: basta riempire `board.quadri`

### 2026-12-23 22:30 - Luce al posto del ventaglio, colpo passante, alle spalle, Medico a mano (v0.42)
- **Chi**: Luca (con Claude)
- **PR/commit**: branch `claude/amazing-edison-mypmc6`
- **Cosa e cambiato**: tolto il ventaglio azzurro a terra; le caselle viste sono in piena luce, le altre scure e spente. Assalto, Pesante e Cecchino, se colpiscono in pieno, tolgono 1 al nemico attaccato dietro in fila. +1 danno a chi non vede chi gli spara. Il Medico cura a mano chi gli sta accanto: +1 vita e ferma il sangue, 1 azione, senza dardi e senza limite
- **File/aree**: nuovi `carte/passante.gd`, `tests/prova_passante.gd`, `tests/prova_medica.gd`; `carte/battaglia_tattica.gd`, `carte/cpu_tattica.gd`, `carte/carte.gd`, `partita/partita_vista.gd`, `partita/partita_tattica.gd`, `partita/cronaca.gd`, `mappe/arch.gdshader`, `mappe/uber.gdshader`, `tests/prova_coperture.gd`
- **Test**: tutte le prove OK. 120 partite tra computer con le tre regole: blu 53, rossi 67, circa 10 round l'una, un colpo passante quasi ogni partita, circa 4 tiri a segno su 10 alle spalle
- **Da provare**: se 4 tiri su 10 alle spalle sono troppi, e se il Medico senza limite allunga le partite tra persone
- **Note/rischi**: condizioni e numeri in `carte/passante.gd` (0 = regola spenta) e `MEDICA_VITA` in `carte/carte.gd`. In `uber.gdshader` la riga `ALBEDO = c * mix(` serve a `effetti/danni.gd` per i buchi: non cambiarne l'inizio

### 2026-12-23 22:00 - Libreria degli operatori e scelta della squadra (v0.41)
- **Chi**: Luca (con Claude)
- **PR/commit**: [PR 91](https://github.com/Akaoni97/war-or-death/pull/91)
- **Cosa e cambiato**: dopo la mappa si apre SCEGLI LA SQUADRA: in alto i 5 posti, sotto la griglia con tutti gli operatori (oggi 6, posti vuoti fino a 20). Sotto il mouse si leggono vita, movimento, gittata e specialita. Vale per DeathMatch e Cooperativa. Si torna in 5 contro 5, l'Esploratore e uno dei sei tra cui scegliere e il tasto TELECAMERA c'e solo se e in squadra. Il computer pesca la squadra a caso. La scelta resta salvata; a fine partita c'e il bottone "Cambia squadra"
- **File/aree**: nuovi `operatori/libreria.gd`, `interfaccia/selezione_squadra.gd`, `tests/prova_squadra.gd`; `regole/battle.gd` (`IN_SQUADRA` 5), `partita/`, `interfaccia/menu.gd`
- **Test**: 31 prove automatiche OK, compresa la nuova `prova_squadra` (schermata dal menu alla partita e partite del computer con squadre a caso); schermate guardate. `prova_comandi` non fatta (vuole una finestra vera). NOT VERIFIED: partita giocata da una persona, equilibrio tra squadre diverse
- **Da provare**: se la schermata e comoda, e se una squadra senza Medico o senza Pesante regge ancora
- **Note/rischi**: 5 per squadra, niente doppioni e computer a caso li ha scelti Claude, si cambiano in una riga (voce 15 di `SOSPESI.md`). Per aggiungere un operatore: istruzioni in cima a `operatori/libreria.gd`

### 2026-12-23 21:10 - L'Esploratore e la telecamera piazzabile (v0.40)
- **Chi**: Luca (con Claude)
- **PR/commit**: [PR 91](https://github.com/Akaoni97/war-or-death/pull/91)
- **Cosa e cambiato**: sesto soldato per squadra, l'Esploratore. Con 1 azione (tasto T) mette una telecamera accanto e sceglie da che parte guarda: vede a 90 gradi fino a 8 caselle, non attraverso muri e fumo, non spara. Si riprende da accanto; il nemico la distrugge con un tiro o un'esplosione. La usa anche il computer. I tasti in basso sono piu stretti per farci stare il quinto, le schede per farci stare la sesta
- **File/aree**: nuovi `carte/telecamera.gd`, `battaglia_telecamera.gd`, `cpu_telecamera.gd`, `partita/partita_telecamera.gd`, modello e ritratti `esploratore`; `regole/battle.gd` (numeri dei soldati), `operatori/`, `mappe/` (una partenza in piu per squadra), `effetti/terreno.gd`, `partita/`, `interfaccia/riepilogo.gd`
- **Attenzione**: i soldati 0-9 hanno i numeri di prima, il sesto blu e il 10 e il sesto rosso l'11. Per squadra e posto usare `Battle.lato(id)`, `Battle.posto(id)`, `Battle.numero(squadra, posto)`: `id / 5` e `id % 5` non bastano piu
- **Test**: tutte le prove, piu `prova_telecamera` e `prova_telecamera_schermo` nuove; schermate guardate. 120 partite tra computer sul Magazzino: round medi 14,4 (prima 14,0), vittorie del blu 43% (prima 41%)
- **Note/rischi**: e una prova di Luca. Si toglie con `IN_SQUADRA = 5` in `regole/battle.gd` (voce 14 di `SOSPESI.md`). Il gioco a cinque e stato provato; insieme vanno tolte `prova_telecamera*` e le righe sul sesto soldato in `prova_carte` e `prova_coop`. NOT VERIFIED: partita giocata da persone, FPS su grafica integrata con 12 soldati

### 2026-12-23 20:40 - Vista in avanti e GUARDATI ATTORNO (v0.39)
- **Chi**: Luca (con Claude)
- **PR/commit**: [PR 91](https://github.com/Akaoni97/war-or-death/pull/91)
- **Cosa e cambiato**: i soldati vedono solo davanti (cono di 120 gradi verso l'ultimo passo, piu chi e addosso). Mossa nuova GUARDATI ATTORNO, tasto V, 1 azione. Ventaglio a terra per dove guarda ognuno. Guardia solo davanti. Uno sparo dal buio segna un "?" da dove e partito. Fuoco e barricate dietro i muri non si vedono piu: prima si vedevano, era un errore della v0.20
- **File/aree**: nuovi `carte/vista.gd`, `partita/partita_vista.gd`; `carte/battaglia_carte.gd`, `battaglia_tattica.gd`, `unita_carte.gd`, `cpu_tattica.gd`; `regole/`; `mappe/mappa.gd` (`set_seen`); una riga in `operatori/pedina.gd` e `partita_carte.gd`
- **Test**: tutte le prove, piu `prova_vista` e `prova_vista_schermo` nuove. 120 partite tra computer sul Magazzino (strada larga per entrambe le squadre) con e senza: round medi 14,0 contro 14,3, vittorie del blu 41% contro 35%
- **Da provare**: quanto pesa spendere 1 azione per guardarsi attorno; se il ventaglio si legge bene
- **Note/rischi**: e una prova di Luca. Si toglie con `ATTIVA = false` in `carte/vista.gd`; con `GUARDA_COSTO = 0` la mossa e gratis. NOT VERIFIED: partita giocata da persone, FPS su grafica integrata

### 2026-12-23 20:05 - Le gambe nelle cadute (v0.38)
**Chi:** Nicholas (con Claude)
**Perche:** Nicholas: le gambe svolazzavano, si giravano fra loro e finivano sotto il pavimento.
- `operatori/corpo.gd`: anche, ginocchia e caviglie con limiti veri, gambe con uno spessore, punta del piede, contraccolpo sul busto, attrito nei giunti. Un corpo morto non puo guadagnare energia, quindi non trema e non scivola da solo. A terra si assesta e si ferma in 2-3 secondi.
- `operatori/scheletro.gd`: la gamba disegnata segue il bacino senza ribaltarsi; `sagoma()` misura zaini e borse di ogni modello per tenerli sopra il pavimento.
- `tests/prova_cadute.gd`: controlla distanza fra le gambe, scatti, pavimento e tremolio per ogni arma.
- **Bug della v0.37 corretto** (`partita/partita.gd`): se il PC rallentava, l'ultimo proiettile arrivava dopo che la vita era gia scesa e un soldato vivo cadeva e spariva. Ora chi muore si decide all'inizio dello sparo.
- **Memoria** (`audio/`, area di Kael): `amb_campioni.gd` teneva i suoni come testo in 8.000 pezzi e il gioco usava **5,3 GB** invece di 250 MB. Gli stessi suoni, byte per byte, ora sono 11 file `effetti/amb_*.ogg`; volumi ed eventi non toccati.
- **Da provare a mano**: FPS su grafica integrata, eseguibile Windows, cadute su Cittadina e Tavola a occhio.
- La riga di prenotazione delle cadute v0.37 era tornata in `IN-CORSO.md` con un'unione: tolta.

### 2026-12-23 19:33 - Strato ambientale vivo: pioggia, tuoni, corvi, guerra lontana
**Per:** Nicholas ("Vai" allo strato ambientale piu vivo)
- **Chi**: Nicholas + Kael
- **Cosa e cambiato**: in partita pioggia leggera in loop (tetto/lamiere nel Magazzino, asfalto in Citta/Cittadina), neon che ronza nel Magazzino, eventi rari ogni 22-48 s: tuono lontano, corvo, raffica, gocce, scricchiolio struttura, spari/artiglieria lontani molto bassi, sirena lontanissima rara. Ducking sotto gli spari, volumi bassi.
- **File/aree**: `prova-luca/audio/audio_gioco.gd`, `amb_campioni.gd` (11 campioni CC0 base64, poi diventati file .ogg), `tests/prova_audio.gd`, `docs/CREDITI-AUDIO.md`
- **Test**: prova_audio OK (pioggia/neon loop, evento, cambio mappa); suite completa in CI
- **Da provare**: ascolto Nicholas/Luca, mix pioggia/eventi sotto musica e spari
- **Note/rischi**: derivati dichiarati in CREDITI-AUDIO; ascolto MANUAL TEST REQUIRED

### 2026-12-23 19:30 - Cadute fisiche per ogni arma, pozze diverse, sangue che sgorga (v0.37)
**Per:** Nicholas ("ogni arma deve avere praticamente anche il modo di uccidere diverso, anche come lo sente il soldato")
- Nuovo `operatori/corpo.gd`: 17 punti con un peso legati da ossa e giunti. Da vivo i muscoli lo tengono in posa (accusa il colpo), da morto cedono. Come cade ogni arma e nella tabella `MODI`, come la sente chi resta vivo in `ACCUSA`: per cambiare una caduta bastano quei numeri. Fatto a mano, non con la fisica del motore: fluido al rallentatore, uguale su tutte le mappe, circa 0,6 ms a fotogramma per corpo e zero da fermo.
- `scheletro.gd`: `da_punti` mette le ossa dove dice il corpo. Tolte le pose finte `cedimento` e `a_terra`. `pedina.gd`: `accusa`, `die(resta, arma, verso, ostacoli, affonda)`, `steso`, segnale `a_terra`.
- `partita/*.gd`: si cade quando arriva l'ultimo proiettile, non mezzo secondo dopo. Chi si puo rianimare non affonda piu. Chi spara dal buio non lascia un verso nemmeno nella caduta.
- `sangue.gd`: quattro pozze nuove, misura secondo l'arma, a volte piu chiazze insieme; `sgorga` per i fiotti. La texture ora e 2048x1536.
- Corretto: il rallentatore per le cadute normali si tirava a sorte due volte, quindi usciva piu spesso di una volta su quattro.
- Provato: tutte le prove, piu la nuova `tests/prova_cadute.gd`. **Da provare a mano**: FPS su grafica integrata, eseguibile Windows, Cittadina e Tavola a occhio.

### 2026-12-23 18:36 - Il sangue, livello "deciso" (v0.36)
**Per:** Nicholas ("deciso, pero fatto meglio, sia direzioni che come macchie, che gocce")
- `effetti/sangue.gd` + `sangue.gdshader`: ogni goccia vola con la sua parabola e macchia dove arriva (terra, muro, oggetto), allungata secondo l'angolo. Tutte le macchie sono un disegno solo, le gocce in volo un altro. Disegni fatti da `strumenti/sangue_texture.py`, niente di esterno.
- Schizzi per arma, pozza sotto chi cade, gocce di chi e ferito (sempre con emorragia aperta, pochi passi altrimenti), impronte. Dentro i muri non finisce niente; un riparo che cede si porta via il suo sangue.
- Nemici nascosti: nessuna goccia, scia o impronta. Se chi spara non si vede, il sangue cade intorno e non dice da dove arriva. Ogni macchia ricorda quali squadre possono vederla.
- Impostazioni: voce "Sangue" (accesa). Serve anche per Steam, dove il sangue va dichiarato.
- Corretti due errori della v0.35: corpo da rianimare che spariva dopo il rallentatore (`pedina.gd`, `fine_caduta`), e camera che per un attimo guardava altrove passando dietro a chi cade.
- `Danni`: la ricerca degli ostacoli ora e `Danni.tra(...)`, usabile anche sulle mappe senza danni.
- Provato: tutte le prove, piu la nuova `tests/prova_sangue.gd`. **Da provare a mano**: FPS su grafica integrata, eseguibile Windows.

### 2026-12-23 17:43 - Colpo decisivo al rallentatore e riepilogo di fine partita (v0.35)
- **Chi**: Nicholas (con Claude)
- **Cosa e cambiato**: l'ultima caduta della partita si vede sempre da vicino e al rallentatore, le altre ogni tanto; un clic salta. A fine partita c'e una schermata nuova col migliore in campo, quattro premi e il confronto (in Cooperativa: la sfida tra i due giocatori). Regole e bilanciamento uguali.
- **File/aree**: nuovi `effetti/colpo_decisivo.gd` e `.gdshader`, `partita/cronaca.gd` (tiene i conti), `interfaccia/riepilogo.gd`, tre suoni `mat_decisivo*`, `mat_timbro`. Toccati `partita/*.gd`, `operatori/pedina.gd` (quanto si resta a terra). In partita ogni comando alle regole ora passa da `_applica`: chi ne aggiunge usi quello, non `battle.apply`, altrimenti i conti non lo vedono.
- **Test**: 24 prove senza schermo (nuova `prova_finale.gd`) e `prova_comandi`, tutte giuste. NOT VERIFIED: fluidita su scheda integrata, volume dei suoni all'ascolto, Cooperativa in due.
- **Da provare**: se il rallentatore dura il giusto e se una volta ogni quattro e troppo o poco (`OGNI_TANTO` in `partita/partita.gd`).

### 2026-12-23 17:17 - Proposta per Luca: vicolo nord con telecamere e luci a sensore
- **Chi**: Nicholas + Claude
- **PR/commit**: branch `claude/proposta-vicolo`
- **Cosa e cambiato**: solo documenti, il gioco e uguale. Proposta e domande per Luca, voce 12 in `SOSPESI.md`, avviso in `AVVISI.md`
- **File/aree**: nuovo `docs/proposta-vicolo-nord.md`
- **Test**: non servono

### 2026-12-23 17:08 - Le luci del Magazzino al loro posto (v0.34)
- **Chi**: Nicholas + Claude (Nicholas: "aggiusta i fari del camion e guarda se tutte le luci sono ok")
- **PR/commit**: branch `claude/luci-magazzino`
- **Cosa e cambiato**: il camion ha due fasci dritti invece di uno storto dal centro, e la luce si ferma al container. I due fari gialli del piazzale erano montati al contrario (vetro verso il muro): girati. La luce verde parte dalle cisterne, prima da sopra il container. Riflesso delle lampade abbassato: sul bagnato accendeva i bordi delle pozze e faceva strisce sui tetti dei container
- **File/aree**: `mappe/mappa.gd`, `effetti/ambiente.gd`, `tests/prova_area_carico.gd`, `tests/prova_ambiente.gd`
- **Test**: 23 prove headless e `prova_comandi` a schermo senza errori; ogni lampada guardata da vicino. Controllo nuovo: i fari guardano dove fanno luce
- **Da provare**: se i metalli ora sembrano troppo opachi
- **Note/rischi**: un disegno in piu per il secondo fascio. NOT VERIFIED: FPS su grafica integrata

### 2026-12-23 16:21 - Menu radio: luce sotto-placca e gracchio
- **Chi**: Nicholas + Kael (feedback Nicholas: via contorno arancione storto, luce sotto il pulsante, animazioni e gracchio; canzone menu la passa lui)
- **PR/commit**: branch `kael/menu-radio-luce-v2`
- **Cosa e cambiato**: la placca scelta non ha piu il contorno arancione storto: si accende una luce calda sotto/sotto-pulsante, alone ambra morbido che filtra in basso e LED sulla placca. DeathMatch, arancione gia nella foto, si spegne quando il fuoco e su un'altra placca. Quadrilateri placche ricalibrati sull'immagine radio vera. Animazioni: LED rosso PWR che pulsa, indicatore ambra che respira, ago sulla manopola grande che oscilla appena; ogni 9-16 secondi un gracchio breve di statica a basso volume sotto la musica, con sfarfallio LED e micro vibrazione della radio. Canzone menu NON cambiata: in `audio/musica.gd` dichiarato il punto di sostituzione `CANZONE_MENU`, si cambia quella riga quando Nicholas passa la sua canzone.
- **File/aree**: `prova-luca/interfaccia/menu.gd`, `prova-luca/interfaccia/menu_radio.gd` (coordinate placche), `prova-luca/audio/musica.gd` (solo punto sostituzione), `prova-luca/tests/prova_menu.gd`, `MODIFICHE.md`, `IN-CORSO.md`
- **Test**: prova_menu e prova_selezione_mappa Godot 4.8; screenshot hover 1600x900 guardato e iterato (fuoco DeathMatch e Cooperativa)
- **Da provare**: giudizio Nicholas/Luca: luce sotto-placca, gracchio non disturbante, LED/ago, click/frecce, FPS grafica integrata (MANUAL TEST REQUIRED)
- **Note/rischi**: file Claude area di carico intoccati, VERSIONI.md non toccato perche prenotato da Claude; musica invariata in attesa della canzone di Nicholas.

### 2026-12-23 16:54 - Il camion piu lungo e meno alto (v0.33)
- **Chi**: Nicholas + Claude (Nicholas: "poco lungo e tanto alto")
- **PR/commit**: branch `claude/camion-lungo`
- **Cosa e cambiato**: la motrice passa da 1,9 a 2,9 di lunghezza e da 2,0 a 1,8 di altezza, con cabina piu profonda, serbatoi e tre assi. Occupa 3 caselle, riga Q 8-10: la casella Q8 prima era libera. Fari, riga del parcheggio e fascio di luce spostati
- **File/aree**: `strumenti/props.py`, `mappe/modelli/p_motrice_m.res`, `mappe/mappa.gd`, `effetti/dettagli.gd`
- **Test**: 23 prove headless e `prova_comandi` a schermo senza errori; 300 partite tra computer, blu 52%, rossi 48%
- **Da provare**: se ora il camion convince accanto ai soldati
- **Note/rischi**: NOT VERIFIED: FPS su grafica integrata

### 2026-12-23 16:41 - I mezzi in proporzione ai soldati (v0.32)
- **Chi**: Nicholas + Claude (scelta di Nicholas: solo le altezze, il camion resta largo una casella)
- **PR/commit**: branch `claude/altezze-mezzi`
- **Cosa e cambiato**: rispetto a un soldato (1,25) i container passano da alti uguale a 1,25 volte, la motrice da 1,2 a 1,6, il furgone da 1,1 a 1,25, il muletto da 1,1 a 1,25; le cisterne scendono da 0,85 a 0,7. Ruote e vetri ridisegnati, non stirati. Telone del cassone alzato. Fuoco sul container rosso e fari del camion spostati di conseguenza
- **File/aree**: `strumenti/props.py`, 8 modelli in `mappe/modelli/`, `mappe/mappa.gd` (posizione fari), `effetti/ambiente.gd` (posizione fuoco)
- **Test**: 23 prove headless e `prova_comandi` a schermo senza errori. Visibilita dei soldati dietro ai mezzi, dalla vista iniziale: in media si vede il 66% (prima 77%), quasi nascosto 1 caso su 193
- **Da provare**: se i container danno fastidio inclinando la visuale
- **Note/rischi**: con la visuale abbassata a 40 gradi un soldato accanto a un container puo sparire quasi del tutto (51 casi su 320, prima 0): basta girare o rialzare la vista. Gli stessi modelli sono in Cittadina e Tavola: crescono anche li, da guardare. NOT VERIFIED: FPS su grafica integrata

### 2026-12-23 16:26 - Area di carico nel Magazzino (v0.31)
- **Chi**: Nicholas + Claude (scelta di Nicholas: riempire la fascia sud, che nelle partite provate non usava nessuno)
- **PR/commit**: branch `claude/area-di-carico`
- **Cosa e cambiato**: nella fascia sud (righe O-R) c'e un camion col cassone aperto che si attraversa, coperto di fianco e scoperto dalle teste, con due corsie intorno: container frigo, bancali, sacchi, cemento, cisterne che perdono. Il lampione si distrugge con 3 attacchi e i fari si spengono colpendo il muso. La cassa con carta della fascia sud e ora accanto al cassone. Il computer in alcune partite passa di qui con tutta la squadra. La claymore ha il suo suono
- **File/aree**: `mappe/mappa.gd`, 5 modelli nuovi in `mappe/modelli/` (da `strumenti/props.py`), `effetti/ambiente.gd`, `dettagli.gd`, `danni.gd`, `ripari.gd`, `carte/cpu_tattica.gd`, `carte/carte.gd`, `partita/partita_carte.gd`, `partita_tattica.gd`, `audio/suoni_materiali.gd`, nuovo `tests/prova_area_carico.gd`
- **Test**: 23 prove headless e `prova_comandi` a schermo senza errori. Equilibrio tra computer: 300 partite, blu 51%, rossi 49%; i rossi passano dalla zona in 27 partite su 100
- **Da provare**: se il cassone e una strada che vale il rischio, se la zona si legge bene col lampione spento, il volume della claymore
- **Note/rischi**: NOT VERIFIED: FPS su grafica integrata e ascolto. Mandare solo 1, 2 o 3 soldati ad aggirare e stato provato e scartato: la squadra divisa perdeva 6 volte su 10. Il computer non sa ancora scegliere il cassone in base a cosa succede: lo decide a inizio partita. Difetto gia presente prima: chiudendo il gioco nei primissimi secondi di una partita puo restare appeso (visto solo qui su Linux, da controllare su Windows)

### 2026-12-23 16:05 - Riparata la build: menu radio nel launcher
- **Chi**: Nicholas + Kael
- **PR/commit**: branch `kael/fix-build-menu-radio`
- **Cosa e cambiato**: i run Actions 53 (menu 3D vivo) e 55 (menu radio PR #45) si fermavano su `prova_impostazioni.gd`, che cercava il bottone "OPZIONI" in maiuscolo mentre le placche radio si chiamano "Opzioni". La prova ora cerca senza distinguere maiuscole/minuscole: gioco invariato, menu radio come foto B finalmente pubblicabile nel launcher.
- **File/aree**: `prova-luca/tests/prova_impostazioni.gd`, `MODIFICHE.md`, `AVVISI.md`, `IN-CORSO.md`
- **Test**: suite completa `crea_build.sh` in locale come GitHub (prova_impostazioni e prova_menu verdi, export Windows riuscito); verifica finale sul run Actions dopo il merge.
- **Da provare**: dal launcher AGGIORNA ORA: radio come foto, click/frecce sulle sei placche, pannelli, FPS grafica integrata (MANUAL TEST REQUIRED).
- **Note/rischi**: file Claude area di carico intoccati; note launcher ancora da VERSIONI v0.30 perche VERSIONI.md e prenotato da Claude.

### 2026-12-23 15:38 - Menu radio militare come foto B
- **Chi**: Nicholas + Kael (scelta di Nicholas: radio B esattamente come foto, placche selezionabili)
- **PR/commit**: branch `kael/menu-radio`
- **Cosa e cambiato**: nel menu 3D vivo del Magazzino ora a sinistra c'e la radio militare intera estratta dalla foto approvata: badge con teschio e fucili, titolo WAR OR DEATH, manopole PWR, LED rosso, sei placche disegnate DEATHMATCH / COOPERATIVA / COME SI GIOCA / OPZIONI / CREDITI / ESCI, griglia altoparlante, manopola, targhetta FIELD RADIO e cavo a spirale. Le placche disegnate sono cliccabili davvero con zone invisibili esatte sul quadrilatero inclinato: passaggio/fuoco accende la luce ambra sulla placca, la radio si solleva appena di scala, suono hover/click, frecce + Invio da tastiera. Pannelli cooperativa/aiuto/opzioni/crediti in stile radio oliva/ambra a destra, selezione mappa invariata sul 3D vivo, musica invariata.
- **File/aree**: nuovo `prova-luca/interfaccia/menu_radio.gd` (+ `.uid`, radio WebP trasparente base64 nel codice come le anteprime mappa, niente binario separato), `interfaccia/menu.gd` fuori aiuto Claude, `tests/prova_menu.gd`
- **Test**: prova_menu verde (radio caricata, sei zone esatte, luce al fuoco, misure 1600x900/1280x720/1920x1200/2560x1080) e prova_selezione_mappa verde Godot 4.8; screenshot 1600x900 guardato e iterato.
- **Da provare**: giudizio Nicholas/Luca stasera: radio come foto, click/frecce sulle placche, pannelli, leggibilita e FPS grafica integrata (MANUAL TEST REQUIRED).
- **Note/rischi**: Claude continua sulle coperture distruttibili, aiuto menu intoccato, nessuna sovrapposizione.

### 2026-12-23 14:34 - I ripari cedono mentre spari, cassa vuota davvero (v0.30)
- **Chi**: Nicholas + Claude (chiesto da Nicholas dopo aver provato la v0.29)
- **PR/commit**: branch `claude/ripari-in-diretta`
- **Cosa e cambiato**: il riparo si rompe al secondo proiettile della raffica (o al primo, se e uno solo), oppure nell'istante dello scoppio; prima aspettava la fine della raffica e il danno. La cassa rotta e un modello vuoto con assi spezzate, aperto dal lato dello sparo; niente piu buco dipinto. Le regole non cambiano.
- **File/aree**: `partita/partita.gd` (`_arriva`, `_scoppiato`), `partita/partita_carte.gd`, `partita/partita_tattica.gd` (`_crolli`), `effetti/ripari.gd` (`_svuota`), `effetti/danni.gd`, `effetti/rottami.gd`
- **Test**: tutte le prove e `prova_comandi`; `prova_coperture` misura anche quando cede (circa 0,18 s dopo il primo colpo)
- **Da provare**: FPS su PC con grafica integrata (MANUAL TEST REQUIRED)

### 2026-12-23 14:03 - I ripari si distruggono (v0.29)
- **Chi**: Nicholas + Claude (regola scelta da Nicholas)
- **PR/commit**: branch `claude/coperture-distruttibili`
- **Cosa e cambiato**: nel Magazzino 25 ripari (casse, bancali, scrivanie, scaffali, server, fari) reggono 3 attacchi contro chi ci sta dietro, a segno o no, compresi guardia e soppressione. Poi non coprono piu e la casella e libera. Granate e barili li distruggono subito. Un riparo rotto copre come intero. La carta di una cassa distrutta resta tra i rottami.
- **File/aree**: regole in `mappe/board.gd`, `carte/tavola_carte.gd`, `carte/battaglia_tattica.gd` (evento `cover`), numero in `carte/carte.gd` (`RIPARO_REGGE`); forme rotte in `effetti/ripari.gd`; `effetti/danni.gd`, `effetti/rottami.gd`, `effetti/ambiente.gd`, `audio/suoni_materiali.gd`, `partita/partita_tattica.gd`, aiuto in `interfaccia/menu.gd`
- **Test**: nuovo `tests/prova_coperture.gd`, tutte le prove e `prova_comandi`. 280 partite tra computer, meta con e meta senza la regola: circa 1 riparo distrutto a partita, vittorie blu 56% con e 57% senza.
- **Da provare**: se 3 attacchi sono giusti, FPS su PC con grafica integrata e suoni (MANUAL TEST REQUIRED)
- **Note/rischi**: Citta e Cittadina non cambiano. Il computer sa che il riparo non c'e piu, ma non spara apposta per distruggerlo.

### 2026-12-23 14:14 - Menu 3D vivo nel Magazzino
- **Chi**: Nicholas + Kael (scelta di Nicholas: piu 3D e piu animazioni nel menu)
- **PR/commit**: branch `kael/menu-3d-vivo`
- **Cosa e cambiato**: via l'immagine ferma del tavolo di guerra. Dietro le placche ora c'e il diorama vero del Magazzino con camera cinematografica lenta, i 5 operatori in pattuglia/copertura/mira, polvere nell'aria, LED radio che pulsa e insegna "MAGAZZINO - SETTORE 7". Placche in acciaio/khaki/ambra con luce e scala al passaggio, pannelli che entrano scorrendo, selezione mappa traslucida sul 3D vivo con carte che si sollevano al fuoco. Musica invariata.
- **File/aree**: nuovo `prova-luca/interfaccia/menu_vivo.gd`, `interfaccia/menu.gd` (fuori aiuto Claude), `interfaccia/selezione_mappa.gd`, `tests/prova_menu.gd`. Mappa Magazzino riusata in lettura, file mappa/partita/effetti intoccati.
- **Test**: prova_menu e prova_selezione_mappa verdi Godot 4.8; screenshot 1600x900 guardato e iterato due volte.
- **Da provare**: giudizio Nicholas/Luca su menu vivo, leggibilita, animazioni e FPS grafica integrata (MANUAL TEST REQUIRED).
- **Note/rischi**: Claude continua sulle coperture distruttibili, nessuna sovrapposizione.

### 2026-12-23 13:12 - Il suono dei materiali (v0.28)
- **Chi**: Nicholas + Claude (richiesta di Nicholas)
- **PR/commit**: branch `claude/suoni-materiali`
- **Cosa e cambiato**: 39 campioni nuovi creati da zero. I pezzi con la fisica suonano al contatto, piu forte se l'urto e forte e piu acuti se sono piccoli. Colpi sul materiale giusto, casse che cedono, barili, macerie, molotov, filo a strappo, barricata, fuoco, generatore, lampada guasta, passi sui detriti.
- **File/aree**: nuovi `audio/suoni_materiali.gd`, `audio/effetti/mat_*.ogg`, `strumenti/suoni_materiali.py`, `tests/prova_suoni_materiali.gd`; segnali in `effetti/danni.gd` e `effetti/rottami.gd`; agganci in `partita/partita.gd`, `partita/partita_tattica.gd`, `audio/audio_gioco.gd` (il bossolo a tempo tace dove cade quello vero); `docs/CREDITI-AUDIO.md`
- **Test**: tutte le prove e `prova_comandi`. Audio del gioco registrato e misurato: picco massimo -1,8 dB, nessuna distorsione; attacco immediato.
- **Da provare**: ascolto di Nicholas e Luca: realismo e volumi (MANUAL TEST REQUIRED). Claude misura i suoni ma non li sente.
- **Note/rischi**: lettori separati, quindi spari e voci non vengono tagliati. I campioni di Kael non sono stati toccati. Cadute e colpi per materiale solo nel Magazzino, dove ci sono i danni; molotov, filo e barricata ovunque.

### 2026-12-23 11:47 - Pass suono realismo (v0.27): voci soldato, passi per superficie, ambiente per mappa
- **Chi**: Nicholas + Kael
- **PR/commit**: PR #43, branch `kael/audio-realismo`
- **Cosa e cambiato**: voci di soldato vere uomo/donna via radio (contatto, andiamo, granata, medico, coprimi, fuoco di copertura, bersaglio giu, ricarica, ferito; niente TTS), passi diversi per superficie e mappa, spari con eco interno nel Magazzino e versione lontana per tiratori nascosti/distanti, bossolo, ricarica Pesante/Cecchino, impatti cemento/terra, ambiente per mappa (magazzino notturno; vento e grilli in Citta/Cittadina) che si abbassa sotto gli spari. 76 campioni nuovi, onset <=10 ms su 76/76.
- **File/aree**: `prova-luca/audio/audio_gioco.gd`, `prova-luca/audio/effetti/*.ogg` + `.import`, agganci partita, crediti `docs/CREDITI-AUDIO.md` e menu, `prova-luca/tests/prova_audio.gd`, v0.27 in `prova-luca/VERSIONI.md` + `prova-luca/carte/carte.gd`
- **Test**: Godot 4.8 locali 20/20 OK con binari presenti; CI/build Actions verificate al merge.
- **Da provare**: ascolto Nicholas/Luca: voci EN, mix spari/passi/ambiente, ducking (MANUAL TEST REQUIRED).
- **Note/rischi**: campioni CC0 creditati; spari interno/lontano e alcuni effetti derivati dichiarati in `docs/CREDITI-AUDIO.md`.

### 2026-12-23 10:28 - Standard visivo Magazzino per tutte le mappe: Citta e Cittadina allineate
- **Chi**: Nicholas + Kael
- **PR/commit**: branch `kael/standard-magazzino`
- **Cosa e cambiato**: decisione di Nicholas registrata come regola 13 in `REGOLE.md` e sezione "Standard visivo Magazzino" in `docs/design.md`: il Magazzino e il riferimento visivo per tutte le mappe. Audit allo stesso zoom: la Citta distrutta era sotto standard (tetti piatti che coprivano gli interni, alberi a lecca-lecca, auto giocattolo, niente finestre/insegne/segni a terra) e ora ha tetti rotti con travature, interni arredati leggibili, finestre accese calde e fredde, insegne di magazzino e supermercato con tenda, manifesti, auto distrutte riconoscibili, alberi veri, parco vissuto (sentieri, panchine, fioriere, statua caduta), lampioni con braccio e cavi, olio/gomme/cartoni/carte/tombini/crepe/coni distanziati. La Cittadina era gia premium: aggiunti i segni vissuti del Magazzino che mancavano (carte, cartoni, olio, segni di gomme, frecce sul viale, cavi tra i lampioni, manifesti ai muretti della piazza, coni, vegetazione). Luci di entrambe piu contrastate caldo/freddo come il Magazzino, restando leggibili.
- **File/aree**: `REGOLE.md`, `docs/design.md`, `IN-CORSO.md` (decisione), nuovi `prova-luca/mappe/decorazioni_citta.gd` e `decorazioni_cittadina.gd` (+ `.uid`), agganci e luci in `mappe/mappa_citta.gd` e `mappe/mappa_tavola.gd`, controlli in `tests/prova_mappa_citta.gd` e `tests/prova_mappa_tavola.gd`
- **Test**: Godot 4.8, suite 19/19 verde (`prova_comandi` esclusa, vuole finestra vera; due flake da carico parallelo riprovate da sole e verdi). Citta: 3.412 istanze decorazioni in 142 MultiMesh (nodi mappa 541 -> 313), 12 partite CPU 8-4, round medio 15,6, scelta CPU piu lenta 48 ms. Cittadina: 498 istanze nuove in 17 MultiMesh, 12 partite 6-6, round medio 17,4, linea di tiro max 20 caselle = 50 m. Nuovi controlli: decorazioni presenti e istanziate, caselle/muri identici prima e dopo `build_view`. Screenshot prima/dopo allo stesso zoom guardati.
- **Da provare**: playtest Nicholas/Luca: giudizio visivo Citta e Cittadina contro il Magazzino, leggibilita in partita e FPS su grafica integrata (MANUAL TEST REQUIRED).
- **Note/rischi**: solo grafica: regole, caselle, coperture e simmetria invariate. Versione non alzata: `VERSIONI.md` e `carte/carte.gd` erano occupati da Claude (fisica Magazzino) alla prenotazione; la riga entra nella prossima versione.
### 2026-12-23 10:15 - Fisica vera per le cose rotte (v0.26)
- **Chi**: Nicholas + Claude
- **PR/commit**: branch `claude/magazzino-fisica`
- **Cosa e cambiato**: i pezzi rotti del Magazzino usano il motore fisico (Jolt): urti, pile, rotolamenti. Le esplosioni rilanciano quelli a terra, i barili lasciano coperchi e lamiere, i bossoli restano, i soldati visibili spostano i pezzi, casse e oggetti colpiti oscillano.
- **File/aree**: nuovo `effetti/rottami.gd`; `effetti/danni.gd`, `effetti/pezzi.gdshader`, `effetti/effetti.gd` (bossoli), `effetti/ambiente.gd`, `project.godot` (motore fisico), `tests/prova_danni.gd`, nuovo `tests/prova_rottami.gd`
- **Test**: tutte le prove e `prova_comandi`; filmati guardati. Pezzi fermi: nessun calcolo. Caso peggiore, 329 pezzi tutti in volo: circa 2 ms per passo su questa macchina.
- **Da provare**: FPS su grafica integrata (MANUAL TEST REQUIRED).
- **Note/rischi**: solo grafica, le regole non leggono la fisica. I soldati nascosti non muovono niente, per non svelarsi. Suoni di assi e lamiere: area di Kael.

### 2026-12-23 07:57 - Illustrazioni definitive delle quattro carte (v0.25)
- **Chi**: Nicholas + Claude (richiesta di Luca, ok di Nicholas)
- **PR/commit**: branch `claude/carte-illustrazioni`
- **Cosa e cambiato**: Claymore, Filo a strappo, Molotov e Barricata hanno l'illustrazione definitiva, con le stesse luci delle altre. Le spiegazioni di tre righe non toccano piu il bordo della carta. Nelle note della v0.25 c'e anche il magazzino che si rovina, uscito prima senza numero.
- **File/aree**: `carte/immagini/{claymore,filo,molotov,barricata}.jpg`, `strumenti/carte_arte.py`, `carte/carta_vista.gd`, `carte/carte.gd` (versione), `VERSIONI.md`
- **Test**: tutte le prove e `prova_comandi`; carte guardate grandi e piccole. Nessun asset esterno.
- **Note/rischi**: solo grafica.

### 2026-12-23 07:22 - Selezione mappa dal menu (v0.24)
- **Chi**: Nicholas + Kael
- **PR/commit**: branch `kael/selezione-mappa`
- **Cosa e cambiato**: DeathMatch e Cooperativa Locale (dopo i nomi) aprono la scelta della mappa in stile tavolo di guerra: tre carte grandi acciaio/khaki/ambra con anteprima vera, nome, grandezza e descrizione tattica di Magazzino 24x18, Citta distrutta 48x36 e Cittadina 60x60. Click su una carta parte subito la modalita su quella mappa; CASUALE evidente sotto le carte sceglie una delle tre e parte; frecce + Invio da tastiera, hover ambra, Indietro ed Esc tornano al menu. L'ultima scelta resta salvata, evidenziata col distintivo ULTIMA SCELTA e col fuoco gia sopra. In pausa ESC il cambio mappa usa la stessa scelta salvata e la voce dice in quale mappa si passa.
- **File/aree**: nuovi `prova-luca/interfaccia/selezione_mappa.gd`, `prova-luca/interfaccia/anteprime_mappa.gd` (anteprime JPG 720x402 codificate base64 in testo, rigenerabili con `prova-luca/strumenti/anteprime_mappa.py`: il connettore GitHub accetta solo testo UTF-8, niente binari separati), `prova-luca/tests/prova_selezione_mappa.gd`; agganci `interfaccia/menu.gd`, `partita/partita.gd` (solo pausa mappa), `mappe/mappa.gd` (solo percorso opzioni per le prove); v0.24 in `VERSIONI.md` e `carte/carte.gd`
- **Test**: nuova prova_selezione_mappa verde (anteprime, ultima scelta/fuoco/frecce, click, casuale, indietro/Esc, DeathMatch e Cooperativa partono sulla mappa scelta, pausa coerente); suite completa 18/18 verde in Godot 4.8 (prova_comandi esclusa, vuole finestra vera); screenshot 1600x900 e 1280x720 guardati e corretti (distintivo, anteprima Citta schiarita).
- **Da provare**: playtest Nicholas/Luca: click e frecce sulle carte, CASUALE, ultima scelta ricordata al riavvio, cambio mappa in pausa, leggibilita a tutto schermo (MANUAL TEST REQUIRED).
- **Note/rischi**: anteprima Magazzino rigenerata dalla build attuale; Citta e Cittadina dalle schermate esistenti. Cooperativa Online resta IN ARRIVO e non passa dalla selezione.

### 2026-12-23 07:31 - Il magazzino si rovina dove arrivano i colpi
- **Chi**: Nicholas + Claude
- **PR/commit**: branch `claude/magazzino-danni`
- **Cosa e cambiato**: ogni proiettile segue la sua traiettoria e lascia il segno dove arriva: intonaco scheggiato sui muri, lamiera forata, sacchi bucati. Le casse di legno si scavano nel punto colpito, perdono assi e dopo molti colpi o un'esplosione si sfondano. Assi e calcinacci restano a terra fino a fine partita. Anche chi viene preso in copertura vede schegge sulla sua copertura.
- **File/aree**: nuovi `effetti/danni.gd`, `effetti/danni.gdshader`, `effetti/pezzi.gdshader`, `effetti/texture/danni.png` (da `strumenti/danni_texture.py`), `tests/prova_danni.gd`; agganci in `effetti/effetti.gd` e `effetti/ambiente.gd`
- **Test**: tutte le prove e `prova_comandi`; filmati di spari veri guardati. Un disegno in piu, 32 microsecondi a proiettile.
- **Da provare**: FPS su grafica integrata (MANUAL TEST REQUIRED).
- **Note/rischi**: solo grafica: una cassa sfondata copre e blocca come prima. Solo nel Magazzino. Versione non alzata: `VERSIONI.md` e `carte.gd` sono prenotati da Kael (vedi `AVVISI.md`).

### 2026-12-23 00:01 - Terza mappa: cittadina dalla tavola tecnica (v0.23)
- **Chi**: Nicholas + Kael
- **PR/commit**: PR #39, branch `kael/mappa-tavola-tecnica`
- **Cosa e cambiato**: terza mappa giocabile 60x60 dalla tavola tecnica di Nicholas: cittadina 150x150 m (casella 2,5 m), viale 10 m, secondarie 7,5 m, vicoli 2,5 m, piazza con chiesa in rovina, commerciale, residenziale, posti di blocco, crateri, carro/camion/auto in proporzione. Dal menu di pausa si gira Magazzino -> Citta distrutta -> Cittadina (tavola tecnica); scelta salvata. Magazzino e Citta 48x36 invariate.
- **File/aree**: nuovi `prova-luca/mappe/mappa_tavola.gd`, `prova-luca/tests/prova_mappa_tavola.gd`; agganci `mappe/mappa.gd` (crea), `partita/partita.gd` (giro mappe in pausa), `carte/carte.gd` + `VERSIONI.md` v0.23
- **Test**: tutte le 17 prove automatiche OK (prova_comandi esclusa, vuole finestra vera); prova_mappa_tavola ERRORI 0: collegamento totale, simmetria rotazionale, 12 casse, linee di tiro max 20 caselle = 50 m, 12 partite CPU vs CPU 6-6, round medio 17,4, scelta CPU piu lenta 105 ms. Screenshot guardato.
- **Da provare**: playtest Nicholas/Luca sulla cittadina: leggibilita, tempi di contatto, numeri, FPS grafica integrata con mappa 60x60 (MANUAL TEST REQUIRED).
- **Note/rischi**: nebbia calcolata entro raggio 18 caselle come sulla citta, per performance. Selezione mappa nel menu principale da agganciare in futuro (ora in pausa, come la citta).

### 2026-12-22 22:45 - Il magazzino vissuto (v0.22)
- **Chi**: Nicholas + Claude
- **PR/commit**: branch `claude/magazzino-dettagli`
- **Cosa e cambiato**: scritte DEPOSITO 7 e CARICO, frecce, cartelli ai muri, segni di gomme, olio, cartoni, carte negli uffici, cavi del generatore e dei server.
- **File/aree**: nuovi `effetti/dettagli.gd`, `effetti/dettagli.gdshader`, `effetti/texture/dettagli.png` (disegnata da `strumenti/dettagli_texture.py`, nessun asset esterno); aggancio in `effetti/ambiente.gd`; `tests/prova_ambiente.gd`
- **Test**: tutte le prove e `prova_comandi`, immagini guardate da due lati. Tutto in un solo oggetto: un disegno in piu.
- **Da provare**: FPS su grafica integrata (MANUAL TEST REQUIRED).
- **Note/rischi**: caselle e regole uguali. Se si sposta un muro o un oggetto, la prova dice quale cartello resta senza muro o quali gomme passano sotto un oggetto. I dettagli non brillano mai: a terra brillano solo trappole e cose da prendere.

### 2026-12-22 22:33 - Il magazzino e vivo (v0.21)
- **Chi**: Nicholas + Claude
- **PR/commit**: branch `claude/magazzino-vivo`
- **Cosa e cambiato**: nella mappa Magazzino ci sono polvere sotto le lampade, una lampada che cede con scintille, allarme rosso che pulsa, spie dei server, fasci dei fari, fumo del generatore e fuoco sul container rosso. Le lampade del capannone sono piu forti. Voce nuova in Impostazioni: Atmosfera.
- **File/aree**: nuovi `effetti/ambiente.gd` e quattro shader in `effetti/`, `tests/prova_ambiente.gd`; agganci in `partita/partita.gd` e `interfaccia/impostazioni.gd`
- **Test**: tutte le prove e `prova_comandi`, filmati guardati. 14 disegni in piu, nessuna ombra nuova, circa 7% di tempo in piu su questa macchina senza scheda video.
- **Da provare**: FPS su grafica integrata con Atmosfera accesa e spenta (MANUAL TEST REQUIRED).
- **Note/rischi**: caselle, vista e regole uguali; `mappe/mappa.gd` non toccato. L'atmosfera trova le luci dalla posizione: se si spostano in `_lights()`, vanno aggiornate le costanti in `ambiente.gd` (la prova se ne accorge).

### 2026-12-22 22:45 - 12 meccaniche nuove: trappole, guardia, fuoco, sangue (v0.20)
- **Chi**: Luca + Claude
- **PR/commit**: [PR 91](https://github.com/Akaoni97/war-or-death/pull/91)
- **Cosa e cambiato**: quattro carte nuove (claymore, filo a strappo, molotov, barricata), guardia, soppressione, fuoco incrociato, barili che esplodono, rumore di chi corre, ferite che sanguinano (spiegate la prima volta), zaino di chi cade, arma speciale al centro dal round 3. Eliminare un nemico non regala piu una carta. Il computer usa tutto e fa anche lui i gesti di frugare e soccorrere. Regole e numeri in `prova-luca/CARTE.md`.
- **File/aree**: nuovi `carte/battaglia_tattica.gd`, `carte/cpu_tattica.gd`, `partita/partita_tattica.gd`, `effetti/terreno.gd`; agganci in `carte/`, `partita/partita_carte.gd`, `partita/partita_coop.gd`, `mappe/board.gd`, `mappe/mappa.gd`, `regole/cpu.gd`, aiuto in `interfaccia/menu.gd`
- **Test**: tutte le 15 prove automatiche OK (nuove `prova_tattica.gd`, 92 controlli, e `prova_tattica_schermo.gd` coi click veri), esportazione Windows OK, schermate guardate. 40 partite tra computer: 11,4 round in media, 21 a 19. NOT VERIFIED: partita tra persone, prestazioni su una scheda grafica vera
- **Da provare**: se i numeri reggono tra persone, se i pulsanti G/R/B sono comodi, fluidita con il fuoco sulla grafica integrata
- **Note/rischi**: le illustrazioni delle quattro carte sono provvisorie, le definitive sono chieste a Nicholas. `partita.tscn` ora punta a `partita_tattica.gd`.

### 2026-12-22 22:16 - Soldati vivi: respiro, lancio, casse, rianimazione, esultanza
- **Chi**: Nicholas + Claude
- **PR/commit**: branch `claude/soldati-vivi`
- **Cosa e cambiato**: da fermi i soldati respirano, spostano il peso e si guardano intorno. Granata e fumogeno partono dal braccio. Chi cerca nelle casse si china e fruga, il medico si inginocchia sul ferito e chi viene rianimato si rialza da terra. A fine partita chi ha vinto esulta, poi arriva il menu.
- **File/aree**: `operatori/pedina.gd` (`respira`, `lancia`, `fruga`, `soccorre`, `esulta`), `operatori/scheletro.gd` (pose, mano sinistra libera), `partita/partita.gd` (`_respirano`, `_braccio`, `_gesto`, `_finish`), `effetti/effetti.gd` (`prima_del_lancio`), `tests/prova_animazioni.gd`
- **Test**: tutte le prove e `prova_comandi`; gesti guardati in filmato. Il respiro costa 16 microsecondi a soldato, 24 volte al secondo.
- **Da provare**: FPS su grafica integrata: chi si muove fa ridisegnare anche la sua ombra (MANUAL TEST REQUIRED).
- **Note/rischi**: regole e numeri uguali. Versione non alzata: `VERSIONI.md` e `carte.gd` erano prenotati da Luca, la riga entra nella sua prossima versione. I gesti di casse e medico per ora si vedono solo per chi gioca, non per il computer (vedi `AVVISI.md`).

### 2026-12-22 22:05 - Il computer non sa chi ha il giubbotto (v0.19)
- **Chi**: Luca + Claude
- **PR/commit**: PR "Il computer non sa chi ha il giubbotto (v0.19)"
- **Cosa e cambiato**: scegliendo a chi sparare e se usare la carta Perforante, il computer ragiona come se nessuno avesse il giubbotto. Il danno vero resta ridotto a 1.
- **File/aree**: `regole/cpu.gd`, `carte/cpu_carte.gd`, `tests/prova_carte.gd`, `CARTE.md`.
- **Test**: tutte le prove, con un controllo nuovo che prima falliva.
- **Note/rischi**: chi scrive nuove scelte del computer usi `_tiro`, non `preview_shot`.

### 2026-12-22 21:48 - Menu: etichette DEATHMATCH / COOPERATIVA
- **Chi**: Nicholas + Kael
- **PR/commit**: PR #33, branch `kael/menu-etichette`, binario v2 caricato `ca73877`
- **Cosa e cambiato**: stessa schermata tavolo di guerra, placche allineate alle funzioni: DEATHMATCH vs CPU e COOPERATIVA locale e online. Stesso path immagine, zone cliccabili invariate.
- **File/aree**: `prova-luca/interfaccia/menu-tavolo-guerra.jpg` (binario v2 1920x1080), `MODIFICHE.md`
- **Test**: immagine guardata (etichette corrette, composizione invariata); Godot 4.8 headless prova_menu OK voci=21, prova_interfaccia ERRORI 0
- **Da provare**: click placche e leggibilita su PC Nicholas/Luca dopo merge e build
- **Note/rischi**: zone cliccabili invariate, nessun codice toccato

### 2026-12-22 21:48 - Simbolo del giubbotto, segreto per l'avversario (v0.18)
- **Chi**: Luca + Claude
- **PR/commit**: PR "Simbolo del giubbotto, segreto per l'avversario (v0.18)"
- **Cosa e cambiato**: chi porta il giubbotto ha un simbolo blu accanto alla vita e nel riquadro, solo per la sua squadra. L'avversario non vede simbolo, barra ne la carta mentre viene giocata; puntandolo legge "danno fino a 2".
- **File/aree**: `partita/partita_carte.gd`, `carte/battaglia_carte.gd` (nuova `tiro_noto`), `interfaccia/stile.gd`, prove, `CARTE.md`.
- **Test**: tutte le prove, con quattro controlli nuovi sul segreto; schermata.
- **Note/rischi**: il computer usa ancora il danno vero quando sceglie a chi sparare, quindi sa chi ha il giubbotto.

### 2026-12-22 21:42 - Il giubbotto si vede: barra blu in coda alla vita (v0.17)
- **Chi**: Luca + Claude
- **PR/commit**: PR "Il giubbotto si vede (v0.17)"
- **Cosa e cambiato**: il giubbotto allunga la barra della vita con un pezzo blu, che si accorcia a ogni round. Regola confermata da Luca: per 6 round ogni tiro toglie solo 1. La scritta "GIUB" vicino al nome non serve piu.
- **File/aree**: `partita/partita_carte.gd`, `interfaccia/stile.gd`, `tests/prova_interfaccia.gd`, `CARTE.md`.
- **Test**: tutte le prove; barre guardate in schermata su tutti i ruoli.
- **Note/rischi**: il blu del giubbotto e piu scuro di quello dello scudo, perche dura a tempo e non assorbe colpi.

### 2026-12-22 21:40 - Seconda mappa citta distrutta grande 48x36 (v0.16)
- **Chi**: Nicholas + Kael
- **PR/commit**: branch `kael/mappa-citta`
- **Cosa e cambiato**: seconda mappa enorme, quartiere intero dal layout delle foto di Nicholas (magazzino grande sinistra col piazzale, strada curva, diagonali incrociate, palazzine basse tetti marroni, parco centrale, incrocio basso; niente nomi reali). Interni combattibili con porte e divisori, macchine e furgoni distrutti come coperture, macerie, lampioni, alberi, strisce pedonali. Si sceglie dal menu di pausa in partita ("Mappa: ... (cambia)"), scelta salvata; vale per DeathMatch e Cooperativa. Simmetria rotazionale 180 gradi: partenze, casse e geometria specchiate, nessun vantaggio di lato.
- **File/aree**: nuovo `prova-luca/mappe/mappa_citta.gd`, `mappe/mappa.gd` (dimensione/partenze/casse/pattuglia per mappa, scelta salvata), `mappe/arch.gdshader` (zone erba e marciapiede), agganci minimi `partita/partita.gd`, `partita_carte.gd`, `partita/camera.gd` (limiti e zoom 90), `carte/battaglia_carte.gd` (casse per mappa), nuovo `tests/prova_mappa_citta.gd`
- **Test**: prova_mappa_citta ERRORI 0 (collegamento totale, simmetria, casse, 12 partite CPU vs CPU vittorie 7-5, round medio 15, scelta CPU max 27-42 ms); prova_regole/carte/partite/interfaccia/menu/coop/audio/impostazioni/ruoli/effetti ERRORI 0; screenshot panoramica e dettaglio guardati
- **Da provare**: playtest Nicholas/Luca sulla citta: leggibilita, tempi di contatto, numeri, FPS grafica integrata con mappa grande
- **Note/rischi**: nebbia calcolata entro raggio 18 caselle sulla citta per performance; selezione mappa nel menu principale da agganciare in futuro (ora in pausa)

### 2026-12-22 21:01 - Menu principale tavolo di guerra
- **Chi**: Nicholas + Kael
- **PR/commit**: PR #27, branch `kael/menu-tavolo-guerra`
- **Cosa e cambiato**: menu principale con immagine intera tavolo di guerra scelta da Nicholas (stile C, nessuna scritta black ops): diorama, radio, bussola, elmetto e lampada; le sei placche disegnate sono cliccabili con luce ambra e frecce+invio. Pannelli aiuto/opzioni/crediti/cooperativa in acciaio rivettato khaki/ambra sopra l'immagine. Funzioni v0.14 invariate: DeathMatch, Cooperativa Locale con finestra nomi, Cooperativa Online IN ARRIVO, FPS/grafica/audio, musica menu.
- **File/aree**: `prova-luca/interfaccia/menu.gd`, `prova-luca/interfaccia/menu-tavolo-guerra.jpg`, `prova-luca/tests/prova_menu.gd`, `prova-luca/VERSIONI.md`
- **Test**: Godot 4.8 verdi prova_menu, prova_interfaccia, prova_carte, prova_audio, prova_impostazioni; screenshot menu 1600x900 guardato.
- **Da provare**: click sulle placche, pannelli e leggibilita sul PC di Nicholas e Luca (MANUAL TEST REQUIRED).
- **Note/rischi**: le placche disegnate dicono GIOCA vs CPU e 2 GIOCATORI, le funzioni restano DeathMatch e pannello Cooperativa (Locale giocabile, Online IN ARRIVO): etichette da allineare se Nicholas vuole.

### 2026-12-22 21:13 - Cooperativa Locale (v0.14)
- **Chi**: Nicholas + Claude
- **PR/commit**: branch `claude/coop-locale`
- **Cosa e cambiato**: dal menu si apre la Cooperativa Locale. Una finestra chiede i due nomi (restano salvati), poi si gioca in due nella stessa squadra contro il computer: un soldato a testa a ruota, il computer dopo tutti e cinque. Finche non ha agito si puo cambiare soldato; dopo la prima azione quel soldato resta a chi lo ha scelto, fino a PASSA o ad azioni finite. A ogni round comincia l'altro (scelta di Claude: con cinque soldati uno ne muove 3 e l'altro 2).
- **File/aree**: nuovi `partita/partita_coop.gd` e `.tscn`, `interfaccia/nomi.gd`, `tests/prova_coop.gd`; agganci in `partita/partita.gd` (`modo`, `_testo_turno()`, `_testo_fine()`, `_colore_turno()`), `interfaccia/stile.gd`, `interfaccia/menu.gd`, `audio/musica.gd`
- **Test**: tutte le prove, compresa `prova_coop` (turni passo per passo e due partite intere), e `prova_comandi`; finestra dei nomi e partita guardate in schermata.
- **Da provare**: una partita vera in due.
- **Note/rischi**: carte, tiri e computer uguali a DeathMatch. La Cooperativa Online resta IN ARRIVO.

### 2026-12-22 21:05 - DeathMatch e la modalita principale (v0.13)
- **Chi**: Nicholas + Claude
- **PR/commit**: branch `claude/deathmatch`
- **Cosa e cambiato**: la prima voce del menu e DeathMatch (squadra contro il computer). Tolte GIOCA e 2 GIOCATORI. Si vedono Cooperativa Locale e Cooperativa Online, segnate IN ARRIVO e non premibili. Il nome si legge anche nella barra del turno e nei menu di pausa e fine partita. Regole e numeri uguali.
- **File/aree**: `interfaccia/menu.gd`, `partita/partita.gd`, `partita/partita_carte.gd`, `carte/carte.gd` (versione), `CARTE.md`, `tests/prova_menu.gd`, `tests/prova_impostazioni.gd`
- **Test**: tutte le prove di `crea_build.sh` e `prova_comandi` con click veri; menu, partita e pausa guardati in schermata.
- **Da provare**: il menu sul vostro schermo.
- **Note/rischi**: la partita in due uno contro uno sullo stesso PC non si apre piu da nessun menu, ma il codice resta (`start(false)`). Come funzionano le cooperative e la voce 8 di `SOSPESI.md`.

### 2026-12-22 20:41 - File del gioco in cartelle per area (v0.12)
- **Chi**: Luca + Claude
- **PR/commit**: PR "File del gioco in cartelle per area (v0.12)"
- **Cosa e cambiato**: `prova-luca/` e divisa in operatori, mappe, regole, carte, partita, interfaccia, effetti, audio. Ogni cartella tiene insieme codice, modelli e immagini. Le vecchie `scripts/`, `bozza_carte/`, `assets/`, `meshes/`, `shaders/`, `impostazioni/` non ci sono piu.
- **File/aree**: tutta `prova-luca/`, solo spostamenti e percorsi. `bozza_carte.tscn` ora e `partita/partita.tscn`, `prototipo.tscn` e `partita/partita_base.tscn`, `verifica_menu.gd` e `tests/prova_menu.gd`.
- **Test**: tutte le prove; build con lo stesso numero di file di prima; schermate di menu e partita.
- **Note/rischi**: un branch iniziato prima va aggiornato con l'ultimo `main` prima di continuare. Script di `strumenti/`: percorsi corretti, non rilanciati.

### 2026-12-22 20:00 - Un gioco solo, con le carte (v0.11)
- **Chi**: Luca + Claude
- **PR/commit**: PR "Un gioco solo, con le carte (v0.11)"
- **Cosa e cambiato**: GIOCA e 2 GIOCATORI aprono la partita con le carte. Tolta la voce BOZZA CARTE. COME SI GIOCA spiega carte, rifornimenti e medico; nel menu si legge la versione vera. Regole e numeri uguali a prima.
- **File/aree**: `scripts/menu.gd`, `scripts/musica.gd`, `bozza_carte/`, `verifica_menu.gd`; `BOZZA-CARTE.md` ora si chiama `CARTE.md`.
- **Test**: tutte le prove di `crea_build.sh`; menu e partita guardati in schermata.
- **Da provare**: la partita in due sullo stesso PC, aperta dal menu.
- **Note/rischi**: `partita.gd` e `prototipo.tscn` restano, le carte ci stanno sopra. La cartella si chiama ancora `bozza_carte/`: si rinomina con la voce 2 di `SOSPESI.md`.

### 2026-12-22 19:39 - Release build-20261222-1939: interfaccia v0.10 nel launcher
- **Chi**: Nicholas (ok pubblicazione 19:33) + Kael
- **PR/commit**: export da main `4573875` (PR #22 interfaccia v0.10; main poi avanzato PR #21 solo docs/preset), release `build-20261222-1939`
- **Cosa e cambiato**: interfaccia nuova nello stile delle carte nel launcher: ritratti, vita/azioni/carte in mano, barra turno, FINE TURNO pulsante, menu pausa/fine partita, FPS e grafica in tutti i menu, fix Impostazioni bozza carte.
- **Test**: Godot 4.8 verdi interfaccia/regole/partite/carte/carte_schermo/impostazioni/audio/effetti/ruoli, verifica_menu OK, smoke exit 0; pck verificato stile/ritratti/menu/bozza/audio/mp3.
- **Da provare**: leggibilita interfaccia e FPS grafica integrata (MANUAL TEST REQUIRED).

### 2026-12-22 19:34 - Main e launcher alla stessa versione, metodo di lavoro di Night Run
- **Chi**: Luca + Claude
- **PR/commit**: PR #21
- **Cosa e cambiato**: ogni caricamento su `main` che cambia il gioco esce da solo nel launcher, se le prove passano. Nuovi `AVVISI.md` e `SOSPESI.md`, `IN-CORSO.md` con i soli lavori aperti (il resto in `docs/archivio-lavori.md`), mappa delle aree in `AGENTS.md`, riepilogo a inizio sessione e controllo della sera per Claude Code. Nessuna approvazione tra Nicholas e Luca.
- **File/aree**: `.github/`, `.claude/`, documenti alla radice, `launcher/README.md`, `prova-luca/export_presets.cfg`. Il gioco non cambia.
- **Test**: prove e build con lo stesso script usato da GitHub; con una prova che fallisce si ferma.
- **Da provare**: aprire il launcher e premere AGGIORNA ORA.
- **Note/rischi**: chi unisce su `main` manda la modifica a chi gioca.

### 2026-12-22 19:32 - Interfaccia di partita nello stile delle carte (v0.10)
- **Chi**: Nicholas + Claude
- **PR/commit**: PR #22
- **Cosa e cambiato**: i cinque operatori hanno un riquadro con ritratto, vita, scudo, azioni e carte in mano, ora in basso a sinistra. Nuovi la barra del turno, FINE TURNO (pulsa quando le azioni sono finite), l'elenco dei comandi e i menu di pausa, cambio giocatore e fine partita. Corretto: nella bozza carte le Impostazioni si aprivano dietro al menu di pausa.
- **File/aree**: `prova-luca/scripts/stile.gd` (nuovo, lo stile comune), `prova-luca/assets/ritratti/`, `prova-luca/strumenti/ritratti.py`, parte grafica di `partita.gd` e `bozza_carte/partita_carte.gd`, test `prova-luca/tests/prova_interfaccia.gd`
- **Test**: Godot 4.8 verdi: interfaccia, comandi, impostazioni, effetti, audio, regole, partite, ruoli, carte, carte_schermo, verifica_menu.
- **Da provare**: se riquadri e scritte si leggono bene sul vostro schermo, FPS su grafica integrata (MANUAL TEST REQUIRED).
- **Note/rischi**: regole, numeri, audio e menu principale non toccati. Per nuovi pannelli usare `Stile.tema()`.

### 2026-12-22 19:13 - FPS e grafica in tutti i menu (v0.09)
- **Chi**: Luca + Claude
- **PR/commit**: PR #20
- **Cosa e cambiato**: il limite FPS (da 30 a 180) e le impostazioni grafiche si aprono da OPZIONI nel menu principale e dal menu di pausa, in partita e nella bozza carte. Prima erano solo nella bozza. Lo schermo intero scelto nel menu non si perde piu entrando nella bozza.
- **File/aree**: `prova-luca/impostazioni/impostazioni.gd`, `prova-luca/scripts/menu.gd`, `prova-luca/scripts/partita.gd`, `prova-luca/bozza_carte/partita_carte.gd`, test
- **Test**: Godot 4.8 headless verdi: impostazioni, carte, carte_schermo, regole, partite, effetti, audio, ruoli, verifica_menu.
- **Da provare**: OPZIONI, poi FPS E GRAFICA: scegliere un limite ed entrare in partita.
- **Note/rischi**: volume e musica non toccati. Le scelte grafiche stanno in `user://impostazioni.cfg`, lo schermo intero resta in `user://opzioni.cfg`.

### 2026-12-22 18:21 - Effetti in partita: spari, granata, fumo, drone (v0.08)
- **Chi**: Nicholas + Claude
- **PR/commit**: PR #19
- **Cosa e cambiato**: ogni ruolo spara a modo suo (Pesante raffica da 6, Assalto e Genio 3, Medico 2, Cecchino un colpo solo), con vampa, bossoli, scintille, polvere e una leggera scossa della vista. La granata vola, esplode e lascia la bruciatura; il fumogeno fa fumo vero; il drone resta sopra l'area fino a fine turno. Effetti anche su casse, rifornimenti, cure e scudi. Regole e danni invariati.
- **File/aree**: `prova-luca/scripts/effetti.gd` (nuovo), `prova-luca/shaders/fumo.gdshader`, `prova-luca/assets/effetti/`, agganci in `partita.gd`, `pedina.gd`, `camera.gd`, `bozza_carte/partita_carte.gd`, test `prova-luca/tests/prova_effetti.gd`
- **Test**: Godot 4.8 headless verdi: effetti, audio, regole, partite, ruoli, carte, carte_schermo, impostazioni, verifica_menu. FPS su grafica integrata MANUAL TEST REQUIRED.
- **Da provare**: fluidita con il fumo vicino alla camera, se la scossa della vista da fastidio, se le raffiche si leggono bene.
- **Note/rischi**: per chi lavora all'audio: gli spari per raffica ora sono da 1 a 6 (`Pedina.RAFFICA`), a distanza di 0,08-0,12 secondi; granata, fumogeno e drone suonano quando l'effetto arriva. Campioni e `audio_gioco.gd` non toccati.

### 2026-12-22 16:51 - Launcher immagine interattiva approvata da Nicholas
- **Chi**: Nicholas + Kael
- **PR/commit**: PR #17, merge `399c1c9` (screenshot approvato da Nicholas 22/12 16:59)
- **Cosa e cambiato**: via banner radio: immagine approvata intera a tutto schermo (squadra nella nebbia, citta distrutta all'alba), GIOCA e AGGIORNA ORA disegnati sono i pulsanti veri con luce calda hover e placca spenta da disabilitati; versioni/stato/note build veri nel pannello note disegnato; barra progresso vera con percentuale/MB/velocita' sopra i numeri finti disegnati. Logica check/download/installazione/offline invariata.
- **File/aree**: `launcher/scripts/launcher.gd`, `launcher/project.godot` (aspect keep), `launcher/assets/launcher-interattivo.jpg` + `.import`, `launcher/README.md`
- **Test**: verifica_launcher OK 17/17, smoke headless exit 0, screenshot demo pronto e download 1280x720; click reali/FPS/download su PC Nicholas e Luca MANUAL TEST REQUIRED
- **Da provare**: giudizio visivo Nicholas sullo screenshot, poi click GIOCA/AGGIORNA e aggiornamento vero dal nuovo zip launcher
- **Note/rischi**: zip candidato preparato fuori repo, non sovrascrive quello pubblicato finche' Nicholas non approva screenshot e merge

### 2026-12-22 18:09 - Fix audio urgente: spari in ritardo e inascoltabili
- **Chi**: Nicholas (playtest) + Kael
- **PR/commit**: PR #18, merge `6f087b4`
- **Cosa e cambiato**: causa trovata: silenzio in testa nei campioni sparo 0,5-1,35s prima del colpo. Spari ricostruiti dai sorgenti reali CC0 con attacco entro 10ms, eco magazzino corta, picchi coerenti tra ruoli; passi/radio/ambiente/UI ribassati, code tagliate, volume effetti default 0,75.
- **File/aree**: `prova-luca/assets/audio/effetti/` (34 ogg sostituiti), `prova-luca/scripts/audio_gioco.gd`, `prova-luca/tests/prova_audio.gd`, `docs/CREDITI-AUDIO.md`. NON tocca partita.gd/pedina.gd (Claude effetti visivi PR #19, integrati nel merge).
- **Test**: Godot 4.8 headless verdi dopo integrazione main: prova_audio (guardia attacco immediato), regole, partite, carte, carte_schermo, impostazioni, ruoli, effetti, verifica_menu, smoke menu/bozza/main; ascolto Nicholas MANUAL TEST REQUIRED.
- **Da provare**: spari immediati e credibili per ruolo, passi/radio/ambiente sotto.
- **Note/rischi**: restano 2 registrazioni reali kurt per 5 ruoli (pitch/EQ/eco).

### 2026-12-22 13:12 - Audio di gioco completo: spari, passi, radio, colpi
- **Chi**: Nicholas + Kael
- **PR/commit**: PR #16, merge `8f26442`
- **Cosa e cambiato**: la partita suona: spari reali differenziati per ruolo con varianti, impatti e caduta, passi sul cemento sincronizzati al movimento, radio a selezione/contatto/fine turno, dardo/cura/rianima del medico, casse/carte/granata/fumogeno/drone nella bozza, hover/click menu, ambiente magazzino notturno in loop con ducking sotto gli spari. Bus Effetti separato, volume effetti in OPZIONI, tasto M per mutarli. Via i vecchi spari/passi sintetizzati.
- **File/aree**: `prova-luca/scripts/audio_gioco.gd` (nuovo autoload), `prova-luca/assets/audio/effetti/`, agganci in partita/bozza/menu, `docs/CREDITI-AUDIO.md`, test `prova-luca/tests/prova_audio.gd`. Regole/numeri intatti.
- **Test**: Godot 4.8 headless verdi: prova_audio, regole, partite, carte, carte_schermo, impostazioni, ruoli, verifica_menu, smoke menu/bozza/prototipo; ascolto/mix/FPS MANUAL TEST REQUIRED.
- **Da provare**: volume spari/passi/radio, ambiente, carte e medico, sul PC di Nicholas e Luca.
- **Note/rischi**: spari da 2 registrazioni reali CC0 differenziate per ruolo (pitch/EQ/eco dichiarati nei crediti); granata/fumogeno/drone derivati dichiarati, da giudicare all'ascolto.

### 2026-12-22 12:24 - Pari potere Nicholas/Luca e registro MODIFICHE.md
- **Chi**: Nicholas + Kael
- **PR/commit**: questa modifica docs (branch `kael/modifiche-pari-potere`)
- **Cosa e cambiato**: Nicholas e Luca pari potere di merge in main, nessuno aspetta l'altro; nasce questo registro. Aggiornati IN-CORSO, REGOLE, AGENTS, CLAUDE, README. Nessun codice di gioco toccato.
- **File/aree**: `MODIFICHE.md`, `IN-CORSO.md`, `REGOLE.md`, `AGENTS.md`, `CLAUDE.md`, `README.md`
- **Test**: solo documenti, rilettura da GitHub dopo il merge. Nessun test Godot necessario.
- **Da provare**: niente in gioco; Luca deve far leggere la regola alle sue AI.
- **Note/rischi**: voci sotto retroattive e sintetiche, ricostruite da IN-CORSO e cronologia main.

### 2026-12-22 - Bozza carte v0.07: carte illustrate, mano per operatore
- **Chi**: Nicholas + Claude
- **PR/commit**: PR #14, merge `bf84b7b`
- **Cosa e cambiato**: bozza carte con mano per operatore, casse di rifornimento ogni 5 round, fumogeno del Genio, carte illustrate con nuovo layout.
- **File/aree**: `prova-luca/bozza_carte/`, `prova-luca/assets/carte/`, `prova-luca/BOZZA-CARTE.md`, test carte
- **Test**: da IN-CORSO, lavoro dichiarato fatto; FPS grafica integrata MANUAL TEST REQUIRED.
- **Da provare**: playtest bozza carte, numeri da confermare con Luca.
- **Note/rischi**: numeri proposti e approvati da Nicholas, da confermare con Luca.

### 2026-12-22 - Menu Prova Luca: pulsante ESCI visibile (v0.06)
- **Chi**: Nicholas + Claude
- **PR/commit**: PR #13, merge `8c0a494`
- **Cosa e cambiato**: ESCI non e piu tagliato in fondo al menu; nessuna voce o comando cambia.
- **File/aree**: `prova-luca/scripts/menu.gd`, `prova-luca/verifica_menu.gd`
- **Test**: controllo menu aggiornato in repo.
- **Da provare**: menu sul PC di Nicholas/Luca.
- **Note/rischi**: nessuna nota particolare.

### 2026-12-22 - Operatori animati (v0.05)
- **Chi**: Nicholas + Claude
- **PR/commit**: PR #12, merge `2f81874`
- **Cosa e cambiato**: animazioni operatori: camminata, mira e sparo, colpito, caduta.
- **File/aree**: `prova-luca/scripts/pedina.gd`, `prova-luca/scripts/scheletro.gd`, modelli operatori, shader
- **Test**: da IN-CORSO, lavoro dichiarato fatto; FPS grafica integrata MANUAL TEST REQUIRED.
- **Da provare**: resa animazioni e fluidita sui PC di Nicholas e Luca.
- **Note/rischi**: nessun asset esterno.

### 2026-12-22 - Bozza carte integrata nel menu + release build-20261222-0703
- **Chi**: Nicholas + Kael (bozza originale Luca/Claude, PR #7)
- **PR/commit**: PR #11, merge `37f620c`; release `build-20261222-0703`
- **Cosa e cambiato**: bozza carte raggiungibile dal menu (voce BOZZA CARTE): mazzo di squadra, 10 casse, medico con dardi curativi e rianimazione, partite a 30 round. Vecchia icona desktop `avvio/` esclusa, superata dal launcher.
- **File/aree**: `prova-luca/bozza_carte/`, `prova-luca/impostazioni/`, voce menu in `prova-luca/scripts/menu.gd`, test carte/impostazioni
- **Test**: regole, partite, carte (40 CPU vs CPU), carte a schermo, impostazioni, verifica menu: tutti verdi.
- **Da provare**: playtest carte Nicholas/Luca, numeri da decidere insieme.
- **Note/rischi**: impostazioni grafiche restano nella bozza, da unificare col menu in seguito.

### 2026-12-22 - Launcher radio autoaggiornante + prima release build-20261222-0147
- **Chi**: Nicholas + Kael
- **PR/commit**: PR #10, merge `4fc8ea5`; release `build-20261222-0147`
- **Cosa e cambiato**: launcher Windows premium radio militare: scarica il gioco da GitHub Releases e si aggiorna da solo, niente zip a mano per Nicholas e Luca.
- **File/aree**: `launcher/` (nuova cartella, nessun file di gioco toccato)
- **Test**: verifica launcher verde; download/avvio reali sui PC MANUAL TEST REQUIRED.
- **Da provare**: primo avvio, download e fluidita sui PC di Nicholas e Luca.
- **Note/rischi**: pubblicazione release con ok del referente, registrata qui.

### 2026-12-22 - Menu principale Steam-grade + musica di Nicholas
- **Chi**: Nicholas + Kael
- **PR/commit**: PR #8, merge `1beda75`; mp3 caricato in repo commit `c829e63`
- **Cosa e cambiato**: menu principale con GIOCA vs CPU, 2 giocatori, come si gioca, opzioni, crediti; canzone "Before the First Shell Falls" di Nicholas in sottofondo, bassa in partita, in loop.
- **File/aree**: `prova-luca/menu.tscn`, `prova-luca/scripts/menu.gd`, `prova-luca/scripts/musica.gd`, `prova-luca/assets/audio/`
- **Test**: verifica menu OK, test regole/partite verdi; ascolto e FPS MANUAL TEST REQUIRED.
- **Da provare**: volume/atmosfera musica e fluidita.
- **Note/rischi**: nessuna nota particolare.

### 2026-12-21 - Operatori riconoscibili per ruolo
- **Chi**: Nicholas + Claude
- **PR/commit**: PR #9 (dettagli in IN-CORSO)
- **Cosa e cambiato**: operatori distinguibili per ruolo e prestazioni migliorate nella Prova Luca.
- **File/aree**: `prova-luca/scripts/pedina.gd`, `prova-luca/meshes/`, strumenti ruoli
- **Test**: da IN-CORSO, lavoro dichiarato fatto; FPS grafica integrata MANUAL TEST REQUIRED.
- **Da provare**: leggibilita ruoli in partita.
- **Note/rischi**: nessun asset esterno.

### 2026-12-21 - Base di Luca in main: mappa magazzino/uffici 24x18
- **Chi**: Luca + Claude, ok Nicholas
- **PR/commit**: PR #6, merge `fa97f6c`
- **Cosa e cambiato**: il prototipo di Luca diventa la base del gioco: diorama notturno piazzale/magazzino/uffici 24x18, turni a squadra, sparo a percentuale, nebbia di guerra, CPU.
- **File/aree**: `prova-luca/` (progetto di lavoro)
- **Test**: partite CPU vs CPU e scene verificate senza errori; grafica integrata MANUAL TEST REQUIRED.
- **Da provare**: fluidita e bilanciamento (vantaggio rosso noto nei test).
- **Note/rischi**: la Prova Nico resta in repo invariata, non e la base.

