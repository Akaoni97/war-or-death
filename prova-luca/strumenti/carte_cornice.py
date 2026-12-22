"""Cornice, retro e fondo delle carte: metallo verniciato consumato, fatto da codice. Uso: python carte_cornice.py CARTELLA_USCITA"""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import os
OUT = sys.argv[1]; W, H, K = 300, 424, 2; w, h = W * K, H * K; rg = np.random.default_rng(7)
def rumore(s, ott=5):
    a = np.zeros((h, w)); p = 1.0
    for o in range(ott):
        n = max(2, int(s * 2 ** o)); im = Image.fromarray((rg.random((int(n * h / w) + 2, n + 2)) * 255).astype("u1")).resize((w, h), Image.BICUBIC); a += np.asarray(im) / 255 * p; p *= .55
    return (a - a.min()) / (a.max() - a.min())
def masch(f, sf=0):
    im = Image.new("L", (w, h), 0); f(ImageDraw.Draw(im)); return np.asarray(im.filter(ImageFilter.GaussianBlur(sf)) if sf else im) / 255.0
def rr(d, x0, y0, x1, y1, r, v=255): d.rounded_rectangle((x0 * K, y0 * K, x1 * K - 1, y1 * K - 1), r * K, fill=v)
def rilievo(alt, forza=1.0):   # luce dall'alto a sinistra
    gy, gx = np.gradient(np.asarray(Image.fromarray((alt * 255).astype("u1")).filter(ImageFilter.GaussianBlur(1.4))) / 255.0); return np.clip(-(gx + gy * 1.4) * forza, -1, 1)
def lamiera(colore, foro=True):
    fuori = masch(lambda d: rr(d, 0, 0, W, H, 15)); alt = masch(lambda d: rr(d, 4, 4, W - 4, H - 4, 12)) * .5
    n1, n2, n3 = rumore(5), rumore(40, 3), rumore(3, 7)
    pan = masch(lambda d: rr(d, 8, 8, W - 8, H - 8, 9)) if foro == "sottile" else masch(lambda d: rr(d, 16, 16, W - 16, H - 16, 7)); alt = alt + (1 - pan) * .35
    base = np.array(colore)[None, None] * (.72 + .4 * n1[..., None]) * (.93 + .14 * n2[..., None]); L = rilievo(alt, 2.6)
    # vernice saltata su bordi e macchie
    bordo = np.clip(1 - np.asarray(Image.fromarray(((fuori * (1 - pan)) * 255).astype("u1")).filter(ImageFilter.GaussianBlur(5))) / 255 * 1.25, 0, 1); via = np.clip((bordo * .75 + n3 * .55 - .58) * 6, 0, 1) * (1 - pan)
    met = np.array([.47, .47, .45])[None, None] * (.55 + .6 * n2[..., None]); c = base * (1 - via[..., None]) + met * via[..., None]
    c = c * (1 + L[..., None] * .9) + np.clip(L, 0, 1)[..., None] * .10
    graffi = Image.new("L", (w, h), 0); d = ImageDraw.Draw(graffi)
    for i in range(46): x, y = rg.uniform(0, w), rg.uniform(0, h); a = rg.normal(.6, .5); l = rg.uniform(10, 90); d.line((x, y, x + l * np.cos(a), y + l * np.sin(a)), fill=int(rg.uniform(40, 130)), width=1)
    c += (np.asarray(graffi) / 255 * (1 - pan))[..., None] * .35
    return c, fuori, pan, L
def vite(im, x, y, a):
    d = ImageDraw.Draw(im); r = 5.2 * K; x *= K; y *= K; d.ellipse((x - r - 2, y - r - 1, x + r + 2, y + r + 3), fill=(8, 9, 9, 255)); d.ellipse((x - r, y - r, x + r, y + r), fill=(104, 104, 98, 255)); d.ellipse((x - r + 2, y - r + 3, x + r - 1, y + r), fill=(78, 78, 74, 255)); dx, dy = np.cos(a) * r * .75, np.sin(a) * r * .75; d.line((x - dx, y - dy, x + dx, y + dy), fill=(18, 18, 18, 255), width=3)
def salva(c, a, nome, viti=True):
    im = Image.fromarray((np.clip(np.dstack([c, a]), 0, 1) * 255).astype("u1"), "RGBA")
    if viti:
        for i, (x, y) in enumerate(((11, 11), (W - 11, 11), (11, H - 11), (W - 11, H - 11))): vite(im, x, y, .5 + i * 1.3)
    im.save(os.path.join(OUT, nome), optimize=True); return im
# cornice: bordo sottile, tutto il resto e illustrazione; in basso un velo scuro regge le scritte
c, fuori, pan, L = lamiera((.17, .18, .17), "sottile"); fin = masch(lambda d: rr(d, 8, 8, W - 8, H - 8, 9))
y = np.arange(h)[:, None] / K; velo = np.clip((y - 205) / 95, 0, 1); velo = velo * velo * (3 - 2 * velo) * .93; alto = np.clip(1 - y / 70, 0, 1) ** 1.5 * .5
ombra = np.clip(np.asarray(Image.fromarray(((1 - fin) * 255).astype("u1")).filter(ImageFilter.GaussianBlur(10))) / 255 * 1.2 - .05, 0, 1) * .8
a = fuori * (1 - fin) + fin * np.maximum(np.maximum(ombra, velo), alto); c = c * (1 - fin[..., None]) + np.array([.018, .024, .032]) * fin[..., None]; salva(c, a, "cornice.png", False)
# retro: stella e scritta a stampino
c, fuori, pan, L = lamiera((.19, .21, .14), False); im = Image.new("L", (w, h), 0); d = ImageDraw.Draw(im); cx, cy = w / 2, h * .41; R = 88 * K
d.ellipse((cx - R, cy - R, cx + R, cy + R), outline=255, width=9 * K); st = []
for i in range(10): an = -np.pi / 2 + i * np.pi / 5; q = (R * .74) if i % 2 == 0 else R * .29; st.append((cx + q * np.cos(an), cy + q * np.sin(an)))
d.polygon(st, fill=255); f = ImageFont.truetype(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../interfaccia/font/BlackOpsOne-Regular.ttf"), 35 * K); d.text((cx, h * .72), "WAR", font=f, fill=255, anchor="mm"); d.text((cx, h * .80), "OR DEATH", font=f, fill=255, anchor="mm")
v = np.asarray(im.filter(ImageFilter.GaussianBlur(.8))) / 255 * np.clip((rumore(9, 6) - .22) * 6, 0, 1) * .85; c = c * (1 - v[..., None]) + np.array([.80, .56, .20]) * (.8 + .3 * rumore(30)[..., None]) * v[..., None]; salva(c, fuori, "retro.png")
