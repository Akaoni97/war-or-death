# IN-CORSO - WAR OR DEATH

Registro di coordinamento: chi lavora su cosa, in questo momento. **Nessuno pesta i piedi a nessuno** (regola di Nicholas, 21/12/2026).

## Come si usa (metodo Night Run, Luca 22/12/2026)

- **Quando cominci**: scarica l'ultimo `main`, leggi questa tabella e aggiungi la tua riga (chi, area e file esatti, branch), caricata su `main` da sola e prima di toccare codice.
- **Se un file che ti serve e occupato**: non toccarlo, nemmeno su un altro branch. Scegli un'altra area, oppure scrivi in `AVVISI.md` cosa ti serve.
- **Quando finisci**: togli la tua riga. Quello che hai fatto si scrive in `MODIFICHE.md`, non qui.
- Nei conflitti su questo file si tengono le righe di entrambi.

Lavori chiusi prima del 22/12/2026: `docs/archivio-lavori.md`.

| Chi | Area / file | Branch | Stato | Note |
|---|---|---|---|---|
| Morpheus (per Luca) | **Incursione giocabile + mana DeathMatch** (menu GIOCA pubblicato 25/12): mappa due stanze crude e porta da sfondare, quattro operatori, fumogeno/granate a tutti; mana di squadra DeathMatch a carica lenta (+2 a round contro +3 zombie, costi invariati). Nuovo `prova-luca/mappe/mappa_incursione.gd`, nuovo `prova-luca/tests/prova_incursione.gd` | `morpheus/gioca-incursione` | in attesa | Bloccato dai file partita prenotati da Claude di Luca (`partita/partita_carte.gd`, `online/rete.gd`, `carte/carte.gd` per il numero di versione): non toccati finche la sua prenotazione e aperta. Regola online decisa da Luca 25/12 per cooperativa e sopravvivenza: due operatori a giocatore, il bot lo sceglie chi hosta |
| Claude di Luca | **Dagli zombie al DeathMatch** (richiesta di Luca): vetrine da sfondare, ferri da mischia, pallini del pompa, torretta e adrenalina. `prova-luca/carte/{tavola_carte,tavola_zombie,finestre,arsenale,carte,cpu_carte,cpu_punti}.gd`, nuovi `carte/{battaglia_vetri,cpu_vetri}.gd` e `partita/partita_vetri.gd`, `mappe/{board,mappa_supermercato,mappa_supermercato_zombie}.gd`, `effetti/finestre_vista.gd`, `partita/{partita_carte,partita_coop}.gd` e `partita.tscn` (agganci), `online/rete.gd` (numero di protocollo), `tests/prova_vetri*.gd` | `claude/charming-dirac-g4dx0m` | in corso | File zombie di Nicholas non toccati |
| Claude di Nicholas | **Zombie rifatti e tre tipi nuovi**, richiesta di Nicholas: più leggibili, più dettagliati, facce diverse, e in più Carrellista, Finto morto e Bruciato. `strumenti/{zombie,morti,icone_morti}.py`, `operatori/modelli/zombie_*`, `operatori/{pedina_zombie,pedina_morto,scheletro_cane}.gd`, `carte/{zombie,unita_zombie,bestiario,battaglia_orda,cpu_orda}.gd`, `partita/partita_orda.gd`, `effetti/orda_vista.gd`, `interfaccia/{icone_morti,avviso_morti}.gd` e `interfaccia/icone_morti/`, `strumenti/{sdf,corpo_morto,cane_morto,carne_texture,suoni_morti}.py`, `strumenti/bin2res.gd`, `operatori/morto.gdshader`, `operatori/texture/{carne,rilievo}.png`, `effetti/versi_morti.gd`, `carte/ondate.gd` (chi c'è in ogni orda), poche righe in `carte/{battaglia_ondate,cpu_ondate,cpu_superstite,battaglia_mana}.gd`, `operatori/corpo.gd`, `effetti/fiamma.gdshader` e nuovo `operatori/pedina_razza.gd`, `partita/{partita_zombie,partita_ondate,cronaca}.gd` e `partita/partita_zombie.tscn`, nuovi `carte/{battaglia_razze,cpu_razze}.gd`, `partita/partita_razze.gd`, `effetti/razze_vista.gd`, `tests/prova_razze*.gd`; `tests/prova_orda*.gd` e le altre prove degli zombie, `MORTI.md`, `audio/effetti/morti_*`; per il Bruciato anche il fuoco a terra: `effetti/terreno.gd`, nuovi `effetti/{fuoco,brace,corsia}.gdshader`, poche righe in `effetti/sangue.gd`, `operatori/pedina.gd`, `partita/partita_elementi.gd` (oggetti che bruciano) e poche righe in `partita/partita.gd` (le scritte che salgono non si coprono più; chi si rimette pari online lo fa una volta sola) con `tests/prova_online_due.gd` | `claude/armi` | in corso | I file del mana non li tocco |
| Claude di Luca (chat Estrazione) | **Estrazione, prima versione in singolo** (richiesta di Luca): quinta modalita nel menu GIOCA, operatori senza skill, armadio personale, chiave e quattro uscite, nemici appostati. Tutto in file nuovi: `prova-luca/carte/{estrazione,armadio,unita_estrazione,battaglia_estrazione,cpu_estrazione}.gd`, `partita/partita_estrazione.{gd,tscn}`, `interfaccia/preparazione_estrazione.gd`, `effetti/estrazione_vista.gd`, `mappe/mappa_estrazione.gd`, `tests/prova_estrazione*.gd`. Agganci di poche righe: `interfaccia/{menu,finestre_tematiche}.gd`, `audio/musica.gd`, `partita/partita.gd` (due righe: nomi e limite di round), `tests/prova_menu.gd` | `claude/estrazione` | in corso | Non tocco i file prenotati qui sopra: `partita_carte.gd`, `carte.gd`, `rete.gd` e i file di Incursione restano a chi li ha |
| Claude di Luca (direzione artistica) | **Ritocchi grafici** (richiesta di Luca: controllo dei lavori e piccoli miglioramenti): scritte delle placche e della barra in alto, zero del mana, sfondo intorno alle mappe, tessere delle modalita. `prova-luca/interfaccia/{stile,barra_mana}.gd`, una riga di `partita/partita.gd` (la scritta TUO TURNO in `_draw_title`), `mappe/mappa.gd` (una riga), nuovi `effetti/sfondo_tavolo.gd` e `interfaccia/tessera_modalita.gd` | `claude/amazing-edison-mypmc6` | in corso | `interfaccia/menu.gd` non lo tocco finche lo tiene Estrazione |

## Decisioni prese

- 25/12/2026 Nicholas (in chat a Claude), **chi comincia**: Supermercato e Ospedale si pareggiano. Il primo turno è corto per tutte e due le squadre, una sola azione a soldato. I numeri per arrivarci li mette Claude, in prova (voce 37 di `SOSPESI.md`).

- 25/12/2026 Nicholas (in chat a Claude), **armi e casse**: due cose nuove a vittoria va bene. Le armi sbloccate si possono trovare anche nelle casse durante la partita. Il contenitore da aprire non è più la cassa di legno, che resta sulle mappe solo come riparo.

- 25/12/2026 Nicholas (in chat a Claude), **roster di armi senza problemi di licenza**: tante armi diverse, pistole e mitra compresi. Nomi inventati e forme nostre, nessun marchio e nessuna copia di un'arma vera, suoni solo con licenza libera. Vale anche per le armi che si aggiungeranno.

- 25/12/2026 Nicholas (in chat a Claude), **bombole d'ossigeno dell'Ospedale**: restano arredo, non esplodono come i barili.

- 24/12/2026 Nicholas (in chat a Claude), **voci italiane create per il gioco**: da uomo, professionali, da militari, il meno robotiche possibile ("Prova un po' a crearle tu"). Il "niente voci finte" del 22/12 non vale piu per le sole voci italiane. Gli spari restano registrazioni vere e nessuna persona vera si copia.

- 24/12/2026 Nicholas: **ogni mappa la sua canzone** — Favela «Siege of the Hilltop», Uffici «Unattended Terminal», Supermercato «Lights Off at Aisle Nine»; menu «Before the Iron Gates» fino a inizio partita. Magazzino resta «Before the First Shell Falls»; Trincee senza canzone propria finche Nicholas non la assegna, fallback Magazzino dichiarato.

- 24/12/2026 Nicholas: **online insieme e contro** — Cooperativa Online contro CPU e DeathMatch Online Nicholas/Luca, stanza con codice.

- 24/12/2026 Nicholas: **canzone menu principale Before the Iron Gates**, dal menu fino a inizio partita, in loop con dissolvenza all avvio partita e ritorno al menu.

- 23/12/2026 Nicholas: **strato ambientale vivo** — pioggia su tetto/lamiere Magazzino e asfalto Citta/Cittadina, tuoni lontani rari, gocce, raffiche, corvi, sirena lontanissima rara, guerra/artiglieria lontane molto basse, scricchiolii, neon; campioni reali CC0, volumi bassi, ducking.

- 23/12/2026 Nicholas (in chat a Claude), **cadute**: piu ragdoll, secondo il colpo e l'arma ("ogni arma deve avere anche il modo di uccidere diverso, anche come lo sente il soldato"). Pozze di varie dimensioni, sangue che sgorga.

- 23/12/2026 Nicholas (in chat a Claude), **sangue**: livello "deciso" (non esagerato), ma fatto meglio nelle direzioni, nelle macchie e nelle gocce. Schizzi secondo lo sparo, pozze sotto chi cade, gocce di chi e ferito, impronte.

- 23/12/2026 Nicholas: **menu radio rifinitura** — via il contorno arancione storto sulla placca selezionata, luce calda sotto/sotto-pulsante che si accende; animazioni radio con gracchio ogni tanto; canzone del menu principale la passa lui (musica non cambiata finche non arriva).

- 23/12/2026 Nicholas: **menu radio militare B esattamente come foto approvata**, radio intera nel menu sopra Magazzino 3D vivo e placche DeathMatch/Cooperativa/Come si gioca/Opzioni/Crediti/Esci selezionabili, fatto bene.

- 23/12/2026 Nicholas: **il Magazzino e lo standard visivo per tutte le altre mappe** ("la mappa magazzino deve essere di standard visivamente per tutte le altre mappe! La mappa magazzino sara il riferimento visivo per le altre mappe!"). Registrata come regola 13 in `REGOLE.md` e sezione "Standard visivo Magazzino" in `docs/design.md`; audit e pass Citta/Cittadina di Kael su `kael/standard-magazzino`.

- 22/12/2026 Nicholas (in chat a Claude), **Cooperativa Locale**: due giocatori nella stessa squadra contro il computer, stesso PC. Si gioca a ruota, un soldato a testa (io uno, lui un altro, poi io un altro); il computer gioca dopo tutti e cinque. Prima di iniziare una finestra chiede i nomi dei due giocatori.
- 22/12/2026 Nicholas (in chat a Claude): **DeathMatch e la modalita principale**. Le voci GIOCA e 2 GIOCATORI si tolgono; entrano **Cooperativa Locale** e **Cooperativa Online**. Come funzionano le due cooperative e ancora da decidere (voce 8 di `SOSPESI.md`).
- 22/12/2026 Nicholas (in chat a Claude): **si tiene il gioco con le carte e la modalita si chiama "DeathMatch"** (scritto cosi). D'accordo quindi con la scelta di Luca della v0.11. Il nome entra nel menu e in partita appena si libera `prova-luca/`.
- 22/12/2026 Nicholas: PR #5 (kit diorama) chiusa senza unirla; il branch `claude/diorama` resta.
- 22/12/2026 Luca: **il gioco e quello con le carte** ("Teniamo le carte"). La partita da 15 round senza carte esce dal menu; il suo codice resta come base di quella con le carte.
- 22/12/2026 Nicholas (in chat a Claude, "Confermo"): d'accordo con il metodo di Luca, ogni modifica del gioco caricata su `main` esce da sola nel launcher se le prove passano. Supera la sua regola precedente dell'ok a ogni pubblicazione, solo per il launcher: Steam, itch, social e altri link restano con ok esplicito.
- 22/12/2026 Luca: **metodo di lavoro di Night Run anche qui**. Lui e Nicholas lavorano sulla stessa versione: ogni caricamento su `main` che cambia il gioco esce da solo nel launcher, se le prove passano. Nessuna approvazione: quello che non piace si cambia dopo. Riferisce che Nicholas e d'accordo.
- 22/12/2026 Luca: riferisce il benestare di Nicholas a mettere in main le sue idee senza aspettare; poi si modificano insieme.
- 22/12/2026 Nicholas: immagine launcher interattiva approvata («Ok mi piace» 15:31, «Monta l'immagine interattiva» 16:51): squadra nella nebbia citta distrutta all'alba, immagine intera a tutto schermo senza ritagli, zone cliccabili invisibili su GIOCA e AGGIORNA ORA disegnati, testi veri e barra progresso vera sopra i numeri finti disegnati.

- 21/12/2026 Luca: impostazioni con limite FPS da 30 a 180 e grafica di base. **Per Kael**: il pannello e pronto e autonomo (`prova-luca/impostazioni/impostazioni.gd`), nel menu principale basta aggiungere `Impostazioni.new()` e chiamare `apri()`. Per ora si apre dalla bozza carte.
- 21/12/2026 Luca: le versioni di Prova Luca si numerano v0.01, v0.02 e a seguire. Elenco in `prova-luca/VERSIONI.md`: chi consegna una modifica aggiunge la sua voce.
- 21/12/2026 Nicholas: gioco a turni stile Demeo, guerra a squadre 1v1 (CPU / 2 giocatori / coop), 5 operatori con specialita, mappa con angoli ciechi e strutture (magazzino, uffici), Godot, Steam in futuro, repo per lavorare con Luca.
- 21/12/2026 Nicholas: repo **pubblica** (privata dava 404 alle AI della squadra). Lettura libera per tutti, scrittura solo collaboratori invitati.
- 21/12/2026 Nicholas: **5 specialita approvate** - Assalto (Irrruzione), Medico (cura/rianima + **pistola curativa** che spara ai compagni per restituire vita), Pesante corazzato (Copertura mobile/Overwatch), Cecchino/Ricognitore (Marca), Genio/Sabotatore (mine/barricate/fumogeni). Dettaglio in docs/design.md.
- 21/12/2026 Nicholas (risposte in chat a Claude), regole della prima fetta: turni a squadra intera; sparo a percentuale; muri sottili sul bordo delle celle; nebbia di guerra; 2 azioni per operatore a round con un solo tiro; vita 4, danno 2, 1 in copertura; vittoria per eliminazione, oppure dopo 15 round a chi ha piu vita totale. Movimento per azione: medico 4, leggero 3, pesante 2. Gittata: leggero 3, pesante 4, cecchino 5.
- 21/12/2026 Nicholas: la vista/HUD del passo 2 la costruisce Kael ("La vista la costruisci tu, Kael"), superando la prenotazione precedente di Claude sulla stessa area.
- 21/12/2026 ok in chat alla proposta di architettura (docs/proposta-architettura.md): gittata medico 3; movimento cecchino 3; quinto operatore con movimento 3 e gittata 3 ("leggero" = Assalto, quinto = Genio, secondo le 5 specialita approvate); probabilita di colpire 75% fissa, la copertura riduce solo il danno. Nella prima fetta nessuna abilita speciale.

- 21/12/2026: branch claude/vista (bfd0c34) = seconda versione vista di Claude, 2 giocatori senza CPU. SOLO materiale da cui prendere pezzi, NON mergiare (conflitto con kael/vista-hud, gia in main via PR #3). Pezzi utili: floor.gdshader, mesh_kit.gd, overlay.gd, camera_rig.gd, confronto schermo/regole in tests/test_view.gd.
- 21/12/2026 Luca (in chat a Claude): **si lavora sulla Prova Luca** (`prova-luca/`, mappa 24x18), base del progetto da qui in avanti. La Prova Nico resta nella repo invariata. Ok di Nicholas il 21/12/2026 in chat: PR #6 mergiata, si lavora su questa base e con questo stile.
- 21/12/2026 Nicholas: canzone «Before the First Shell Falls» (creata da lui con Gemini Pro a pagamento) come sottofondo di gioco menu/partita + menu principale degno di Steam, sopra la base Prova Luca. Kael costruisce su kael/menu-musica.
- 22/12/2026 Nicholas: vuole un'applicazione sul computer che si autoaggiorna, launcher da gioco premium (niente zip scaricati a mano per lui e Luca). Canale: GitHub Releases, launcher controlla/scarica/lancia.
- 21/12/2026 Luca (in chat a Claude): sulle idee di gioco decidono Nicholas e Luca, le AI propongono; sulla grafica mano libera alle AI (regola 9 in REGOLE.md). Abilita dei 5 operatori rimandate: nessuno le costruisce finche non le decidono loro.
- 21/12/2026 **BOZZA, per Nicholas**: Luca dice di provare la nuova meccanica (carte da cercare nelle casse, medico con dardi e rianimazione, vita diversa per ruolo, scudo, 30 round al posto di 15) e di cambiare quello che ti va. Grafica delle carte lasciata a Nicholas. Tutto in `prova-luca/CARTE.md`; le regole attuali restano valide finche non decidete insieme.

- 22/12/2026 Nicholas: integrare la bozza carte PR #7 con aggiustamenti (voce BOZZA CARTE nel menu, via avvio/ superato dal launcher, impostazioni restano nella bozza), mergiare e pubblicare build nuova nel launcher. Numeri/regole carte invariati finche Nicholas e Luca non li decidono dopo playtest.
- 22/12/2026 Nicholas (in chat a Claude), risposte alle domande della bozza carte, **da confermare con Luca**, costruite nella bozza carte v0.07 (numeri in prova-luca/CARTE.md): le casse svuotate restano vuote; gli piacerebbe che dopo un po' ne arrivassero altre con armi o equipaggiamento (modo e tempi da definire); una mano di carte per ogni operatore, non di squadra; il fumogeno resta a tutti e quello del Genio ha un effetto in piu o dura di piu (quale, da definire).

- 22/12/2026 Nicholas: **pari potere di merge in main tra Nicholas e Luca, uguale a uguale, nessuno deve aspettare nessuno** (si sentono sempre e si aggiornano tra loro). Le AI di Luca non chiedono check/ok a Nicholas prima di buttare in main e le AI di Nicholas non chiedono check/ok a Luca: basta l'ok del proprio referente, dopo verifica/test e rispetto delle prenotazioni IN-CORSO. Nasce `MODIFICHE.md`: registro condiviso dove ogni merge scrive cosa e cambiato e dove tutti leggono le modifiche degli altri prima di lavorare.
