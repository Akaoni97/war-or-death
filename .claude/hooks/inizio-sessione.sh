#!/usr/bin/env bash
# Inizio di ogni sessione di Claude Code: dice se si e in pari con main, gli avvisi, chi lavora su cosa e le ultime
# modifiche. Non installa niente e non cambia file: legge soltanto (git fetch a parte).
set -uo pipefail
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
git rev-parse --git-dir >/dev/null 2>&1 || exit 0
echo "== WAR OR DEATH: situazione all'inizio della sessione"
if timeout 20 git fetch -q origin main 2>/dev/null; then
  dietro=$(git rev-list --count HEAD..origin/main)
  if (( dietro > 0 )); then echo "ATTENZIONE: $dietro commit nuovi su main. Prima di lavorare: git fetch origin main && git merge origin/main"; else echo "In pari con main."; fi
  da=origin/main
else
  echo "(GitHub non raggiungibile: quello che segue puo essere vecchio.)"; da=HEAD
fi
leggi() { git show "$da:$1" 2>/dev/null; }
if leggi AVVISI.md | grep -q '^## '; then echo; echo "== AVVISI: se riguardano chi ti parla, dilli subito nella prima risposta"; leggi AVVISI.md | awk '/^## /{on=1} on' | head -30; fi
echo; echo "== Lavori in corso: questi file sono occupati"
leggi IN-CORSO.md | grep '^| ' | grep -vE '^\| Chi|\| (Fatto|Pausa)' | cut -c1-600 || echo "nessuno"
echo; echo "== Ultime modifiche"; leggi MODIFICHE.md | grep '^### 20' | head -5
echo; echo "== In sospeso: $(leggi SOSPESI.md | grep -cE '^[0-9]+\. ') voci in SOSPESI.md"
exit 0
