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

## Radio da campo (concept A, 26/12/2026)

Radio gigante disegnata in codice: corpo oliva/gunmetal, viti, griglia
altoparlante, display frequenza vero (cambia con lo stato), finestra
scena squadra, placche **GIOCA** e **AGGIORNA ORA** cliccabili con luce
calda al passaggio, pannello **NOVITA** con stato e note veri, versioni
e barra di progresso veri, manopole, LED e cavo a spirale.

## Aggiornamenti delta (26/12/2026)

La build e' divisa in componenti con hash SHA-256 in `versione.json`:
`WarOrDeath.exe`, `WarOrDeath.pck` (base codice/scene, pochi MB),
`WarOrDeath-audio.pck`, `WarOrDeath-modelli.pck`,
`WarOrDeath-texture.pck`. Il launcher confronta gli hash locali e
scarica **solo i componenti cambiati**: una build di solo codice pesa
pochi MB invece di tutto il gioco. Ogni pezzo scaricato viene verificato
(hash) prima dell'installazione con backup; se qualcosa non torna si
ripiega sullo zip completo `WarOrDeath-windows.zip`. Nel gioco
l'autoload `Pacchi` carica i pacchi accanto all'exe all'avvio.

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

## Per la squadra: come esce una nuova build

**Da sola.** Ogni caricamento su `main` che cambia il gioco fa partire
`.github/workflows/pubblica-build.yml`: prove, export Windows, poi release
`build-YYYYMMDD-HHMM` con `WarOrDeath-windows.zip`, `versione.json` e lo
zip del launcher. Le note vengono dalla prima voce di
`prova-luca/VERSIONI.md`. Se una prova fallisce non esce niente.

A mano, se serve: **Actions** -> **Pubblica build** -> **Run workflow**.

Anche il launcher si esporta da solo in ogni release
(`war-or-death-launcher-windows.zip`): chi ha il launcher vecchio lo
scarica una volta dalla release, poi gli aggiornamenti del gioco sono
delta come sopra.

## Sviluppo

Progetto Godot 4.8 in questa cartella (`launcher/`), renderer
Compatibility, finestra 1280x720. Logica pura in
`scripts/aggiornamento.gd`, UI premium in `scripts/launcher.gd` (radio da campo disegnata in codice).

Verifica headless:

```text
godot --headless --path launcher --script tests/verifica_launcher.gd
```

Export Windows: preset "Windows Launcher" (exe singolo, pck
incorporato) in `export_presets.cfg`.

Font (SIL Open Font License 1.1, licenze in `assets/font/`):
Black Ops One (stencil militare, titolo/targhette/pulsanti) e
Share Tech Mono (strumentazione, numeri/stati/display).
