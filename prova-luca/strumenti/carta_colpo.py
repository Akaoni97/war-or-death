"""SUPERATO dalla v0.137: l'immagine vera esce da carte_arte2.py.
L'immagine della carta COLPO SPECIALE: tre colpi da quaranta stilizzati su fondo scuro. Provvisoria, finche Nicholas non ne fa una sua.
Uso: python carta_colpo.py FILE_USCITA"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
L, A, K = 600, 848, 2
im = Image.new("RGB", (L * K, A * K), (9, 10, 12)); luce = Image.new("RGB", im.size); d = ImageDraw.Draw(im); g = ImageDraw.Draw(luce)
for i in range(-A, L, 46): d.line([(i * K, A * K), ((i + A) * K, 0)], fill=(15, 17, 20), width=9 * K)
def colpo(cx, cy, s, col):
    r = 62 * s; scuro = tuple(int(c * .45) for c in col); f = lambda x, y: ((cx + x * s) * K, (cy + y * s) * K)
    g.ellipse([f(-120, -230)[0], f(0, -230)[1], f(120, 0)[0], f(0, 150)[1]], fill=tuple(int(c * .55) for c in col))
    ogiva = [f(-62, 0), f(-62, -60)] + [f(-62 * np.cos(t), -60 - 120 * np.sin(t)) for t in np.linspace(0, np.pi, 30)] + [f(62, 0)]
    d.polygon(ogiva, fill=col); d.polygon([f(8, 0), f(8, -178)] + [f(62 * np.cos(t), -60 - 120 * np.sin(t)) for t in np.linspace(np.pi / 2 - .1, 0, 16)] + [f(62, 0)], fill=scuro)
    d.rectangle([f(-68, 6), f(68, 30)], fill=(58, 48, 30)); d.rectangle([f(-62, 34), f(62, 178)], fill=(176, 136, 62)); d.rectangle([f(14, 34), f(62, 178)], fill=(104, 78, 34)); d.rectangle([f(-72, 178), f(72, 196)], fill=(140, 106, 46)); d.rectangle([f(-62, 78), f(62, 90)], fill=tuple(int(c * .8) for c in col))
colpo(150, 400, .92, (255, 82, 30)); colpo(450, 400, .92, (158, 217, 255)); colpo(300, 350, 1.22, (255, 158, 51))
im = Image.fromarray(np.clip(np.asarray(im, float) + np.asarray(luce.filter(ImageFilter.GaussianBlur(70 * K)), float) * .45, 0, 255).astype("uint8"))
im.resize((640, 904), Image.LANCZOS).save(sys.argv[1], quality=88)
