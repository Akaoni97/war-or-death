# Le difese di Difendi o Muori (modelli)

Solo modelli e misure. Regole, costi, danni e nomi in gioco li scelgono Nicholas e Kael.
Si fanno con `strumenti/difese.py`, stanno in `mappe/modelli/d_*_m.res`, li controlla `tests/prova_difese.gd`.

## Come si mettono in scena

`map.put("d_filo_spinato_m", Mappa.at(casella), gradi, map.mats[0])`

- Una difesa occupa **una casella**, con l'origine a terra in mezzo.
- A 0 gradi il fronte guarda **+Z**. Verso +X sono 90 gradi, verso -Z 180, verso -X 270.
- Il colore della squadra (bordi degli scudi, anello del perno) lo prende da solo dal materiale.
- Quando cambia stato si cambia la mesh: `nodo.mesh = load(...)`.

| Difesa | Intera | Rovinata | Distrutta |
|---|---|---|---|
| Mina a pressione | `d_mina_pressione` | | `d_mina_pressione_esplosa` (cratere) |
| Mina a uomo | `d_mina_uomo` | | `d_mina_uomo_esplosa` (cratere) |
| Filo spinato | `d_filo_spinato` | | `d_filo_spinato_rotto` |
| Barricata | `d_barricata` | `d_barricata_rovinata` | `d_barricata_giu` |
| Torretta | `d_torretta_base` + `d_torretta_testa` | | `d_torretta_giu` |
| Ripetitore | `d_ripetitore` | | `d_ripetitore_giu` |
| Mitragliatrice | `d_mitragliatrice_base` + `d_mitragliatrice_arma` | | `d_mitragliatrice_giu` |

## Le parti che girano

| Parte | Altezza del perno | Bocca dal perno |
|---|---|---|
| `d_torretta_testa` | 0,60 | due canne: (±0,048, 0,115, 0,60) |
| `d_mitragliatrice_arma` | 0,56 | (0, 0,105, 0,71) |

Testa e arma si girano sull'asse Y senza muovere la base. Chi usa la mitragliatrice sta nella casella dietro, a -Z.
Il filo spinato e la barricata occupano tutta la larghezza della casella: messi in fila si toccano.

## Corrente (scelta di Nicholas, 26/12/2026)

Si costruisce dove si vuole; la corrente parte dal generatore e la portano i ripetitori.
- `ReteCorrente.rete(generatore, vivo, ripetitori, utenze)`: ogni casella accesa -> quella da cui le arriva il cavo. Un cavo e lungo al massimo `PORTATA` caselle.
- `CaviCorrente.mostra(rete, generatore, ripetitori, utenze)`: cavi, paletti e spie, verde accesa e rossa senza corrente. `prova(...)` disegna il cavo mentre si sceglie la casella.
- `Assedio`: le difese si rompono. Strada dei morti che passa anche dalle difese, e quanto toglie una manata.
- `Cantiere.strette(tavola, generatore, ingressi)`: le caselle da non chiudere.

**Se una difesa chiude la casella o fa da riparo**, serve anche la sua taglia in `COSE` di `carte/tiro.gd` (vedi AGENTS.md, «Oggetto nuovo sulla mappa»).

## Da fare, dopo l'ok di Nicholas sul primo gruppo

Carica a distanza, filo elettrico, chiodi, fossa coi pali, barile esplosivo, cavalli di Frisia, ricci anticarro, sacchi, cancello rinforzato, lanciafiamme, mortaio, torre di guardia, faro, sirena, generatore, cassa munizioni, banco riparazioni, base da difendere.
