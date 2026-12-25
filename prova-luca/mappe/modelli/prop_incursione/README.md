# Prop Incursione / Magazzino (Blender)

Primo pacchetto prototipo di prop low-poly fatto con Blender headless da Morpheus
per Luca (25/12/2026), pensato per le stanze crude dell'Incursione e per il loot
con senso: ogni oggetto dice cosa ci si trova dentro o dietro.

| File | Cosa e | Misure (caselle) | Uso / loot |
|---|---|---|---|
| `cassa_munizioni.gltf` | Cassa militare verde con coperchio, chiusure e maniglie | 0,88 x 0,52 x 0,64 | Munizioni, riparo basso |
| `cesta_frutta.gltf` | Cesta di legno a stecche con mele, arance, pera e limone | 0,83 x 0,56 x 0,61 | Vita (esempio di Luca: vita nella cesta di frutta) |
| `scaffale.gltf` | Scaffale da magazzino blu/arancio con scatole e barattoli | 1,80 x 1,55 x 0,74 | Loot misto su ripiani, riparo alto largo |
| `armadietto.gltf` | Armadietto metallico a due ante, feritoie e croce rossa | 0,94 x 1,65 x 0,50 | Vita/equipaggiamento da aprire, riparo alto stretto |
| `porta_sfondare.gltf` | Porta a tavole con telaio, traverse, diagonale e strisce gialle | 1,04 x 2,14 x 0,16 | Accesso da sfondare dell'Incursione |

## Scala e origine

- 1 unita = 1 casella del gioco, come i prop esistenti in `mappe/modelli/`.
- Origine al centro della base, appoggiato a terra: si posiziona alla casella
  voluta senza offset in altezza. Il fronte guarda verso -Z in Godot.
- Materiali semplici senza texture, colori pieni in stile Magazzino; triangoli
  per prop: cassa 1.276, cesta 4.380, scaffale 2.604, armadietto 1.708,
  porta 1.988.

## Rigenerare

```bash
cd prova-luca
blender -b --factory-startup --python strumenti/prop_incursione_blender.py -- \
    --out mappe/modelli/prop_incursione --render /tmp/prop_incursione.png
```

Lo script esporta `.glb` (binario, per uso locale) e `.gltf` con buffer
incorporato: nella repo si versiona il `.gltf`, che e un unico file di testo.

## Stato

Prototipo non ancora integrato nella partita: l'aggancio a Incursione/mappe
aspetta che i file partita prenotati si liberino (vedi `IN-CORSO.md`).
Prova di importazione: `tests/prova_prop_incursione.gd`.
