#!/usr/bin/env bash
# Controllo della sera: cosa e cambiato su main, chi l'ha chiesto, file toccati, lavori aperti, launcher, sospesi.
# Uso: bash .github/controllo_sera.sh [da quando]   (per esempio "yesterday 20:00"; di base le ultime 24 ore)
set -uo pipefail
cd "$(dirname "$0")/.."
git fetch -q origin main || echo "(GitHub non raggiungibile: dati forse vecchi)"
da=$(git rev-list -1 --before="${1:-24 hours ago}" origin/main); serie="${da:+$da..}origin/main"
echo "== $(git rev-list --no-merges --count "$serie") commit su main (Per: chi ha chiesto il lavoro)"
git log --no-merges --format='  %h  %ad  %<(10,trunc)%(trailers:key=Per,valueonly,separator=%x2C )  %s' --date=format:'%d/%m %H:%M' "$serie"
if [[ -n $da ]]; then
  echo; echo "== file toccati"; git diff --stat=110 "$serie" | tail -40
  via=$(git diff --diff-filter=D --name-only "$serie"); [[ -z $via ]] || { echo; echo "== file eliminati"; echo "$via"; }
fi
echo; echo "== lavori aperti"; git show origin/main:IN-CORSO.md | grep '^| ' | grep -vE '^\| Chi|\| (Fatto|Pausa)' | cut -c1-200 || echo "nessuno"
echo; echo "== launcher"
ultima=$(curl -fsSL -m 20 https://github.com/Akaoni97/war-or-death/releases/latest/download/versione.json 2>/dev/null)
if [[ $ultima =~ \"commit\":\ *\"([0-9a-f]{40})\" ]] && git cat-file -e "${BASH_REMATCH[1]}" 2>/dev/null; then
  c=${BASH_REMATCH[1]}
  if git diff --quiet "$c" origin/main -- prova-luca ':!prova-luca/*.md' ':!prova-luca/strumenti'; then echo "alla pari con main"; else echo "INDIETRO rispetto a main: guardare Actions > Pubblica build"; fi
else echo "non controllato (release non leggibile)"; fi
echo; echo "== in sospeso"; git show origin/main:SOSPESI.md | grep -E '^[0-9]+\. '
