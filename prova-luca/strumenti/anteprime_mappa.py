#!/usr/bin/env python3
"""Genera interfaccia/anteprime_mappa.gd dalle schermate vere delle mappe.

Uso: python3 strumenti/anteprime_mappa.py MAGAZZINO.png SUPERMERCATO.png UFFICI.png FAVELA.png TRINCEE.png OSPEDALE.png CITTA.png CITTADINA.png
     python3 strumenti/anteprime_mappa.py --solo supermercato SCHERMATA.png   (rifa solo quella, le altre restano)
Le anteprime sono JPG 720x402 codificate base64 dentro uno script: cosi
viaggiano come testo (il connettore GitHub accetta solo UTF-8) ed entrano
nell'esportazione come ogni altro script, senza file binari separati.
"""
import base64
import io
import sys
from pathlib import Path

from PIL import Image, ImageEnhance

# id, ritaglio in frazioni (x0, y0, x1, y1), luminosita
MAPPE = [
    ("magazzino", (0.055, 0.005, 0.985, 0.93), 1.05),
    ("supermercato", (0.10, 0.0, 1.0, 0.90), 1.10),
    ("uffici", (0.0, 0.02, 1.0, 1.0), 1.0),
    ("favela", (0.03, 0.03, 0.97, 0.97), 1.0),
    ("trincee", (0.03, 0.03, 0.97, 0.97), 1.0),
    ("ospedale", (0.07, 0.06, 0.93, 0.92), 1.18),
    ("citta", (0.135, 0.08, 0.885, 0.84), 1.80),
    ("tavola", (0.06, 0.03, 0.97, 0.80), 1.12),
]


def anteprima(path: str, ritaglio, luce: float) -> str:
    im = Image.open(path).convert("RGB")
    w, h = im.size
    box = (int(ritaglio[0] * w), int(ritaglio[1] * h),
           int(ritaglio[2] * w), int(ritaglio[3] * h))
    im = im.crop(box).resize((720, 402), Image.LANCZOS)
    im = ImageEnhance.Brightness(im).enhance(luce)
    im = ImageEnhance.Color(im).enhance(1.08)
    buf = io.BytesIO()
    im.save(buf, "JPEG", quality=72, optimize=True)
    return base64.b64encode(buf.getvalue()).decode()


def blocco(mid: str, b64: str) -> list:
    righe = [f'\t"{mid}": (']
    for i in range(0, len(b64), 100):
        fine = ")," if i + 100 >= len(b64) else " +"
        righe.append(f'\t\t"{b64[i:i + 100]}"{fine}')
    return righe


DEST = Path(__file__).resolve().parent.parent / "interfaccia" / "anteprime_mappa.gd"


def solo(mid: str, path: str) -> None:
    ritaglio, luce = next(m[1:] for m in MAPPE if m[0] == mid)
    righe = DEST.read_text(encoding="utf-8").split("\n")
    if f'\t"{mid}": (' in righe:
        i = righe.index(f'\t"{mid}": (')
        del righe[i:next(k for k in range(i, len(righe)) if righe[k].endswith('"),')) + 1]
    fine = righe.index("}")
    righe[fine:fine] = blocco(mid, anteprima(path, ritaglio, luce))
    DEST.write_text("\n".join(righe), encoding="utf-8")
    print("scritto", DEST, DEST.stat().st_size, "byte")


def main() -> None:
    if len(sys.argv) == 4 and sys.argv[1] == "--solo":
        solo(sys.argv[2], sys.argv[3])
        return
    if len(sys.argv) != len(MAPPE) + 1:
        raise SystemExit(__doc__)
    righe = [
        "class_name AnteprimeMappa",
        "extends RefCounted",
        "## Anteprime delle mappe per la selezione da menu: schermate vere del",
        "## gioco, JPG 720x402 codificate base64 (testo: viaggia col codice ed entra",
        "## nell'esportazione). Rigenerare con strumenti/anteprime_mappa.py.",
        "",
        "const DATI := {",
    ]
    for (mid, ritaglio, luce), path in zip(MAPPE, sys.argv[1:]):
        righe += blocco(mid, anteprima(path, ritaglio, luce))
    righe += [
        "}",
        "",
        "",
        "static func texture(id: String) -> ImageTexture:",
        "\tvar img := Image.new()",
        "\tvar err := img.load_jpg_from_buffer(Marshalls.base64_to_raw(DATI.get(id, \"\")))",
        "\tif err != OK:",
        "\t\tpush_warning(\"Anteprima mappa mancante: \" + id)",
        "\t\treturn null",
        "\treturn ImageTexture.create_from_image(img)",
        "",
    ]
    DEST.write_text("\n".join(righe), encoding="utf-8")
    print("scritto", DEST, DEST.stat().st_size, "byte")


if __name__ == "__main__":
    main()
