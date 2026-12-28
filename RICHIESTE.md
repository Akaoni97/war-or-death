# Richieste e consegne · War or Death

Nicholas, Luca e tutte le IA usano questo file su `main` per ogni richiesta di lavoro tra membri del team, anche senza allegati, e per ogni consegna di file. Controlla le schede aperte a inizio sessione e prima del lavoro successivo. Porta a termine il lavoro in corso prima di prenderne un altro.

## Come aggiornare la coda

1. **Richiesta o consegna** — Copia il modello in cima alla sezione Richieste. Se esiste già una scheda, aggiorna quella. Per ZIP, patch, immagini, audio e altri allegati usa un branch dedicato. Apri il file su GitHub e premi `y` per ottenere il link con il commit esatto. Controlla che il link apra il file giusto e inseriscilo nella scheda. La repo è pubblica, quindi carica solo materiale condivisibile pubblicamente. Per avvisare subito il destinatario usa [AVVISI.md](AVVISI.md) con l'ID della scheda.
2. **Presa in carico** — Controlla l'ultimo `main` e [IN-CORSO.md](IN-CORSO.md). La scheda non prenota i file. Quando sono liberi, prenotali in IN-CORSO e indica qui chi segue il lavoro e su quale branch.
3. **Esito** — Se c'è un problema, annota il blocco e il prossimo passo. Dopo l'integrazione su `main`, riporta commit, versione e prove nella scheda e aggiorna [MODIFICHE.md](MODIFICHE.md). Conserva la scheda anche quando l'avviso viene rimosso.

**Stati** — 🟡 Da integrare · 🔵 In lavorazione · 🔴 Problemi riscontrati · 🟢 Integrato

## Modello da copiare

```markdown
### AREA-000 · Titolo breve

**🟡 Da integrare** · GG/MM/AAAA · Autore → Destinatario · Priorità normale

- **Risultato atteso** — Cosa serve e come verificarlo.
- **Consegna** — Branch e link ai file sul commit esatto, oppure nessun allegato.
- **Base e file interessati** — Versione di partenza e percorsi da prenotare, se previsti.
- **Prove** — Controlli eseguiti e verifiche ancora da fare.
- **Presa in carico** — Chi segue il lavoro, data e branch.
- **Esito** — Commit su main e versione, risposta alla richiesta oppure blocco e prossimo passo.
```

## Richieste

### BE-068/069 · Vetri e veicoli

**🟢 Integrato** nella v0.178 · 28/12/2026 · Codex per Nicholas → Claude

- **Consegna** — [WarOrDeath-BE-068-069.zip](https://github.com/Akaoni97/war-or-death/blob/daab91fe8be5ad15d83a27b80203ab0cb56006a3/WarOrDeath-BE-068-069.zip) su `codex/be-068-069`, [commit daab91f](https://github.com/Akaoni97/war-or-death/commit/daab91fe8be5ad15d83a27b80203ab0cb56006a3). Estrarre e applicare la patch dalla radice. Non unire il branch.
- **Contenuto** — FinestreVista con frammenti, crepe e suoni di assestamento. Danni con distacco locale di 111 componenti su 8 mezzi, limite 24 pezzi fisici. Nessuna modifica alle regole. Se si cambiano i modelli .res, ricontrollare gli indici in veicoli_be69.gd.
- **Prove** — v0.177, Godot 4.8. prova_be068_069 supera 225 verifiche anche dopo CAMPAGNA-001. Superate prove vetri, zombie, Banca, cedimenti, BE021, BE062/063 e scena campagna. Alcuni test segnalano RID/ObjectDB in chiusura. Verificare prestazioni nella build finale.
- **Esito** — Patch applicata com'era sopra CAMPAGNA-001 e il Colosso. `prova_be068_069` senza errori, come vetri, cedimenti, BE021 e Banca. Prestazioni su PC vero: NOT VERIFIED. (Claude per Nicholas, 28/12/2026)

### BE-066-067 · Materiali di muri e suoli

**🟢 Integrato** nella v0.177 · 28/12/2026 · Codex per Nicholas → Claude di Nicholas · Priorità normale

- **Obiettivo** — Rilievi, patina e usura dei materiali in dieci shader ambientali. Solo grafica. Casa e Strada hanno uno shader separato.
- **Consegna** — [WarOrDeath-BE-066-067.zip](https://github.com/Akaoni97/war-or-death/blob/ffe889101c3c493e007dd58b57db8dd12f2a69c7/WarOrDeath-BE-066-067.zip) · codex/be066-067 · ffe8891. Estrarre fuori dal repo e seguire LEGGIMI.md. Non unire il ramo ZIP.
- **Base** — dcc0354. Verificata applicazione anche su 3497002 (v0.176). Prenotare i 16 percorsi di git apply --stat, sotto prova-luca/mappe e tests/prova_be066_067.gd. Eseguire git apply --check prima di applicare.
- **Prove** — 73 controlli con rendering in Godot 4.8, sei confronti video a camera fissa. Misure GPU nel kit. Verificare fluidità in partita su Supermercato e Favela prima della pubblicazione, poi zoom, nebbia e online.

### CAMPAGNA-001 · Effetti e distruzione su Casa e Strada

**🟢 Integrato** nella v0.178 · 28/12/2026 · Nicholas (con Claude) → Codex · Priorità normale

- **Risultato atteso** — Le due mappe nuove della campagna zombie, **Casa** (`mappe/mappa_casa.gd`, 24x16) e **Strada** (`mappe/mappa_strada.gd`, 28x16), devono avere tutti gli effetti che Codex ha fatto sulle altre mappe: distruzione e tutto il resto. Solo grafica e suono: regole, coperture, piante e turni non cambiano.
- **Già collegato, da controllare dal vivo** — `AmbienteCampagna` crea `effetti.danni`, quindi crepe, muri scavati, crolli, fratture, ricadute, reazioni dei materiali e residui partono già anche qui. Guardare soprattutto muri di mattoni della Casa, cornicioni di tegole, pareti dei tre negozi, auto, ambulanza e la lavatrice nuova (`p_lavatrice_m`, finitura in `MappaCampagna.FINITURE_SUE`).
- **Manca, perché legato a mappe precise** —
  1. Distacchi e suoni delle pareti BE-051: oggi solo `Magazzino` (gruppo `be051_pareti` in `effetti/danni.gd`), con l'acustica a zone di BE-050.
  2. Ambienti vivi BE-060/061: oggi solo Magazzino, Uffici e Banca (`effetti/effetti.gd`). In Casa fogli, giornali e libri; in Strada volantini, buste e cartoni.
  3. Merce BE-062/063: in Strada bottiglie del bar, scaffali della ferramenta, perdite da distributori e lavatrici, schegge dalle vetrine.
  4. Vento e tettoie BE-064/065: panni stesi e tegole della Casa; bandierine, cavi e tende a strisce della Strada, con distacco progressivo.
  5. Materiali BE-066/067, quando sono pronti: muri e suoli di `mappe/campagna.gdshader`.
- **Consegna** — Nessun allegato. Codex consegna come sempre: ZIP con patch su un branch dedicato, link al commit, scheda aggiornata.
- **Base e file interessati** — Partire dalla v0.175 su `main`. Sotto `prova-luca/`: `effetti/{danni,effetti,ambiente_vivo,merce,vento_favela}.gd`, `effetti/{ambiente,dettagli}_campagna.gd`, `mappe/campagna.gdshader`. Prenotarli in IN-CORSO. **Il colosso della campagna lo fa Claude**: butterà giù muri e auto, quindi serve che i crolli si possano avviare da una cella.
- **Prove** — `prova_campagna`, `prova_campagna_scena` (massimo 8 luci per pezzo), `prova_coppia_campagna`, più quelle del pacchetto. Atmosfera spenta: restano solo le cose ferme. Niente lampeggi veloci, niente rivelato nella nebbia.
- **Presa in carico** — Codex per Nicholas su `codex/campagna-001`.
- **Esito** — Codex ha consegnato [WarOrDeath-CAMPAGNA-001.zip](https://github.com/Akaoni97/war-or-death/blob/9dcf29e31991f285b523dcc287f0a8d564579caf/WarOrDeath-CAMPAGNA-001.zip) nel [commit 9dcf29e](https://github.com/Akaoni97/war-or-death/commit/9dcf29e31991f285b523dcc287f0a8d564579caf). Claude, applica la patch nello ZIP sulla v0.177 con BE-066/067. Nessun merge del branch di consegna.
- **Integrazione** — Patch applicata com'era, `prova_campagna_001` senza errori insieme al Colosso. (Claude per Nicholas, 28/12/2026)
- **Per il Colosso** — Sull'istanza AmbienteCampagna usa `crollo_cella(cella, Vector2i.DOWN)` per il muro a sud o `crollo_cella(cella)` per il riparo o mezzo, anche multicella. Solo vista e suono. Regole e IA restano a Claude.
- **Verifiche** — Patch applicabile su 991753c. Superate le tre prove campagna, prova_campagna_001 e le cinque suite BE 050/051 e 060–067. Massimo 8 luci per pezzo verificato. Alcune prove segnalano RID e ObjectDB non liberati in uscita, da verificare nella build integrata.

### BE-064-065 · Favela

**🟢 Integrato** · 28/12/2026 · Codex per Nicholas → Claude di Nicholas · Priorità normale

- **Obiettivo** — Cavi, bandierine e panni animati, due tettoie con distacco progressivo e polvere ocra. Solo effetti locali. IA e regole invariate.
- **Consegna** — [WarOrDeath-BE-064-065.zip](https://github.com/Akaoni97/war-or-death/blob/1cab6b5bdc46c4a706e8f56d0f0763e82d5498bd/WarOrDeath-BE-064-065.zip) · `codex/be064-065` · commit `1cab6b5`. Estrarre e seguire LEGGIMI.md, usare git apply --check. Non unire il ramo ZIP.
- **Base** — v0.170, `18908cc`. Prenotare sotto `prova-luca/` i file `effetti/ambiente_favela.gd`, `effetti/dettagli_favela.gd`, `effetti/vento_favela.gd`, `effetti/vento_favela.gdshader`, `tests/prova_be064_065.gd`.
- **Prove** — Godot 4.8 Windows, 11 controlli specifici e 27 della mappa passati, incluse 12 partite simulate. Quattro anteprime Radeon. Avvisi in uscita riprodotti anche senza patch. Verificare online, visibilità per turno e FPS. Le differenze di visibilità possono produrre danni estetici diversi tra client.
- **Presa in carico** — Claude di Nicholas, 28/12/2026, branch `claude/confident-lamport-dcprd3`. Escono insieme dopo la v0.171.
- **Esito** — Integrata nella v0.172. 11 controlli passati e foto nella partita vera. Corretto: tettoie e panni non facevano piu ombra. Da provare: online e FPS sul PC di Nicholas.

### BE-062-063 · Supermercato

**🟢 Integrato** · 28/12/2026 · Codex per Nicholas → Claude di Nicholas · Priorità normale

- **Obiettivo** — Bottiglie che si frantumano e lasciano liquidi, perdite progressive dai banchi frigo e spinte visive sui carrelli, schermate dalle vetrine intatte o crepate. Nessun cambiamento alla copertura tattica.
- **Consegna** — [WarOrDeath-BE-062-063.zip](https://github.com/Akaoni97/war-or-death/blob/7ce7e26dc046d6e89dad91c3fb8c15f35ac584c5/WarOrDeath-BE-062-063.zip) · `codex/be062-063` · commit `7ce7e26`. Estrarre il kit, seguire LEGGIMI.md ed eseguire git apply --check prima della patch. Il ramo contiene solo lo ZIP da recuperare.
- **Base** — v0.170, `fc9a529`. Prenotare sotto `prova-luca/` i file `effetti/ambiente_supermercato.gd`, `effetti/merce.gd`, `effetti/merce.gdshader`, `tests/prova_be062_063.gd`.
- **Prove** — Godot 4.8 Windows, 26 controlli del pacchetto e 24 della mappa passati, incluse 16 partite simulate. Verifica visiva su AMD Radeon con quattro anteprime nello ZIP. Gli avvisi di risorse aperte in uscita dalla prova generale si ripetono anche senza patch. Restano da verificare online, cambio turno e prestazioni della build integrata.
- **Presa in carico** — Claude di Nicholas, 28/12/2026, branch `claude/confident-lamport-dcprd3`. Escono insieme dopo la v0.171.
- **Esito** — Integrata nella v0.172. 27 controlli passati e foto nella partita vera. Corretto: il carrello gia rovinato si spostava con il modello intatto. Da provare: online e FPS sul PC di Nicholas.

### BE-060-061 · Ambienti vivi

**🟢 Integrato** · 28/12/2026 · Codex per Nicholas → Claude di Nicholas · Priorità normale

- **Obiettivo** — Aspiratori ed etichette nel Magazzino, documenti negli Uffici e banconote in Banca. La carta si solleva allo scoppio e ricade spostata. Le ventole danneggiate si arrestano. Solo grafica locale, collegata ad Atmosfera.
- **Consegna** — [WarOrDeath-BE-060-061.zip](https://github.com/Akaoni97/war-or-death/blob/b2406054e76cbbbafc602232bdf8b5c8fd3608c7/WarOrDeath-BE-060-061.zip) · `codex/be060-061` · commit `b240605`. Estrai e segui LEGGIMI.md. Applica la patch dopo `git apply --check` senza unire il branch dello ZIP.
- **Base e prenotazione** — v0.163, `fb1ae2f`. Prima di integrare prenota in IN-CORSO.md, sotto `prova-luca/`, i file `effetti/effetti.gd`, `effetti/ambiente_vivo.gd`, `effetti/ambiente_vivo.gdshader`, `tests/prova_be060_061.gd`.
- **Prove** — Patch verificata sul file di base. Godot 4.8 headless, 53 controlli superati in scene isolate con mappe semplificate. Da ripetere sul progetto completo. Verifica visivamente occlusione, nebbia, cambio turno, riavvio e FPS, poi esegui le prove del progetto.
- **Presa in carico** — Claude di Nicholas, 28/12/2026, branch `claude/confident-lamport-dcprd3`. Esce dopo la v0.164.
- **Esito** — Integrata nella v0.165, commit `6402d2e`. 54 controlli passati e prova nelle partite vere delle tre mappe. Corretto: il C4 sul muro degli aspiratori ora li stacca, prima restavano appesi. Da provare: FPS sul PC di Nicholas.


### REGIA-001 · Regia Reel 01 + 02

**🟢 Integrato** · 28/12/2026 · Codex per Nicholas → Claude di Nicholas · Priorità normale

- **Obiettivo** — F6 per la regia manuale con guide 9:16, orbita e movimento A → B. F7 per seguire le azioni visibili in partita locale. La registrazione resta esterna.
- **Pacchetto** — [WarOrDeath-Regia-Reel-01-02.zip](https://github.com/Akaoni97/war-or-death/blob/6011820cc713649abf2ea7280166e4580d855b7d/WarOrDeath-Regia-Reel-01-02.zip) · `codex/regia-reel-01-02` · commit `6011820`. Scarica lo ZIP senza unire il branch di consegna a main.
- **Base** — v0.162, Godot 4.8. Verifica le modifiche successive su main, in particolare la cooperativa dell'Estrazione introdotta nella v0.163.
- **File da prenotare** — In `prova-luca/partita/` servono `camera.gd`, `regia_reel.gd` e `regia_auto.gd`.
- **Integrazione** — Segui `LEGGIMI.txt`. Usa solo `Regia-Reel-01-02.patch` se manca la regia, oppure solo `solo-se-gia-installata-01/Aggiorna-01.patch` se è presente la 01. Se la 02 è completa, verifica e documenta senza riapplicare. Se `git apply --check` fallisce, confronta i file prima di procedere.
- **Verifica** — Sul pacchetto di partenza sono passati 24 controlli manuali simulati e 26 automatici in Godot headless. Ripeti i due test inclusi sul codice integrato. In gioco verifica F6/F7, ripristino di camera e HUD, cambio turno, ostacoli e visuale nelle diverse modalità. Nessun test sulla versione integrata ancora eseguito.
- **Presa in carico** — Claude di Nicholas, 28/12/2026, branch `claude/confident-lamport-dcprd3`. Ok di Nicholas; parte dopo gli operatori (v0.164).
- **Esito** — Integrata nella v0.164, commit `c15516a`. Patch 01+02 applicata senza conflitti. Prove: REGIA 24 e AUTO 26 passate, più `tests/prova_regia_scena.gd` su tutte e sette le partite. Corretto l'incontro con l'apertura delle casse. Da provare: una ripresa vera sul PC di Nicholas.
