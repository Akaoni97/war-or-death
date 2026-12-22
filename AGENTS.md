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

| Area | File |
|---|---|
| **Operatori**: modelli, pose, ruoli | `scripts/pedina.gd`, `scripts/scheletro.gd`, `scripts/unit.gd` (movimento e gittata), `strumenti/man.py`, `ruoli.py`, `ossa.py`, `meshes/` |
| **Mappe**: muri, oggetti, luci | `scripts/mappa.gd`, `strumenti/props.py`, `meshes/p_*`, `shaders/` |
| **Regole** base | `scripts/battle.gd`, `scripts/board.gd` |
| **Carte e casse** | `bozza_carte/`, `assets/carte/`, `BOZZA-CARTE.md` |
| **Computer** avversario | `scripts/cpu.gd`, `bozza_carte/cpu_carte.gd` |
| **Partita**: comandi, turni, interfaccia | `scripts/partita.gd`, `scripts/camera.gd`, `scripts/stile.gd` (aspetto comune: per pannelli nuovi `Stile.tema()`), `assets/ritratti/` |
| **Menu e impostazioni** | `scripts/menu.gd`, `menu.tscn`, `impostazioni/` |
| **Effetti visivi** | `scripts/effetti.gd`, `assets/effetti/` |
| **Audio e musica** | `scripts/audio_gioco.gd`, `scripts/musica.gd`, `assets/audio/` |
| **Launcher e build** | `../launcher/`, `../.github/`, `export_presets.cfg` |

**File di tutti**, dove ci si incrocia piu spesso: `scripts/partita.gd`, `bozza_carte/partita_carte.gd`, `bozza_carte/carte.gd`. Si prenotano per poco e si toccano il minimo. Una funzione nuova va in un file suo, con un aggancio di poche righe in quelli di tutti.

## Vincoli

- PC con grafica integrata, 60 FPS; HUD leggibile, oggetti riconoscibili e distanziati.
- Asset esterni solo con ok di Nicholas o Luca e licenza verificata.
- Testi, commenti e commit in italiano.
