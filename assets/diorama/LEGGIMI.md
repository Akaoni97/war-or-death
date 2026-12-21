# Kit grafico "diorama"

Tutto fatto da noi: modelli e texture nascono dagli script in `tools/diorama/`. Nessun asset esterno, nessuna licenza da citare.

**Anteprima:** apri `scenes/diorama_preview.tscn` e premi F6. Tasto destro o Q/E ruota, rotella zoom, N nebbia, C celle, F3 FPS.

## Usarlo nel gioco

```gdscript
var diorama := Diorama.new()
add_child(diorama)
diorama.build(battle.board)
diorama.paint(celle_in_vista, {cella: colore})   # nebbia ed evidenziazioni

var mini := Miniature.new()
add_child(mini)
mini.setup(unit.role, unit.team)                  # fronte verso -Z
mini.set_faded(true)                              # azioni finite
mini.flash()                                      # colpito
```

Luci e sfondo sono quelli della scena di anteprima. `Diorama` usa le stesse coordinate di `BoardView`: centro del campo nell'origine, una cella = 1.

## Regole di leggibilità

- Dentro il campo c'è un oggetto alto solo dove la regola dice cassa o muro. Tutto il resto è piatto a terra o fuori dal campo.
- Tutte le coperture basse valgono uguale: cambia solo l'aspetto (casse, fusti, munizioni, sacchi, scatole; scrivania sul parquet).
- La griglia è fatta dalle fughe dei pavimenti.

## Rigenerare

```bash
python3 tools/diorama/make_textures.py            # numpy, pillow
python tools/diorama/make_models.py [nome ...]    # pip install bpy==5.3.1, Python 3.13
```
