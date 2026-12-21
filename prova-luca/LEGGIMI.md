# WAR OR DEATH - Prova Luca

Apri `project.godot` con Godot 4.8 e premi F5.

| Comando | Cosa fa |
|---|---|
| Click | sceglie un operatore, lo muove su una casella blu, spara a un bersaglio rosso |
| Tab, 1-5 | cambia operatore |
| Spazio | fine turno |
| WASD, tasto centrale | sposta la visuale |
| Q/E, tasto destro | ruota |
| Rotella | zoom |
| Esc | menu |

## Dove mettere le mani

- `scripts/mappa.gd`: muri e porte in `_layout()`, oggetti in `_props()`, luci in `_lights()`
- `scripts/partita.gd`: comandi, turni, interfaccia, partenze (`START`)
- `scripts/cpu.gd`: avversario
- `scripts/unit.gd`: movimento e gittata dei ruoli
- `scripts/battle.gd`: regole (percentuale, danno, round)

`board.gd`, `battle.gd` e `unit.gd` sono copie identiche di quelle in `scripts/rules/` della repo.

## Prove

    godot --headless --path . -s res://tests/prova_regole.gd
    godot --headless --path . -s res://tests/prova_partite.gd

## Rifare i modelli

Operatori e oggetti sono generati da codice, nessun asset esterno. Servono Python con `numpy`, `scikit-image` e `fast-simplification`. Da `strumenti/`:

    python man.py aim,kneel,medic,herom 1.4
    python props.py
    godot --headless --path .. -s res://strumenti/bin2res.gd -- <percorso assoluto di strumenti/out>

## Icona sul desktop (Windows)

Controlla la repo a ogni avvio e apre l'ultima Prova Luca o Prova Nico. Servono git e Godot 4.8:

    powershell -ExecutionPolicy Bypass -File avvio\installa.ps1 -Godot "C:\Users\NOME\Godot"
