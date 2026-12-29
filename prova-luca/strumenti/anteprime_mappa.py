#!/usr/bin/env python3
"""Genera interfaccia/anteprime/*.jpg dalle schermate vere delle mappe.

Le schermate delle sei mappe del menu le scatta strumenti/scatta_mappe.gd, gia inquadrate.

Uso: python3 strumenti/anteprime_mappa.py MAGAZZINO.png SUPERMERCATO.png UFFICI.png FAVELA.png TRINCEE.png OSPEDALE.png CITTA.png CITTADINA.png
     python3 strumenti/anteprime_mappa.py --solo supermercato SCHERMATA.png   (rifa solo quella, le altre restano)
Le anteprime sono JPG 720x402, un file per mappa. Non rimetterle come testo
dentro uno script: Godot usava 2 GB di memoria per leggerlo, a ogni avvio.
"""
import sys
from pathlib import Path

from PIL import Image, ImageEnhance

# id, ritaglio in frazioni (x0, y0, x1, y1), luminosita
MAPPE = [
    ("magazzino", (0.13, 0.10, 0.87, 0.84), 1.05),
    ("supermercato", (0.13, 0.10, 0.87, 0.84), 1.10),
    ("uffici", (0.13, 0.10, 0.87, 0.84), 1.0),
    ("favela", (0.13, 0.10, 0.87, 0.84), 1.0),
    ("trincee", (0.13, 0.10, 0.87, 0.84), 1.0),
    ("ospedale", (0.13, 0.10, 0.87, 0.84), 1.15),
    ("citta", (0.135, 0.08, 0.885, 0.84), 1.80),
    ("tavola", (0.06, 0.03, 0.97, 0.80), 1.12),
]
# le mappe della Sopravvivenza zombie (CampiZombie) e i colpi del Bottino (Rapine): solo con --solo
NOTTI = [("notte_supermercato", (0.13, 0.13, 0.87, 0.87), 1.10), ("notte_presidio", (0.10, 0.0, 0.90, 0.80), 1.15), ("notte_campagna", (0.08, 0.07, 0.92, 0.90), 1.0),
         ("negozietto", (0.13, 0.10, 0.87, 0.84), 1.25), ("supercolpo", (0.13, 0.10, 0.87, 0.84), 1.25)]


DEST = Path(__file__).resolve().parent.parent / "interfaccia" / "anteprime"


def anteprima(mid: str, path: str, ritaglio, luce: float) -> None:
    im = Image.open(path).convert("RGB")
    w, h = im.size
    box = (int(ritaglio[0] * w), int(ritaglio[1] * h),
           int(ritaglio[2] * w), int(ritaglio[3] * h))
    im = im.crop(box).resize((720, 402), Image.LANCZOS)
    im = ImageEnhance.Brightness(im).enhance(luce)
    im = ImageEnhance.Color(im).enhance(1.08)
    DEST.mkdir(exist_ok=True)
    im.save(DEST / f"{mid}.jpg", "JPEG", quality=72, optimize=True)
    print("scritto", DEST / f"{mid}.jpg")


def main() -> None:
    if len(sys.argv) == 4 and sys.argv[1] == "--solo":
        anteprima(sys.argv[2], sys.argv[3], *next(m[1:] for m in MAPPE + NOTTI if m[0] == sys.argv[2]))
        return
    if len(sys.argv) != len(MAPPE) + 1:
        raise SystemExit(__doc__)
    for (mid, ritaglio, luce), path in zip(MAPPE, sys.argv[1:]):
        anteprima(mid, path, ritaglio, luce)


if __name__ == "__main__":
    main()
