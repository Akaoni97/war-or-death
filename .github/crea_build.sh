#!/usr/bin/env bash
# Prova il gioco e crea build/WarOrDeath-windows.zip e build/versione.json.
# Vuole GODOT (eseguibile Godot 4.8). NOTE = novita per il launcher; se manca, la prima voce di
# prova-luca/VERSIONI.md. Se una prova fallisce si ferma.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${GODOT:?}"
if [[ -z ${NOTE:-} ]]; then
  # titolo e punti della versione piu recente, senza markdown, corti: il pannello del launcher e piccolo
  NOTE=$(awk '/^## /{if(n++)exit; sub(/^## /,""); print; next} n && NF' prova-luca/VERSIONI.md | tr -d '*`')
  (( ${#NOTE} <= 420 )) || NOTE="${NOTE:0:417}..."
fi
rm -rf build; mkdir -p build/prove build/gioco

timeout 300 "$GODOT" --headless --path prova-luca --import > build/prove/import.txt 2>&1

prova() {
  local uscita=build/prove/$(basename "$1").txt
  if timeout 300 "$GODOT" --headless --path prova-luca -s "res://$1" > "$uscita" 2>&1 && ! grep -qE "SCRIPT ERROR|^ERRORE" "$uscita"; then
    echo "OK      $1"
  else
    echo "FALLITA $1"; grep -E "^ERRORE|SCRIPT ERROR" -A2 "$uscita" | head -30; echo "--- ultime righe"; tail -30 "$uscita"; return 1
  fi
}
# prova_comandi vuole una finestra vera: si fa a mano
PROVE=(); for f in prova-luca/tests/prova_*.gd; do
  [[ $f == *prova_comandi.gd ]] || PROVE+=("${f#prova-luca/}")
done
# tre alla volta; xargs non vede le funzioni, quindi attese a mano
esito=0; in_corso=()
for p in "${PROVE[@]}"; do
  prova "$p" & in_corso+=($!)
  if (( ${#in_corso[@]} == 3 )); then wait "${in_corso[0]}" || esito=1; in_corso=("${in_corso[@]:1}"); fi
done
for pid in "${in_corso[@]}"; do wait "$pid" || esito=1; done
(( esito == 0 )) || { echo "Prove fallite: non si pubblica niente."; exit 1; }

"$GODOT" --headless --path prova-luca --export-release Windows "$PWD/build/gioco/WarOrDeath.exe" > build/prove/export.txt 2>&1 || { tail -30 build/prove/export.txt; exit 1; }
test -s build/gioco/WarOrDeath.exe && test -s build/gioco/WarOrDeath.pck
# Aggiornamenti delta: il pck si divide in base/audio/modelli/texture e il
# launcher scarica solo i componenti cambiati (hash nel manifest sotto).
python3 .github/dividi_pck.py build/gioco
for pacco in WarOrDeath-audio.pck WarOrDeath-modelli.pck WarOrDeath-texture.pck; do
  test -s "build/gioco/$pacco"
done
(cd build/gioco && zip -q ../WarOrDeath-windows.zip WarOrDeath.exe WarOrDeath.pck WarOrDeath-audio.pck WarOrDeath-modelli.pck WarOrDeath-texture.pck)
cp build/gioco/WarOrDeath.exe build/gioco/WarOrDeath.pck build/gioco/WarOrDeath-audio.pck build/gioco/WarOrDeath-modelli.pck build/gioco/WarOrDeath-texture.pck build/
# Anche il launcher si esporta da solo: niente piu' zip copiato dalla release prima.
"$GODOT" --headless --path launcher --import > build/prove/import-launcher.txt 2>&1
timeout 120 "$GODOT" --headless --path launcher -s tests/verifica_launcher.gd > build/prove/verifica-launcher.txt 2>&1 || { cat build/prove/verifica-launcher.txt; exit 1; }
mkdir -p build/launcher
"$GODOT" --headless --path launcher --export-release "Windows Launcher" "$PWD/build/launcher/WarOrDeath-Launcher.exe" > build/prove/export-launcher.txt 2>&1 || { tail -30 build/prove/export-launcher.txt; exit 1; }
test -s build/launcher/WarOrDeath-Launcher.exe
(cd build/launcher && zip -q ../war-or-death-launcher-windows.zip WarOrDeath-Launcher.exe)
export TZ=Europe/Rome
COMPONENTI=$(for f in WarOrDeath.exe WarOrDeath.pck WarOrDeath-audio.pck WarOrDeath-modelli.pck WarOrDeath-texture.pck; do
  jq -n --arg nome "$f" --arg sha256 "$(sha256sum "build/$f" | cut -d' ' -f1)" --argjson dimensione "$(stat -c%s "build/$f")" \
    '{nome: $nome, sha256: $sha256, dimensione: $dimensione}'
done | jq -s .)
jq -n --arg tag "build-$(date +%Y%m%d-%H%M)" --arg commit "$(git rev-parse HEAD)" --arg data "$(date -Iseconds)" --arg note "$NOTE" --argjson componenti "$COMPONENTI" \
  '{tag: $tag, commit: $commit, data: $data, note: $note, componenti: $componenti}' > build/versione.json
cat build/versione.json
