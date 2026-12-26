# Le difese di Difendi o Muori

Regole e prezzi: `docs/proposta-regole-difese.md`, nel codice `carte/difendi.gd`. Sblocchi: `carte/albero_difese.gd`. Partita: `carte/battaglia_fortezza.gd`. Sulla mappa: `effetti/difese_vista.gd`. Foto: `interfaccia/difese`, fatte con `strumenti/difese_foto.gd`.

**Difesa nuova**: in fondo a `Difendi.Difesa`, poi `DIFESE`, `AlberoDifese.NODI`, `DifeseVista.INTERE` e `MACERIE`, `FotoDifesa.FILE` con la sua foto. `tests/prova_fortezza.gd` controlla che non manchi niente.

Regole, costi, danni e nomi in gioco li scelgono Nicholas e Luca.
Si fanno con `strumenti/difese.py` (primo gruppo) e `strumenti/difese2.py` (gli altri), stanno in `mappe/modelli/d_*_m.res`, li controlla `tests/prova_difese.gd`.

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
| Sacchi | `d_sacchi` | `d_sacchi_rovinati` | `d_sacchi_giu` |
| Faro | `d_faro_base` + `d_faro_testa` | | `d_faro_giu` |
| Recinzione elettrica | `d_recinzione` | | `d_recinzione_giu` |
| Sirena | `d_sirena` | | `d_sirena_giu` |
| Chiodi | `d_chiodi` | | `d_chiodi_rotti` |
| Fossa coi pali | `d_fossa_pali` | | `d_fossa_pali_usata` |
| Cavallo di Frisia | `d_cavallo_frisia` | | `d_cavallo_frisia_giu` |
| Riccio anticarro | `d_riccio_anticarro` | | `d_riccio_anticarro_giu` |
| Cancello rinforzato | `d_cancello`, aperto `d_cancello_aperto` | | `d_cancello_giu` |
| Lanciafiamme | `d_lanciafiamme_base` + `d_lanciafiamme_testa` | | `d_lanciafiamme_giu` |
| Mortaio | `d_mortaio` | | `d_mortaio_giu` |
| Barile esplosivo | `d_barile_esplosivo` | | `d_barile_esplosivo_esploso` |
| Carica a distanza | `d_carica_distanza` | | `d_carica_distanza_esplosa` |
| Torre di guardia | `d_torre_guardia` | | `d_torre_guardia_giu` |
| Cassa munizioni | `d_cassa_munizioni` | | `d_cassa_munizioni_vuota` |
| Banco riparazioni | `d_banco_riparazioni` | | `d_banco_riparazioni_giu` |
| Generatore | `p_generatore` | | `d_generatore_giu` |

## Le parti che girano

| Parte | Altezza del perno | Bocca dal perno |
|---|---|---|
| `d_torretta_testa` | 0,60 | due canne: (±0,048, 0,115, 0,60) |
| `d_mitragliatrice_arma` | 0,56 | (0, 0,105, 0,71) |
| `d_lanciafiamme_testa` | 0,60 | (0, 0,115, 0,50) |
| `d_faro_testa` | 1,40 | vetro: (0, 0,12, 0,12), guarda 16 gradi in giu |

Il vetro del faro e spento: la luce la mette la scena, solo se c'e corrente. La piattaforma della torre di guardia e a 1,20, la scala sta dietro (-Z).

Testa e arma si girano sull'asse Y senza muovere la base. Chi usa la mitragliatrice sta nella casella dietro, a -Z.
Il filo spinato e la barricata occupano tutta la larghezza della casella: messi in fila si toccano.

## Corrente (scelta di Nicholas, 26/12/2026)

Si costruisce dove si vuole; la corrente parte dal generatore e la portano i ripetitori.
- `ReteCorrente.rete(generatore, vivo, ripetitori, utenze)`: ogni casella accesa -> quella da cui le arriva il cavo. Un cavo e lungo al massimo `PORTATA` caselle.
- `CaviCorrente.mostra(rete, generatore, ripetitori, utenze)`: cavi, paletti e spie, verde accesa e rossa senza corrente. `prova(...)` disegna il cavo mentre si sceglie la casella.
- `Assedio`: le difese si rompono. Strada dei morti che passa anche dalle difese, e quanto toglie una manata.
- `Cantiere.strette(tavola, generatore, ingressi)`: le caselle da non chiudere.

**Se una difesa chiude la casella o fa da riparo**, serve anche la sua taglia in `COSE` di `carte/tiro.gd` (vedi AGENTS.md, «Oggetto nuovo sulla mappa»).

## Cosa manca

Niente di quello chiesto. Il **generatore** intero e `p_generatore`, il **filo elettrico** e la recinzione elettrica, la **base da difendere** e la casa dell'Avamposto.
