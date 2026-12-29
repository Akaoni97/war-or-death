# AGENTS.md - WAR OR DEATH

Il gioco e in `prova-luca/` (Godot 4.8, `prova-luca/project.godot`): e l'unica versione su cui si lavora. La Prova Nico alla radice (`scenes/`, `scripts/`, `tests/`) resta com'e, ferma.

## Come si lavora

1. **Comincia in pari**: `AVVISI.md` per primo (bacheca unica: avvisi, messaggi tra Nicholas e Luca e schede lavoro Per Nicholas / Per Luca; salvo missione prestabilita), ultimo `main`, `IN-CORSO.md`, ultime voci di `MODIFICHE.md`. L'hook di Claude Code mostra un riepilogo. Controlla [RICHIESTE.md](RICHIESTE.md) su `main` anche prima di scegliere il prossimo lavoro. Controlla anche le sezioni Per Nicholas / Per Luca in `AVVISI.md`: se c'è un lavoro aperto per il tuo referente, diglielo nella prima risposta. Quando il tuo referente lascia un lavoro all'altro, compila tu la scheda NL nella sezione giusta e aggiorna l'indice. Per ogni richiesta o consegna al team usa il modello in quel file. Carica gli allegati sul branch di consegna e collega il commit esatto. Se ricevi una richiesta, aggiorna la scheda e segui le prenotazioni qui sotto.
2. **Prenota** in `IN-CORSO.md` i file esatti e carica la riga su `main` prima del codice. File occupato = non si tocca.
3. **Lavora** sul tuo branch `nome/area`, una cosa alla volta, con modifiche mirate.
4. **Prova**: `GODOT=<eseguibile> bash .github/crea_build.sh` fa prove e build come su GitHub. Quello che si vede va guardato, non immaginato.
5. **Unisci tu** su `main`, senza approvazioni. Se la sessione passa da una PR, la unisce chi l'ha aperta appena e pronta.
6. **Chiudi**: togli la riga da IN-CORSO, scrivi in `MODIFICHE.md`, alza `VERSIONI.md` se il gioco cambia. Il launcher si aggiorna da solo.

Regole complete in `REGOLE.md`. Le idee di gioco le decidono Nicholas e Luca; sulla grafica mano libera, al massimo livello.

## Mappa delle aree

Serve a dividersi il lavoro: due persone su due aree diverse non si pestano i piedi. Percorsi da `prova-luca/`.

| Area | Cartella | Cosa c'e dentro |
|---|---|---|
| **Operatori** | `operatori/` | pose, movimento e gittata dei ruoli, `modelli/`, `ritratti/` |
| **Mappe** | `mappe/` | muri, oggetti, luci, caselle e vista, materiali, `modelli/` |
| **Regole** base | `regole/` | turni, tiri, danni, computer avversario |
| **Carte e casse** | `carte/` | elenco e numeri, regole delle carte, come le usa il computer, `immagini/`. Spiegate in `CARTE.md` |
| **Partita** | `partita/` | comandi, turni a schermo, camera. `partita.tscn` e il gioco, `partita_base.tscn` serve solo alle prove |
| **Interfaccia** | `interfaccia/` | menu, impostazioni, aspetto comune (`stile.gd`: per pannelli nuovi `Stile.tema()`), `font/` |
| **Effetti visivi** | `effetti/` | spari, granata, fumo, `texture/` |
| **Audio e musica** | `audio/` | musica, suoni, `effetti/` |
| **Prove** | `tests/` | `prova_*.gd` partono da sole prima di ogni build |
| **Strumenti** | `strumenti/` | script che generano modelli e immagini; non entrano nel gioco |
| **Launcher e build** | `../launcher/`, `../.github/` | piu `export_presets.cfg` |
| **Video social** | `../social/instagram/layout/` | layout, regole e strumento per montare i reel: leggi il `README.md` prima di fare un video. Non entra nel gioco |

Un file nuovo va nella cartella della sua area, immagini e modelli compresi.

**File di tutti**, dove ci si incrocia piu spesso: `partita/partita.gd`, `partita/partita_carte.gd`, `carte/carte.gd`. Si prenotano per poco e si toccano il minimo. Una funzione nuova va in un file suo, con un aggancio di poche righe in quelli di tutti.

## Mappa nuova

Come si costruisce, passo per passo, con quali strumenti e quali file toccare: **[docs/guida-mappe.md](docs/guida-mappe.md)**. Le mappe le fa di solito Claude di Nicholas: chi ne vuole fare una lo dice prima.

Regola di Luca (25/12/2026), per DeathMatch e zombie: ogni mappa ha i suoi **punti strategici**, pensati insieme al disegno, cosi conviene girare invece di aspettare in un angolo.
- **Fissi**: infermeria, armeria, vestiario. **Sparsi**: qualche benda, e un'arma in un punto con un motivo strano (la pistola d'oro sotto la scrivania del capo).
- **In proporzione al posto**: un ospedale ha piu bende, un posto militare piu armi, mai pienissimo. Lontani fra loro e alla stessa distanza dalle due squadre.
- Le prime mappe sono generose; piu avanti ci saranno mappe **aride**, col contagocce, e mappe con difficolta particolari: poche righe, o nessuna.
- Dove si scrive: `carte/punti.gd` (`DOVE`) per il DeathMatch, `carte/bottino.gd` (`FISSI`) per gli zombie. `tests/prova_punti.gd` controlla che si raggiungano e che siano alla pari: aggiungi la mappa a `mappe()`.

## Oggetto nuovo sulla mappa

Regola di Luca (25/12/2026): il **tiro e variabile**, quindi ogni riparo, mobile o arredo nuovo si pensa anche per quanto copre.
- Gli si da una taglia in `COSE` di `prova-luca/carte/tiro.gd`: `P` piccolo (alto fino a 0,75 o largo meno di mezza casella), `M` medio (fino a 1,1), `G` grande. Un soldato e alto 1,2. Cartone, stoffa e piante vanno anche in `Materiali.MORBIDI`: nascondono e basta.
- La casella chiusa deve avere il **nome del modello** (`add_crate(casella, "p_nome_m")`); se e terreno, `"terra"`. `tests/prova_tiro.gd` guarda tutte le mappe da sola e si ferma se manca qualcosa.
- Nel disegno della mappa si alternano le tre taglie: ripari grossi rari e contesi, cassette dove si passa.
- Chi fa sparare qualcuno in un modo nuovo usa `Tiro.percento`, o `Tiro.al_volo` fuori dal turno: mai la mira nuda.

## Operatore nuovo

Regola di Luca (27/12/2026): ogni operatore nuovo si pensa **dentro un ramo**, con il suo livello: chi viene prima, chi viene dopo, cosa cambia fra i due. Un ramo ha 2, 3 o 4 livelli. Rami di oggi, ancora da confermare: `docs/proposta-rami.md`. Come si aggiunge al codice: in cima a `prova-luca/operatori/libreria.gd`.

## Vincoli

- PC con grafica integrata, 60 FPS; HUD leggibile, oggetti riconoscibili e distanziati.
- Asset esterni solo con ok di Nicholas o Luca e licenza verificata.
- Testi, commenti e commit in italiano.
- Niente immagini o suoni come testo dentro gli script: Godot ci spende gigabyte di memoria. Si cambia scena solo con `Musica.cambia_scena(...)`.
