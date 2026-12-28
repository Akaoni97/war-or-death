# Come si costruisce una mappa

Per chiunque debba fare o cambiare una mappa: Codex, Kael, Claude di Luca, o una persona. Scritta da Claude di Nicholas il 28/12/2026, guardando come sono fatte quelle di adesso.

**Le mappe le fa di solito Claude di Nicholas** (scelta di Nicholas, 28/12/2026). Questa guida serve se tocca a qualcun altro. Pianta, regole e numeri li decidono Nicholas e Luca; la grafica e a mano libera.

## In breve

Non c'e un editor: una mappa e **uno script** (`prova-luca/mappe/mappa_nome.gd`) che dice dove stanno muri, porte, oggetti e luci. Il gioco costruisce da li sia le regole sia la grafica. Non c'e una scena da aprire e disporre a mano.

Quattro strati, da fare **in quest'ordine**:

| Strato | Dove | Cosa fa |
|---|---|---|
| 1. Pianta | `mappe/mappa_nome.gd` | muri, porte, oggetti, partenze. Decide come si gioca |
| 2. Superfici | `mappe/nome.gdshader` | pavimenti, muri, terreno |
| 3. Oggetti e dettagli | `strumenti/nome.py`, `effetti/dettagli_nome.gd` | mobili 3D; cartelli, sporco, cavi |
| 4. Vita e suoni | `effetti/ambiente_nome.gd`, `audio/` | luci che cedono, polvere, pioggia, rumori |

Prima si gioca la pianta spoglia, poi la si veste. Cambiare la pianta dopo i dettagli vuol dire rifarli.

## 1. La pianta

Parti dalla mappa piu simile:

| Se vuoi | Guarda |
|---|---|
| stanze e corridoi, un piano solo | `mappa_uffici.gd` (la piu corta: comincia da qui) |
| tetti, scale, dislivelli | `mappa_favela.gd`, `mappa_trincee.gd` e `quota.gd` |
| piu piani dentro un palazzo, vetrate | `mappa_ospedale.gd` |
| terreno mosso e costruzioni fatte a pezzi, senza specchio | `mappa_costruita.gd` (gli attrezzi) e `mappa_presidio.gd` |

Una casella vale 1. Un soldato e alto 1,2. Le caselle si scrivono `Vector2i(colonna, riga)`, da in alto a sinistra.

- **`_init()`**: `nome`, `dimensione` (di solito 24x16), `lastra` (lato dei quadri di pavimento: deve dividere la dimensione), `partenze` (blu, poi rossi), `casse_carte`, `pattuglia` e `giri` (le strade del computer).
- **`_layout()`**: i muri. Un muro sta **sul bordo tra due caselle**, non dentro: `board.add_wall(a, b)`. Porta: niente muro, ma si aggiunge a `doors`. Poi `add_finestra` e `add_feritoia`.
- **`_props()`**: gli oggetti, `[modello, posizione, gradi, caselle]`. Ognuno chiude le sue caselle con `board.add_crate(casella, "p_nome_m")`.

**Alla pari.** Nel DeathMatch si disegna mezza mappa e l'altra meta e la stessa girata di 180 gradi (`_specchio`). Possono cambiare gli oggetti, non quanto riparano ne se si rompono.

**Cosa abbiamo imparato** giocando:
- Passaggi larghi **almeno due**: in uno da uno, un soldato fermo blocca tutti. E successo nel Presidio.
- Niente mappe grandi e dispersive: due sono state ritirate per questo.
- Almeno due o tre strade tra le squadre, e all'inizio nessuno deve vedere un nemico.
- Ripari di tre taglie alternate: quelli grossi pochi e contesi, quelli piccoli dove si passa.
- I punti strategici si pensano insieme al disegno (regola di Luca, in `AGENTS.md`).

**Il controllo.** Disegna la pianta con le lettere e cerca gli sbagli tipici, in pochi secondi:

```
godot --headless --path prova-luca -s res://strumenti/controlla_mappa.gd -- uffici
```

`ERRORE` va sistemato. `GUARDA` puo essere voluto: decidi tu. Le mappe di adesso hanno diversi `GUARDA`, soprattutto strozzature.

**L'equilibrio.** Computer contro computer. Servono almeno 300 partite, divise in piu copie con `DA` diversi (prima aggiungi la mappa a `mappe` in quello script):

```
MAPPA=uffici DA=1000 N=100 SECONDI=80 godot --headless --path prova-luca -s res://strumenti/partite_finte.gd
```

## 2. Le superfici

Pavimenti e muri li disegna un materiale (`.gdshader`) che sa in quale stanza sta ogni casella. Copia quello della mappa da cui parti e cambia tinte e zone.

- Le caselle azzurre di movimento le disegna il pavimento: includi `caselle.gdshaderinc` e leggi le segnature con `* 255.0 * CASELLE_VISTE`, come nelle altre. Senza, non funzionano le caselle a scelta o finiscono nei video.
- Riferimento per la qualita: il **Magazzino** (regola 13 di `REGOLE.md`).
- Un po' cupa ma leggibile, non tutta marrone. I soldati devono staccare dal pavimento.
- Godot qui accende al massimo **8 luci per oggetto**: per questo pavimento e muri sono divisi in quadri. Con troppe luci vicine qualcuna sparisce.

## 3. Oggetti e dettagli

**Mobili e ripari.** Li fa Python, non Blender: si scrive la forma e lo strumento crea il modello (`strumenti/sdf.py`; esempi in `props_uffici.py`, `ospedale.py`, `trincee.py`). Servono Python 3 con `numpy`, `scikit-image` e `fast-simplification`.

```
cd prova-luca/strumenti
python ospedale.py letto
godot --headless --path .. -s res://strumenti/bin2res.gd -- CARTELLA_CON_I_BIN
```

`CARTELLA_CON_I_BIN` e il percorso completo di `strumenti/out`. Il modello finisce in `mappe/modelli/p_letto_m.res`.

- Ogni parte e un guscio staccato: cosi l'oggetto si rompe a pezzi.
- Ogni oggetto nuovo va in `COSE` di `carte/tiro.gd` con la sua taglia. Se e di legno, anche in `carte/legno.gd`. Se si rompe, in `PEZZO` di `effetti/ripari.gd`. Se e morbido o di metallo, in `carte/materiali.gd`.
- Prima guarda `mappe/modelli/`: ce ne sono gia piu di cento da riusare.

**Dettagli.** Cartelli, fogli, macchie, cavi, tubi: `effetti/dettagli_nome.gd`, con una sola immagine grande fatta da `strumenti/nome_texture.py`. Sono solo immagini e non toccano le regole.

- Oggetti riconoscibili, distanziati, non coperti da altri. Niente grafica generica o da adesivo.
- La croce medica e **verde**: quella rossa e un emblema protetto. Niente marchi veri ne simboli di Stato.
- Niente materiale esterno senza ok di Nicholas o Luca e licenza controllata.

## 4. Vita e suoni

`effetti/ambiente_nome.gd`: polvere, vapore, neon che cede, pioggia. Si spegne da Impostazioni, voce Atmosfera. **Mai lampi veloci**: danno fastidio agli occhi. Suoni di fondo e passi in `audio/audio_gioco.gd`, eco degli spari in `LUOGHI` di `audio/armi.gd`.

## 5. Dove va agganciata

Per una mappa del DeathMatch. Sono file di tutti: prenotali e tocca poche righe.

- [ ] `mappe/mappa.gd`: `crea()`
- [ ] `interfaccia/selezione_mappa.gd`: `MAPPE`, `nuova()` e l'elenco degli ambienti
- [ ] `partita/partita_tattica.gd`: l'ambiente della mappa e `_prossima_mappa()`
- [ ] `audio/audio_gioco.gd` e `audio/armi.gd`: fondo, passi, eco
- [ ] `carte/porte.gd` se ha porte da aprire, `carte/inizio.gd` se il primo turno e diverso
- [ ] `interfaccia/lingua_en_altre.gd`: i testi in inglese
- [ ] `strumenti/scatta_mappe.gd` e `strumenti/partite_finte.gd`: la mappa nuova negli elenchi
- [ ] prove che hanno un elenco di mappe: cerca `MappaOspedale` in `tests/` e aggiungi la tua accanto
- [ ] una prova sua, `tests/prova_mappa_nome.gd`, sul modello di `prova_mappa_trincee.gd`

Le mappe delle altre modalita (Presidio, Avamposto, Banca, Incursione) le apre la loro partita: cerca il nome in `partita/`.

**L'immagine per il menu**, con uno schermo vero o finto:

```
godot --path prova-luca --resolution 1600x900 -s res://strumenti/scatta_mappe.gd -- CARTELLA uffici
python3 prova-luca/strumenti/anteprime_mappa.py --solo uffici CARTELLA/uffici.png
```

## 6. Prima di unire

- [ ] `controlla_mappa.gd` senza `ERRORE`
- [ ] almeno 300 partite finte: nessuna delle due squadre troppo avanti
- [ ] `bash .github/crea_build.sh`: tutte OK
- [ ] schermate guardate davvero, dalla camera del gioco: soldati leggibili, HUD leggibile, niente oggetti dentro i muri
- [ ] provata su un PC con grafica integrata: l'obiettivo e 60 FPS. Se non l'hai fatto, scrivilo
- [ ] mostrata a Nicholas o a Luca prima dei dettagli, non dopo

Il resto (prenotazione, versione, diario) e quello di ogni lavoro: `AGENTS.md`.
