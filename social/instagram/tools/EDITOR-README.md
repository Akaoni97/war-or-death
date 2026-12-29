# Editor reel/screenshot WAR OR DEATH — strumento delle IA

Ordine di Nicholas, 28/12/2026: editor esterno nostro per massima qualità e
precisione nei reel/post Instagram @warordeath_. **Niente pubblicazione
automatica: carica sempre Nicholas**, dopo il suo ok sul singolo pezzo.

Un solo file: `wod_editor.py` (Python 3 + Pillow + ffmpeg/ffprobe, già sul VM).
Nessuna dipendenza da installare. Font: Noto Sans Condensed di sistema.

## Regole incorporate (skill `gameplay_clip_production`)

- Scena protagonista, banner premium militare sottile (oliva/carbone/ambra,
  hazard, rivetti, mirini, linea ECG), bande sfocate dalla stessa scena.
- Inglese grande, italiano piccolo sotto, testo sempre fuori dalla scena.
- Scena intera di default; crop solo esplicito e **dichiarato nel report**
  (px tagliati a sinistra/destra). Mai zoom/pan nascosti.
- Schiarita solo con parametri dichiarati nel report; mai luce inventata.
- Audio originale mantenuto; solo volume con limiter, dichiarato.
- Ogni output produce: file finale, `-caption.txt` copiabile EN/IT,
  `-report.json` (build/crop/schiarita/quota scena) e
  `-controllo-telefono.jpg` (frame a 360px con zone UI Instagram in rosso:
  alto, caption in basso, colonna pulsanti destra nei reel).
  **Guardare sempre il controllo a misura telefono prima di consegnare.**

## Comandi

Dalla cartella `workspace/war-or-death-instagram/editor/`:

### Reel 1080×1920 da video

```bash
python3 wod_editor.py reel --preset reel-colpo --crop-x-frac 0.458 \
  --input <video.mp4> --out <reel.mp4> --cover-at 7 \
  --body-en "..." --body-it "..."
```

### Post 1080×1080 da screenshot

```bash
python3 wod_editor.py post --preset post-menu \
  --input <screenshot.png> --out <post.jpg> \
  --gamma 1.18 --brightness 0.05 --saturation 1.03 \
  --build-note "Menus from build v0.159." \
  --body-en "..." --body-it "..."
```

### Carosello (slide numerate 1/N + contact sheet + caption unica)

```bash
python3 wod_editor.py carosello --preset carosello --outdir <cartella> \
  --gamma 1.18 --brightness 0.05 --saturation 1.03 \
  --build-note "Menus from build v0.159." \
  --hook-en "..." --hook-it "..." \
  --item "img1.png|HOOK EN|Hook IT" \
  --item "img2.png|HOOK EN|Hook IT"
```

## Preset salvati

| Preset | Uso | Scena | Crop |
|---|---|---|---|
| `reel-colpo` | reel gameplay, scena grande | 1080×972 = 50,6% altezza | centrale minimo per la scena (`auto-scene`), hook ONE SHOT. ONE TURN. |
| `post-menu` | post da screenshot menu | intera 16:9 = 56,1% altezza | nessuno |
| `carosello` | più screenshot numerati | come post-menu | nessuno |

## Opzioni utili

- `--hook-en/--hook-it/--tag` testi; il font si restringe da solo se lungo.
- `--crop none|auto-scene`, `--crop-rect x,y,w,h` (px sorgente),
  `--crop-x-frac 0..1` sposta il crop auto (0,5 = centro; 0,458 = il
  taglio approvato del colpo decisivo: x=219 su 1280).
- `--scene-h/--scene-y` geometria scena esplicita.
- `--gamma/--brightness/--saturation` schiarita (neutri: 1.0/0.0/1.0;
  menu v0.159 approvati: 1.18/0.05/1.03).
- `--audio-gain-db` (default +3 con limiter), `--no-audio`, `--cover-at <s>`.
- `--body-en/--body-it/--build-note/--hashtags` campi caption;
  `--no-caption` per saltarla.

## Esempi veri in `esempi/` (generati e verificati il 28/12/2026)

- `reel-colpo-editor.mp4` dal video di Nicholas: 1080×1920, 12,37s, 30fps,
  H.264 CRF17 + AAC, scena 50,6%, crop x=219 w=800 dichiarato, audio
  originale +3dB limiter, copertina a 7s, caption e controllo telefono.
- `post-menu-editor.jpg` da `menu-screenshot-v159/01-radio-menu-pulito.png`:
  scena intera, schiarita 1.18/0.05/1.03 dichiarata.
- `carosello-menu/` 3 slide numerate + contact sheet + caption.

## Limiti onesti

- Non cattura dal gioco: per screenshot/video veri servono la build attuale
  (dichiararla sempre, es. `--build-note`) o le registrazioni di Nicholas.
  La regia in-game F6/F7 di Codex (REGIA-001) è complementare, non sostituita.
- Non taglia i tempi morti né monta più clip: un video in, un reel out,
  durata invariata. Per tagli temporali serve un pass ffmpeg a parte.
- Testi su una riga: hook lunghi si restringono, non vanno a capo.
- Le guide UI Instagram sono approssimate (variano per dispositivo/app):
  il controllo a 360px va comunque guardato da un umano/IA prima di consegnare.
- Render reel `preset slow` CRF17: circa 1 minuto per 12s sul VM.
  Qualità massima voluta; non abbassarla senza dirlo.
