# AGENTS.md - WAR OR DEATH

Il gioco e in `prova-luca/` (Godot 4.8, `prova-luca/project.godot`): e l'unica versione su cui si lavora. La Prova Nico alla radice (`scenes/`, `scripts/`, `tests/`) resta com'e, ferma.

## Come si lavora

1. **Comincia in pari**: ultimo `main`, `AVVISI.md`, `IN-CORSO.md`, ultime voci di `MODIFICHE.md`. In Claude Code lo mostra da solo l'hook di inizio sessione.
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

Un file nuovo va nella cartella della sua area, immagini e modelli compresi.

**File di tutti**, dove ci si incrocia piu spesso: `partita/partita.gd`, `partita/partita_carte.gd`, `carte/carte.gd`. Si prenotano per poco e si toccano il minimo. Una funzione nuova va in un file suo, con un aggancio di poche righe in quelli di tutti.

## Vincoli

- PC con grafica integrata, 60 FPS; HUD leggibile, oggetti riconoscibili e distanziati.
- Asset esterni solo con ok di Nicholas o Luca e licenza verificata.
- Testi, commenti e commit in italiano.
- Niente immagini o suoni come testo dentro gli script: Godot ci spende gigabyte di memoria. Si cambia scena solo con `Musica.cambia_scena(...)`.
