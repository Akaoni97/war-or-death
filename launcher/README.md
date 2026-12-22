# WAR OR DEATH - Launcher autoaggiornante

Launcher premium per Windows: Nicholas e Luca lo tengono sul desktop,
lui controlla GitHub, scarica l'ultima build se e' cambiata e lancia
il gioco. Niente piu' zip scaricati a mano.

## Per chi gioca (Nicholas e Luca)

1. Estrai `war-or-death-launcher-windows.zip` in una cartella tua
   (per esempio `Documenti\WAR OR DEATH`).
2. Doppio click su `WarOrDeath-Launcher.exe`.
3. La prima volta scarica il gioco da solo (serve internet).
   Le volte dopo: se c'e' una build nuova te la propone con
   **AGGIORNA ORA**, altrimenti premi **GIOCA** e via.
4. Se sei offline ma il gioco e' gia' installato, **GIOCA**
   funziona lo stesso.
5. Per averlo sul desktop: tasto destro sull'exe del launcher ->
   Invia a -> Desktop (crea collegamento).

Il gioco vive nella cartella `gioco\` accanto al launcher.
Niente installazione, niente admin, niente registro di sistema:
per disinstallare tutto, cancella la cartella.

## Immagine interattiva (22/12/2026)

Arte approvata da Nicholas a tutto schermo (`assets/launcher-interattivo.jpg`,
immagine intera senza ritagli): le placche **GIOCA** e **AGGIORNA ORA**
disegnate sono i pulsanti veri (zone cliccabili invisibili sopra, luce
calda al passaggio del mouse, placca spenta quando disabilitata).
Versioni, stato e note della build sono testi veri nel pannello note
disegnato; la barra di progresso vera copre i numeri finti dell'immagine.
Finestra con aspect `keep`: le zone restano allineate a ogni dimensione.

## Come funziona

- Canale aggiornamenti: **GitHub Releases** della repo pubblica
  `Akaoni97/war-or-death` (niente token: la repo e' pubblica).
- All'avvio il launcher chiama `releases/latest`, confronta il tag
  (`build-YYYYMMDD-HHMM`) con `gioco/versione.json` e, se la release
  e' piu' nuova, la propone/scarica con barra di progresso,
  percentuale e velocita'.
- Il download va in `gioco/.download.zip`, viene estratto in una
  cartella di staging e verificato (deve contenere `WarOrDeath.exe`)
  prima di sostituire la build attuale, che resta come backup finche'
  l'installazione non e' riuscita. Se qualcosa fallisce a meta',
  la build precedente resta giocabile. Mai downgrade.
- **GIOCA** avvia `gioco/WarOrDeath.exe` e chiude il launcher.

## Per la squadra: pubblicare una nuova build

Ogni merge importante in `main` puo' diventare un aggiornamento
automatico per Nicholas e Luca:

1. Esporta il gioco Windows da `prova-luca/` su `main` aggiornato
   (Godot 4.8, preset Windows, exe + pck).
2. Zippa exe e pck come **`WarOrDeath-windows.zip`** (file alla
   radice dello zip, niente cartelle sopra).
3. Prepara **`versione.json`**:
   `{"tag": "build-YYYYMMDD-HHMM", "commit": "<sha main>", "data": "<ISO>", "note": "<novita' brevi>"}`
4. Crea una GitHub Release con tag **`build-YYYYMMDD-HHMM`**
   (data/ora Italia), titolo leggibile, note di versione in italiano
   (sono quelle che il launcher mostra nel pannello) e allega
   `WarOrDeath-windows.zip` + `versione.json`.
5. Fatto: al prossimo avvio, i launcher di Nicholas e Luca vedono
   la build nuova. La pubblicazione di una release richiede sempre
   l'ok esplicito di Nicholas (regola 5 di REGOLE.md).

Il launcher stesso si aggiorna raramente e a mano (nuovo zip del
launcher): la logica di aggiornamento del gioco non dipende da lui.

### Con il pulsante

Su GitHub: **Actions** -> **Pubblica build** -> **Run workflow**, scrivi le
novita' e conferma. Fa da solo i passi 1-4 partendo da `main`: prima
esegue le prove del gioco e, se una fallisce, non pubblica niente.
Parte solo a mano, mai a ogni merge: chi lo preme ha l'ok del proprio
referente (regola 5). File: `.github/workflows/pubblica-build.yml`,
`.github/crea_build.sh`, `prova-luca/export_presets.cfg`.

## Sviluppo

Progetto Godot 4.8 in questa cartella (`launcher/`), renderer
Compatibility, finestra 1280x720. Logica pura in
`scripts/aggiornamento.gd`, UI premium in `scripts/launcher.gd`
(sfondo vivo disegnato in codice: diorama notturno blu/arancione,
lampioni, polvere alla deriva).

Verifica headless:

```text
godot --headless --path launcher --script tests/verifica_launcher.gd
```

Export Windows: preset "Windows Launcher" (exe singolo, pck
incorporato) in `export_presets.cfg`.

Font (SIL Open Font License 1.1, licenze in `assets/font/`):
Black Ops One (stencil militare, titolo/targhette/pulsanti) e
Share Tech Mono (strumentazione, numeri/stati/display).
