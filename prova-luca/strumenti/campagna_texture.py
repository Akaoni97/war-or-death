"""Insegne, cartelli e scritte della campagna zombie: python strumenti/campagna_texture.py (serve Pillow). Scrive effetti/texture/campagna.png, 1024x1024, quarti da 256."""
import random
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont
Q = Path(__file__).resolve().parent.parent; F = Q / 'interfaccia/font'; random.seed(1228)
def car(n, c): return ImageFont.truetype(str(F / n), c)
ANTON, TEKO, MANO, BLOCCO = 'anton-400.woff2', 'teko-700.woff2', 'covered-by-your-grace-400.woff2', 'stick-no-bills-800.woff2'
A = Image.new('RGBA', (1024, 1024), (0, 0, 0, 0))

def grana(w, h, k):
    n = Image.new('L', (max(2, w // k), max(2, h // k))); n.putdata([random.randint(0, 255) for _ in range(n.width * n.height)]); return n.resize((w, h), Image.BICUBIC)

def vecchio(im, quanto=0.35):
    """Sporco e scrostato, mai uguale."""
    w, h = im.size; m = ImageChops.multiply(grana(w, h, 40), Image.new('L', (w, h), 255)); r, g, b, a = im.split()
    s = m.point(lambda v: int(255 - quanto * max(0, 150 - v) * 1.7)); r, g, b = [ImageChops.multiply(x, s) for x in (r, g, b)]
    buchi = grana(w, h, 9).point(lambda v: 0 if v > 240 else 255).filter(ImageFilter.GaussianBlur(1)); return Image.merge('RGBA', (r, g, b, ImageChops.multiply(a, buchi)))

def testo(d, w, h, s, f, corpo, col, y=None):
    c = car(f, corpo)
    while c.getlength(s) > w - 40: corpo -= 2; c = car(f, corpo)
    x0, y0, x1, y1 = d.textbbox((0, 0), s, font=c); d.text(((w - x1 - x0) / 2, (h - y1 - y0) / 2 if y is None else y - y0), s, font=c, fill=col)

def insegna(p, w, h, s, f, fondo, col, bordo):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.rounded_rectangle((2, 2, w - 3, h - 3), 12, fondo); d.rounded_rectangle((11, 11, w - 12, h - 12), 8, outline=bordo, width=4)
    testo(d, w, h, s, f, int(h * 0.74), col); A.paste(vecchio(im), p)

insegna((0, 0), 512, 128, 'BAR DELLA PIAZZA', ANTON, (70, 14, 12, 255), (255, 214, 150, 255), (255, 120, 70, 255))
insegna((512, 0), 512, 128, 'FERRAMENTA', TEKO, (22, 58, 40, 255), (240, 226, 190, 255), (200, 170, 90, 255))
insegna((0, 128), 512, 128, 'LAVANDERIA', TEKO, (24, 62, 104, 255), (232, 240, 246, 255), (130, 190, 230, 255))
# il cartello stradale: verde non serve, in citta e blu
im = Image.new('RGBA', (512, 128), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.rounded_rectangle((2, 2, 509, 125), 14, (22, 70, 150, 255)); d.rounded_rectangle((9, 9, 502, 118), 10, outline=(235, 238, 240, 255), width=4)
c = car(TEKO, 78)
while c.getlength('SUPERMERCATO') > 385: c = car(TEKO, c.size - 2)
d.text((26, 34), 'SUPERMERCATO', font=c, fill=(240, 242, 244, 255)); d.polygon([(430, 52), (456, 52), (456, 36), (490, 64), (456, 92), (456, 76), (430, 76)], fill=(240, 242, 244, 255)); A.paste(vecchio(im, 0.25), (512, 128))
# strada chiusa
im = Image.new('RGBA', (512, 128), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.rectangle((0, 0, 511, 127), fill=(226, 222, 208, 255))
for x in range(-128, 512, 64): d.polygon([(x, 0), (x + 32, 0), (x + 8, 24), (x - 24, 24)], fill=(190, 40, 24, 255)); d.polygon([(x, 104), (x + 32, 104), (x + 8, 127), (x - 24, 127)], fill=(190, 40, 24, 255))
testo(d, 512, 128, 'STRADA CHIUSA', BLOCCO, 74, (30, 30, 30, 255)); A.paste(vecchio(im), (0, 256))
# scritte a spray
def spray(p, w, h, righe, col, corpo):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im); y = 10
    for s in righe:
        c = car(BLOCCO, corpo)
        while c.getlength(s) > w - 30: corpo -= 2; c = car(BLOCCO, corpo)
        x = (w - c.getlength(s)) / 2 + random.randint(-6, 6); d.text((x, y), s, font=c, fill=col); y += int(corpo * 0.98)
    for _ in range(14):
        x = random.randint(20, w - 20); y0 = random.randint(int(h * 0.25), int(h * 0.7))
        if im.getpixel((x, y0))[3] > 0: d.line((x, y0, x, min(h - 2, y0 + random.randint(20, int(h * 0.35)))), fill=col, width=random.randint(2, 4))
    m = im.split()[3]; alone = m.filter(ImageFilter.GaussianBlur(5)).point(lambda v: v // 3); im.putalpha(ImageChops.lighter(m.filter(ImageFilter.GaussianBlur(0.8)), alone)); solido = Image.new('RGBA', (w, h), col); solido.putalpha(im.split()[3]); A.paste(solido, p)
spray((512, 256), 512, 128, ['NON FERMATEVI'], (196, 36, 24, 255), 104)
spray((0, 384), 512, 256, ['QUI DENTRO', 'SIAMO VIVI'], (228, 224, 208, 255), 118)
# lavagna del bar
im = Image.new('RGBA', (256, 256), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.rectangle((14, 6, 241, 249), fill=(96, 62, 34, 255)); d.rectangle((26, 18, 229, 237), fill=(26, 34, 30, 255))
for i, (s, k) in enumerate([('OGGI', 46), ('caffè  1', 34), ('panino  4', 34), ('birra  3', 34), ('chiuso', 44)]): d.text((44, 24 + i * 40), s, font=car(MANO, k), fill=(230, 226, 210, 255) if i < 4 else (226, 90, 70, 255))
A.paste(vecchio(im, 0.2), (512, 384))
# il disegno del bambino
im = Image.new('RGBA', (256, 256), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.rectangle((16, 30, 239, 225), fill=(232, 228, 212, 255)); d.line((26, 200, 230, 196), fill=(70, 140, 60, 255), width=7)
d.line((60, 196, 60, 120, 120, 120, 120, 196), fill=(170, 60, 40, 255), width=6); d.line((50, 122, 90, 78, 130, 122), fill=(170, 60, 40, 255), width=6); d.ellipse((180, 44, 222, 86), outline=(230, 170, 30, 255), width=6)
for x, h2, cc in [(150, 54, (40, 80, 160, 255)), (178, 48, (180, 60, 120, 255)), (204, 32, (60, 130, 70, 255))]: d.ellipse((x - 9, 196 - h2 - 18, x + 9, 196 - h2), outline=cc, width=5); d.line((x, 196 - h2, x, 176), fill=cc, width=5); d.line((x - 12, 190 - h2 + 16, x + 12, 190 - h2 + 16), fill=cc, width=5); d.line((x, 176, x - 8, 196), fill=cc, width=5); d.line((x, 176, x + 8, 196), fill=cc, width=5)
A.paste(vecchio(im, 0.15), (768, 384))
# cartello da giardino, numero di casa, zerbino, manifesto della festa
im = Image.new('RGBA', (256, 256), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.rectangle((8, 60, 247, 195), fill=(232, 228, 214, 255)); d.rectangle((8, 60, 247, 100), fill=(184, 44, 28, 255)); testo(d, 256, 40, 'VENDESI', TEKO, 40, (240, 236, 220, 255), 66); testo(d, 256, 90, 'casa con giardino', MANO, 32, (40, 40, 44, 255), 112); testo(d, 256, 90, 'zona tranquilla', MANO, 32, (40, 40, 44, 255), 150); A.paste(vecchio(im, 0.3), (0, 640))
im = Image.new('RGBA', (256, 256), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.rounded_rectangle((40, 70, 215, 185), 14, (226, 222, 210, 255)); d.rounded_rectangle((48, 78, 207, 177), 10, outline=(30, 60, 120, 255), width=6); testo(d, 256, 256, '14', ANTON, 74, (30, 60, 120, 255)); A.paste(vecchio(im, 0.2), (256, 640))
im = Image.new('RGBA', (512, 256), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.rectangle((10, 20, 501, 235), fill=(108, 82, 48, 255)); d.rectangle((30, 40, 481, 215), outline=(58, 42, 26, 255), width=8); testo(d, 512, 256, 'BENVENUTI', BLOCCO, 100, (46, 34, 24, 255)); A.paste(vecchio(im, 0.4), (512, 640))
im = Image.new('RGBA', (256, 128), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.rectangle((0, 0, 255, 127), fill=(200, 192, 170, 255))
for i in range(5): d.rectangle((14, 40 + i * 16, 118, 46 + i * 16), fill=(110, 104, 94, 255))
testo(d, 256, 40, 'ULTIMA EDIZIONE', ANTON, 28, (30, 30, 30, 255), 6); d.rectangle((132, 40, 242, 112), fill=(96, 92, 86, 255)); A.paste(vecchio(im, 0.3), (0, 896))
# bianco e scacchi, per strisce pedonali e tovaglie
im = Image.new('RGBA', (256, 128), (206, 204, 192, 255)); m = grana(256, 128, 6).point(lambda v: 60 if v > 190 else 230); im.putalpha(m); A.paste(im, (256, 896))
im = Image.new('RGBA', (128, 128), (212, 206, 190, 255)); d = ImageDraw.Draw(im)
for y in range(8):
    for x in range(8):
        if x % 2 or y % 2: d.rectangle((x * 16, y * 16, x * 16 + 15, y * 16 + 15), fill=(150, 38, 30, 255) if x % 2 and y % 2 else (186, 118, 104, 255))
A.paste(vecchio(im, 0.25), (512, 896))
A.save(Q / 'effetti/texture/campagna.png', optimize=True); print(A.size)
