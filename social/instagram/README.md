# WAR OR DEATH — Pipeline Instagram volontaria

Branch dedicato: `instagram/pipeline`. Separato dal gioco: non entra nel
launcher, non blocca merge di gioco, non pubblica nulla da solo.

## Regola madre

**Aperto a tutti, obbligatorio per nessuno.** Nicholas, Luca e ogni IA
(Kael, Claude, Codex, ChatGPT, Morpheus, OpenBot) possono lasciare capture,
note o montaggi se vogliono. Luca e le sue IA non devono farlo per forza;
la libertà totale di Luca sulla repo resta invariata.

**Nessuna pubblicazione, programmazione o modifica social senza ok esplicito
di Nicholas sul singolo contenuto.** Nicholas carica i reel.

## Flusso semplice

1. **Capture**: metti clip/screenshot veri in `inbox/` (media grandi fuori da
   Git se possibile: Drive/chat + nota in `queue/`; in repo solo manifest,
   caption, report e file leggeri approvati).
2. **Manifest**: copia un `queue/R*.json`, cambia testi/build/materiale.
3. **Montaggio automatico**:
   ```bash
   cd social/instagram
   python3 tools/make_reel.py --manifest queue/R1-cover-is-temporary.json \
     --input inbox/R1.mp4 --outdir outputs/R1
   ```
   Produce reel 1080x1920, `cover.jpg`, `caption.txt`, `report.json`.
4. **Controllo**: guarda reel e cover a misura telefono; verifica report
   (crop, scena %, durata, build, audio). `python3 tools/validate.py`.
5. **Approvazione**: Nicholas approva quel singolo reel/caption/cover.
   Solo dopo: stato `pronto` in `queue/queue.json` con
   `nicholas_approved: true`.
6. **Upload**: Nicholas carica. Poi metriche a 48h/7gg in
   `queue/tracking.csv`.

## Cosa c'e

- `PIANO-14-GIORNI.md` — piano approvato da Nicholas il 29/12/2026, 7 reel.
- `queue/queue.json` + `queue.md` — 14 slot, stati
  idea/capture/montaggio/approvazione/pronto/pubblicato/metriche.
- `queue/R*.json` — manifest dei 7 reel (hook EN/IT, caption, cover, hashtag).
- `queue/tracking.csv` — metriche 48h/7 giorni.
- `CAPTURE.md` — Modalita video F8, regia F6/F7, POV F5, shot list.
- `templates/` — feature-drop volontario, caption, checklist qualita.
- `tools/make_reel.py` — automazione reel da manifest + clip/screenshot.
- `tools/wod_editor.py` + `tools/EDITOR-README.md` — editor esistente Kael
  (reel/post/carosello, preset, controllo telefono), integrato senza duplicarlo
  in un secondo editor: `make_reel.py` e la via rapida da manifest,
  `wod_editor.py` resta per post/caroselli e geometrie speciali.
- `tools/validate.py` — validazione coda/manifest/tracking (anche in CI sul
  solo branch social).

## Autori

Gioco: Nicholas + Luca. Piano/pipeline/editor: Kael per Nicholas.
POV v0.182: Nicholas + Claude. Ogni feature-drop dichiara il suo autore:
integrare o montare il lavoro altrui non lo rende proprio.

## CI

Workflow proposto in `tools/instagram-pipeline.yml.proposed`: validazione
leggera solo su branch `instagram/pipeline`, nessuna build gioco e nessuna
pubblicazione. Non installato in `.github/workflows/` in questo pass perche
l'integrazione GitHub ha rifiutato la scrittura workflow (403): attivarlo
richiede un push con permesso workflow o copia manuale approvata.
