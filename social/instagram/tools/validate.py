#!/usr/bin/env python3
"""Valida coda/manifest/caption/tracking. Nessuna pubblicazione."""
import csv, json, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
STATUSES = {"idea", "capture", "montaggio", "approvazione", "pronto", "pubblicato", "metriche"}
errors = []

def err(msg): errors.append(msg)

queue_path = ROOT / "queue" / "queue.json"
queue = json.loads(queue_path.read_text(encoding="utf-8"))
items = queue.get("items", [])
if len(items) != 14:
    err(f"queue: attesi 14 slot, trovati {len(items)}")
ids = set()
for it in items:
    if it.get("id") in ids: err(f"queue: id duplicato {it.get('id')}")
    ids.add(it.get("id"))
    if it.get("status") not in STATUSES: err(f"{it.get('id')}: stato non valido {it.get('status')}")
    if it.get("status") in {"pronto", "pubblicato"} and not it.get("nicholas_approved"):
        err(f"{it.get('id')}: pronto/pubblicato senza nicholas_approved=true")

for path in sorted((ROOT / "queue").glob("R*.json")):
    m = json.loads(path.read_text(encoding="utf-8"))
    for key in ("id", "hook_en", "hook_it", "body_en", "body_it", "caption_en", "caption_it",
                "question_en", "question_it", "cover_text", "build", "source_type", "hashtags"):
        if not m.get(key): err(f"{path.name}: manca {key}")
    if not (3 <= len(m.get("hashtags", [])) <= 5):
        err(f"{path.name}: hashtag devono essere 3-5")
    caption_len = sum(len(str(m.get(k, ""))) for k in
                      ("hook_en", "hook_it", "caption_en", "caption_it", "question_en", "question_it"))
    if caption_len > 2000: err(f"{path.name}: caption troppo lunga ({caption_len})")
    if len(str(m.get("cover_text", "")).split()) > 4:
        err(f"{path.name}: cover oltre 4 parole")

tracking = ROOT / "queue" / "tracking.csv"
with tracking.open(newline="", encoding="utf-8") as f:
    rows = list(csv.reader(f))
expected = ["date_time", "reel_id", "format", "build", "views_48h", "views_7d",
            "avg_watch_retention", "likes", "comments", "shares", "saves",
            "follows", "profile_visits", "decision"]
if not rows or rows[0] != expected:
    err("tracking.csv: intestazione diversa dallo schema")

for name in ("README.md", "PIANO-14-GIORNI.md", "CAPTURE.md",
             "templates/feature-drop.md", "templates/caption.md",
             "templates/checklist.md", "tools/make_reel.py"):
    if not (ROOT / name).exists(): err(f"manca {name}")

if errors:
    print("VALIDAZIONE FALLITA")
    for e in errors: print("-", e)
    sys.exit(1)
print(f"OK: {len(items)} slot, {len(list((ROOT/'queue').glob('R*.json')))} manifest reel, tracking e template validi.")
