# Layout dei video · War or Death

**Decisione di Nicholas, 29/12/2026.** Vale per tutti: Nicholas, Luca e ogni IA. Chi fa un video per i social di War or Death parte da qui: stessi materiali, stessi caratteri, stessa chiusura. Ogni tipo di video ha il suo layout. Fare video resta libero, nessuno è obbligato; se lo fai, lo fai così.

| Soldato | Mappa | Zombie | Tattica | Bandiera | Chiusura |
|---|---|---|---|---|---|
| ![](esempi/anteprime/soldato.jpg) | ![](esempi/anteprime/mappa.jpg) | ![](esempi/anteprime/zombie.jpg) | ![](esempi/anteprime/tattica.jpg) | ![](esempi/anteprime/bandiera.jpg) | ![](esempi/anteprime/chiusura.jpg) |

## Quale layout uso

| Il video mostra | Layout | Come si riconosce |
|---|---|---|
| La vista dagli occhi del soldato (F5) | `soldato` | A tutto schermo, targa verde militare, fettuccia con il nome dell'operatore |
| Una mappa intera, un confronto tra mappe o tra ore del giorno | `mappa` | Mappa cucita su un telo, griglia A-H, placche che si accendono |
| Zombie, boss, ondate, Difendi o Muori | `zombie` | Metallo arrugginito, luce rossa che pulsa, scheda del nemico con la vita |
| Scontri tra squadre: DeathMatch, Incursione, ripari, tiri | `tattica` | Targa smaltata metà blu e metà rossa con cinque spie per parte |
| Un annuncio: titolo del gioco, versione nuova, data | `crea_bandiera.py` | Bandiera su una lamiera, la raffica scrive il testo |

Se il video non rientra in nessuno, usa il più vicino. Un layout nuovo si propone a Nicholas o Luca prima di farlo.

## Come si fa un video

Servono Python 3, `ffmpeg` e, una volta sola, `pip install -r requirements.txt`.

1. Copia l'esempio del tuo layout da `esempi/` e cambia clip, testi e tempi.
2. Guarda qualche fermo immagine, è veloce:
   ```bash
   python3 crea_video.py esempi/zombie-colosso.json --clip CARTELLA_DELLE_CLIP --prova 0 3 9
   ```
3. Monta: stesso comando senza `--prova`. In `uscite/` trovi il video e la copertina.
4. Leggi le righe `ATTENZIONE`: segnalano testi lunghi, clip corte o poco nitide.
5. Guarda il video intero sul telefono, con l'audio. Poi fallo vedere a Nicholas o Luca.

Per la bandiera:
```bash
python3 crea_bandiera.py --righe "UPDATE" "V0.200" --sotto "NEW MAP" --sotto2 "OUT NOW" --nome bandiera_v0200
```

Le clip degli esempi non sono nella repo, che è pubblica e già pesante. Video finiti e clip restano fuori da Git: `.gitignore` li esclude.

## Regole

**Aspetto**
1. Tutto nasce dalla bandiera: metallo consumato, tela, cuciture, rivetti. Niente rettangoli piatti, niente neon, niente grafica da menu.
2. Colori: verde militare, acciaio, osso. Un solo colore acceso per titolo tra ocra, blu, rosso e ruggine. Blu e rosso sono le due squadre.
3. Caratteri: Saira Stencil One per i titoli, Saira Extra Condensed per le righe piccole. Nessun altro.
4. La bandiera e lo scudo non si ridisegnano e non si ricolorano. Niente davanti alla bandiera o all'asta.
5. Niente grana o filtri scuri sul gioco: appesantiscono il file e lo fanno sembrare peggiore di com'è.

**Contenuto**
6. Si mostra solo quello che nel gioco c'è davvero. **Dalla vista del soldato si guarda e si mira, non si spara**: mai farlo credere.
7. Niente menu, scritte o tasti del gioco tagliati a metà. Controlla i primi e gli ultimi fotogrammi di ogni clip.
8. Niente smembramenti o sangue in primo piano: Instagram può mostrarlo a meno persone.
9. Audio solo nostro: canzoni in `prova-luca/audio/` (vedi `docs/LICENZE-AUDIO.md`) e suoni del gioco.

**Testi**
10. A schermo in inglese, corti: titolo entro 18 lettere, riga sopra entro 24. Nella caption prima l'inglese, poi l'italiano.
11. Il gancio si legge dal primo fotogramma. Ogni titolo resta almeno 1,4 secondi.
12. Si chiude sempre con la bandiera e una domanda A o B, così è facile commentare.

**Formato**
13. Verticale 1080x1920, 30 fps, tra 8 e 16 secondi, intorno a 10 MB.
14. Riprese con **F8 in verticale**: quelle orizzontali vanno ingrandite e si vedono morbide.
15. Testi e pezzi importanti tra 200 e 1520 pixel dall'alto: sopra e sotto Instagram ci mette le sue scritte.

**Pubblicazione**
16. Niente esce senza l'ok di Nicholas o Luca su quel singolo video (regola 5 di `REGOLE.md`).

## Campi del file

| Campo | Cosa fa |
|---|---|
| `nome`, `layout` | Nome dei file in uscita e layout: `soldato`, `mappa`, `zombie`, `tattica` |
| `etichette` | Le due fettucce in alto e il colore della seconda. In `tattica` non servono |
| `clip` | In fila: `file`, `da` (secondo di partenza), `durata` (nel video). Facoltativi: `rallenta` (2 = metà velocità), `audio` (volume della clip), `cx` `cy` (centro del ritaglio, da 0 a 1), `zoom`, `vista`, `y`, `muovi` |
| `titoli` | `a` (quando entra), `sopra`, `sotto`, `colore`; può cambiare anche le `etichette` |
| `schede` | Fettuccia in basso: `a`, `fino`, `sopra`, `sotto`, `colore`, `larga`, `y`. Con `vita: true` c'è la barra del nemico |
| `fasi` | Solo `mappa`: tre placche, si accende quella con lo stesso numero d'ordine del titolo |
| `tasto` | Tasto di metallo che si preme: `testo`, `a`, `premuto`, `fino` |
| `disturbo`, `lampo` | Secondi in cui l'immagine salta o lampeggia |
| `battito` | Da quando a quando si sente il cuore |
| `colpito_a` | Solo `tattica`: da quando lampeggia una spia rossa |
| `musica`, `suoni` | File dentro `prova-luca/audio/`, secondo di partenza, volume |
| `copertina_a` | Secondo da cui si prende la copertina |
| `chiusura` | `domanda`, `a`, `b`, `colore_a`, `colore_b` |

`cx`, `cy`, `zoom` e `y` accettano due valori, `[inizio, fine]`: l'inquadratura si sposta da uno all'altro, nei secondi scritti in `muovi`.

`vista`: `pieno` (tutto schermo), `basso` (scena sotto la targa, copre meno), `riquadro` (la mappa sul telo), `mirino` (tondo del cecchino). Ogni layout ha già la sua.

## Cosa c'è nella cartella

- `crea_video.py`: i quattro layout.
- `crea_bandiera.py`: bandiera, lamiera e raffica.
- `materiali.py`: metallo, tela, cuciture, lettere. Un pezzo nuovo si costruisce da qui.
- `motore.py`: lamiera, bandiera al vento, chiusura, audio, esportazione.
- `risorse/`: bandiera di Nicholas e caratteri Saira, licenza SIL OFL inclusa.
- `esempi/`: una scheda pronta per layout.

Piano, coda e caption restano nella pipeline di Kael, branch `instagram/pipeline`. Questo kit è solo l'aspetto dei video.
