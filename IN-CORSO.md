# IN-CORSO - WAR OR DEATH

Registro di coordinamento: chi lavora su cosa, in questo momento. **Nessuno pesta i piedi a nessuno** (regola di Nicholas, 21/12/2026).

## Protocollo obbligatorio per TUTTI (Nicholas, Luca e ogni AI)

1. **Pull di main** e leggi questo file + `REGOLE.md` prima di toccare qualsiasi cosa.
2. **Prenota prima di lavorare**: aggiungi la tua riga nella tabella qui sotto (chi sei, area/file esatti, branch) e pushala su main da sola, prima di modificare codice. Se l'area o un file e gia prenotato da un altro, **fermati**: scegli un'altra area o chiedi a Nicholas. Non si lavora mai sullo stesso file nello stesso momento, nemmeno su branch diversi: il branch e una rete di sicurezza, non un permesso di sovrapporsi.
3. **Lavora sul tuo branch** `nome/area` (es. `kael/movimento`, `claude/architettura`, `luca/mappa-magazzino`, `nicholas/design`). Codice mai diretto su main: main resta sempre avviabile e giocabile.
4. **Merge solo dopo verifica**: aggiorna il branch con l'ultimo main, smoke test in Godot, apri PR. Si mergia in main solo dopo verifica e ok di Nicholas; nel merge aggiorna la tua riga qui sotto a "Fatto". Nicholas e Luca lavorano in sincronia: le decisioni prese fuori dalla repo si registrano qui sotto in "Decisioni prese", cosi nessuna AI lavora su informazioni vecchie.
5. **Se trovi conflitti o main si e mosso**: fermati e segnalalo, non sovrascrivere il lavoro altrui. Nei conflitti su questo file si tengono le righe di entrambi.
6. **A lavoro finito o abbandonato**: aggiorna la tua riga (Fatto/Pausa), non lasciare prenotazioni fantasma e non prendere in silenzio l'area di un altro.

| Chi | Area / file | Branch | Stato | Note |
|---|---|---|---|---|
| Kael | Seed repo: scheletro Godot + documenti di partenza | main (seed) | Fatto 21/12/2026 | Griglia/coperture/5v5 segnaposto, nessun gameplay a turni ancora |
| Kael | Regole coordinamento IN-CORSO/branch (IN-CORSO.md, REGOLE.md, AGENTS.md, CLAUDE.md) | main (docs) | Fatto 21/12/2026 | Protocollo anti-pestaggio su richiesta di Nicholas |
| Claude | Architettura prima fetta a turni (solo docs/proposta-architettura.md) | claude/confident-lamport-dcprd3 | Fatto 21/12/2026 | Nessun codice di gioco |
| Claude | Regole prima fetta, passo 1 (nuovi file in scripts/rules/ e tests/; nessun file esistente) | claude/regole | Fatto 21/12/2026 | Mergiato in main con PR #2 (merge ba53a2f) su ok di Nicholas, verificato da Kael 16/16 test. Solo logica e test headless; vista/HUD passo 2 |
| Claude | Vista e comandi prima fetta, passo 2 | claude/vista | Pausa 21/12/2026 | Prenotazione superata: Nicholas ha assegnato la vista a Kael (vedi Decisioni). Claude fermo su quest'area |
| Kael | Correzione numerazione REGOLE.md (segnalata da Claude) | main (docs) | Fatto 21/12/2026 | Rinumerazione 1-8, nessun cambio di contenuto |
| Kael | Registrazione specialita approvate (docs/design.md, IN-CORSO.md) | main (docs) | Fatto 21/12/2026 | Decisione Nicholas: 5 base + pistola curativa del medico |
| Kael | Vista e HUD prima fetta, passo 2 (scripts/main.gd, scenes/main.tscn, project.godot; nuovi: scripts/view/board_view.gd, scripts/view/unit_view.gd, scripts/view/hud.gd, scripts/view/cpu_player.gd, tests/test_view.gd) | kael/vista-hud | Fatto 21/12/2026 | Mergiato in main con PR #3 (merge 295f4c3) su ok di Nicholas; vs CPU + 2P stesso PC, nebbia, HUD. Playtest PC MANUAL TEST REQUIRED |
| Kael | Raccolta pezzi da claude/vista nella vista ufficiale (scripts/main.gd, scripts/view/board_view.gd, scripts/view/unit_view.gd, tests/test_view.gd; nuovi: scripts/view/mesh_kit.gd, scripts/view/overlay.gd, scripts/view/camera_rig.gd, scripts/view/floor.gdshader) | kael/raccolta-vista-claude | Fatto 21/12/2026 | Mergiato in main con PR #4 (merge a029752) su ok di Nicholas; pezzi Claude integrati con crediti. Playtest PC MANUAL TEST REQUIRED |
| Claude | Grafica stile diorama: kit modelli, texture e materiali fatti da noi (solo file NUOVI: assets/diorama/, tools/diorama/, scripts/art/, scenes/diorama_preview.tscn) | claude/diorama | Pausa 21/12/2026 | Richiesta di Nicholas. Scena di anteprima separata; NON tocca main.gd ne scripts/view/ (Kael). Aggancio alla vista da concordare dopo. Nessun asset esterno. PR #5 aperta come materiale: NON mergiare, la base ora e la Prova Luca |
| Claude (Luca) | Prova Luca, progetto di lavoro (solo cartella nuova prova-luca/, piu tabella bozze in README.md) | claude/amazing-edison-mypmc6 | Fatto 21/12/2026 | **Progetto di lavoro** per decisione di Luca. Avviata e testata sul PC di Luca (RTX 3080), approvata da Luca. Grafica integrata MANUAL TEST REQUIRED. Mergiato in main con PR #6 (merge fa97f6c) su ok di Nicholas |
| Claude | Prova Luca, grafica: operatori riconoscibili per ruolo e prestazioni (prova-luca/scripts/pedina.gd, prova-luca/strumenti/ (man.py, bin2res.gd, nuovo ruoli.py), modelli in prova-luca/meshes/, prova-luca/LEGGIMI.md, solo le luci `_lights()` in prova-luca/scripts/mappa.gd; test nuovi in prova-luca/tests/) | claude/prova-ruoli | Fatto 21/12/2026 | Ok di Nicholas ("Mergia PR 6 e parti"). NON tocca regole, numeri, mappa, partita.gd, cpu.gd. Nessun asset esterno. In main via PR su ok di Nicholas ("Apri PR e mergia"). FPS su grafica integrata MANUAL TEST REQUIRED |
| Claude | Prova Luca, animazioni degli operatori: camminata, mira e sparo, colpito, caduta (prova-luca/scripts/pedina.gd, nuovo prova-luca/scripts/scheletro.gd, prova-luca/strumenti/, modelli operatori in prova-luca/meshes/, prova-luca/shaders/uber.gdshader, sezione ruoli di prova-luca/LEGGIMI.md, prova-luca/tests/prova_ruoli.gd) | claude/prova-animazioni | In corso 22/12/2026 | Ok di Nicholas ("Parti con le animazioni"). NON tocca partita.gd, project.godot, menu (Kael), bozza carte (Luca), regole. Nessun asset esterno |

| Kael | Menu principale + musica di sottofondo Prova Luca (nuovi: prova-luca/menu.tscn, prova-luca/scripts/menu.gd, prova-luca/scripts/musica.gd, prova-luca/assets/audio/Before_the_First_Shell_Falls.mp3, prova-luca/verifica_menu.gd; aggancio minimo: prova-luca/project.godot, prova-luca/scripts/partita.gd) | kael/menu-musica | Fatto 22/12/2026 | Mergiato in main con PR #8 (merge 1beda75) su ok di Nicholas; menu Steam-grade + musica loop/duck/volume salvato. ATTENZIONE: mp3 binario fuori dal connettore, da caricare a mano in prova-luca/assets/audio/Before_the_First_Shell_Falls.mp3 (codice tollera assenza, menu muto finche non arriva). Audio/FPS MANUAL TEST REQUIRED |

| Kael | Launcher Windows autoaggiornante premium (solo cartella nuova launcher/: progetto Godot, docs rilascio GitHub Releases; NON tocca file di gioco) | kael/launcher | Fatto 22/12/2026 | Mergiato in main con PR #10 (merge 4fc8ea5) su ok di Nicholas. Canale aggiornamenti: GitHub Releases (tag build-YYYYMMDD-HHMM, asset WarOrDeath-windows.zip + versione.json, processo in launcher/README.md; pubblicazione release solo con ok Nicholas). Launcher radio militare: sfondo A squadra nella nebbia, palette oliva/kaki/gunmetal/ambra, banner radio da campo, font Black Ops One + Share Tech Mono (OFL). Prima release build-20261222-0147 esportata da main 547c2e7. Avvio/download su PC Nicholas e Luca MANUAL TEST REQUIRED |

| Kael | Integrazione PR #7 bozza carte con aggiustamenti approvati (prova-luca/bozza_carte/, prova-luca/bozza_carte.tscn, prova-luca/impostazioni/, prova-luca/tests/prova_carte*.gd, prova-luca/tests/prova_impostazioni.gd, prova-luca/BOZZA-CARTE.md, prova-luca/VERSIONI.md, prova-luca/LEGGIMI.md, voce BOZZA CARTE in prova-luca/scripts/menu.gd + prova-luca/verifica_menu.gd; NON tocca pedina.gd/scheletro.gd/meshes/uber.gdshader di Claude animazioni; avvio/ escluso, superato dal launcher) | kael/bozza-carte | In corso 22/12/2026 | Ok Nicholas 22/12 06:55: sistema aggiustamenti, mergia PR #7 e pubblica build nuova nel launcher. Numeri carte invariati: decidono Nicholas e Luca dopo playtest |

## Decisioni prese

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

- 22/12/2026 Nicholas: integrare la bozza carte PR #7 con aggiustamenti (voce BOZZA CARTE nel menu, via avvio/ superato dal launcher, impostazioni restano nella bozza), mergiare e pubblicare build nuova nel launcher. Numeri/regole carte invariati finche Nicholas e Luca non li decidono dopo playtest.

## Da decidere insieme

- Bilanciamento abilita: gittata/vita/limiti della pistola curativa del medico e numeri delle altre abilita.
- Potenziamenti / carte / oggetti trovabili: se e come.
- Coop: due umani stessa squadra contro CPU, o altro.
- Prima mappa vera: dimensioni, magazzino, uffici, porte.
