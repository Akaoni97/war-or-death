#!/usr/bin/env python3
"""WAR OR DEATH - monta un reel col layout del suo tipo di video.

  python3 crea_video.py esempi/zombie-colosso.json --clip CARTELLA_DELLE_CLIP
  python3 crea_video.py esempi/zombie-colosso.json --clip CARTELLA --prova 1 5 9   (solo fermi immagine)

Non pubblica niente. Regole e campi del file: README.md
"""
import argparse
import json

from motore import *

# ogni tipo di video ha il suo mondo: targa, fettuccia, telo di fondo, vista di partenza, luce
LAYOUT = {
    "soldato": dict(targa=(92, 90, 72), stoffa=(84, 82, 56), fondo=(30, 32, 28), vista="pieno", tinta=(.98, 1, 1.02), bordo=.45),
    "mappa": dict(targa=(92, 90, 72), stoffa=(84, 82, 56), fondo=(74, 73, 50), vista="riquadro", tinta=(1, 1, 1), bordo=0),
    "zombie": dict(targa=(112, 62, 38), stoffa=(66, 52, 42), fondo=(44, 32, 28), vista="basso", tinta=(1.03, .98, .94), bordo=.55),
    "tattica": dict(targa=(92, 90, 72), stoffa=(84, 82, 56), fondo=(40, 44, 46), vista="basso", tinta=(.99, 1, 1), bordo=.45),
}
CHIARI = {"rosso": (236, 84, 66), "blu": (150, 200, 240), "ocra": AMB, "osso": BONE, "ruggine": (226, 120, 70)}


@functools.lru_cache(None)
def tasto(t, giu):
    a, b = 250, 220
    m = poly(a, b, cham(a, b, 26))
    c = metal(a, b, (190, 128, 44) if giu else (98, 96, 78), 31, .3)
    c, i = frame(c, m, a, b, 26, 20)
    c = emb(c, tmask(a, b, [(a / 2, b / 2 + 2, t, FS, fit(t, FS, 132, 190), "mm")]), (30, 28, 22) if giu else BONE, 9, wear=.2)
    return withshadow(c, m, 8 if giu else 16, 4 if giu else 18)


@functools.lru_cache(None)
def squadre(spenta):
    """targa smaltata meta blu e meta rossa, cinque spie per parte"""
    a, b = 980, 92
    m = poly(a, b, cham(a, b, 20))
    y, x = np.mgrid[0:b, 0:a]
    c = np.where(((x + (y - b / 2) * .4) < a / 2)[..., None], metal(a, b, (36, 82, 130), 41, .4), metal(a, b, (146, 34, 28), 43, .4))
    c, _ = frame(c, m, a, b, 20, 9)
    for q in range(5):
        for x0, col, rosso in ((62 + q * 72, (150, 205, 250), 0), (a - 62 - q * 72, (255, 140, 120), 1)):
            off = spenta and rosso and q == 4
            d = np.hypot(x - x0, y - b / 2)
            c = c * (1 - .7 * np.clip(26 - d, 0, 1)[..., None])
            if not off:
                c = c + np.array(col) * (np.exp(-(np.maximum(d - 20, 0) / 9) ** 2) * .3)[..., None]
            z = np.clip(21 - d, 0, 1)[..., None]
            c = c * (1 - z) + np.array((46, 34, 30) if off else col) * (.85 - .35 * ((x - x0) * .5 + (y - b / 2) * .85) / 21)[..., None] * z
    return withshadow(c, m, 9, 8)


@functools.lru_cache(None)
def vita(n):
    a, b = 520, 50
    m = poly(a, b, cham(a, b, 12))
    c, _ = frame(metal(a, b, (66, 58, 50), 51, .4), m, a, b, 12, 6)
    for q in range(12):
        x0 = 16 + q * 41
        g = poly(a, b, [(x0 + 6, 13), (x0 + 36, 13), (x0 + 30, b - 13), (x0, b - 13)])
        c = c * (1 - g[..., None]) + metal(a, b, (196, 40, 30) if q < n else (34, 28, 26), 52, .3) * (1 + .5 * light(g, 1.5, 1)[..., None]) * g[..., None]
    return withshadow(c, m, 7, 6)


@functools.lru_cache(None)
def placca(t, col, accesa):
    a, b = 286, 108
    m = poly(a, b, cham(a, b, 18))
    c, i = frame(metal(a, b, col if accesa else (70, 68, 54), 61 + len(t), .4), m, a, b, 18, 9)
    if not accesa:
        c = c * (1 - .35 * i[..., None])
    return withshadow(emb(c, tmask(a, b, [(a / 2, b / 2 + 2, t, FS, fit(t, FS, 66, 236), "mm")]), (238, 230, 208) if accesa else (120, 116, 98), 5, wear=.3), m, 9, 8)


@functools.lru_cache(None)
def telo_mappa():
    a, b = 1000, 765
    c = stitch(cloth(a, b, (128, 120, 88), 33, .1), 12, 12, a - 13, b - 13)
    return withshadow(c, np.ones((b, a), np.float32), 16, 14)


@functools.lru_cache(None)
def griglia():
    L = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(L)
    x, y = 70, 606
    for q in range(1, 8):
        d.line((x + q * 940 // 8, y, x + q * 940 // 8, y + 705), fill=(20, 20, 14, 90), width=2)
    for q in range(1, 6):
        d.line((x, y + q * 705 // 6, x + 940, y + q * 705 // 6), fill=(20, 20, 14, 90), width=2)
    for q in range(8):
        d.text((x + q * 940 // 8 + 58, y + 24), "ABCDEFGH"[q], font=F(FC, 42), fill=BONE + (255,), anchor="mm", stroke_width=3, stroke_fill=(20, 20, 14, 255))
    for q in range(1, 6):
        d.text((x + 24, y + q * 705 // 6 + 58), str(q + 1), font=F(FC, 42), fill=BONE + (255,), anchor="mm", stroke_width=3, stroke_fill=(20, 20, 14, 255))
    return L


@functools.lru_cache(None)
def sfuma(h=150):
    m = np.full((1558, W), 255, np.uint8)
    m[:h] = np.linspace(0, 255, h).astype(np.uint8)[:, None]
    m[-h:] = np.linspace(255, 0, h).astype(np.uint8)[:, None]
    return Image.fromarray(m)


@functools.lru_cache(None)
def alone_rosso():
    v = np.array(vign(1.0))
    v[..., :3] = (120, 10, 6)
    return Image.fromarray(v)


def ritaglia(f, w, h, cx, cy=.5, zoom=1.0):
    """fetta con le proporzioni w:h centrata su cx,cy (0..1), portata a wxh"""
    H0, W0 = f.shape[:2]
    a = min(W0, H0 * w / h) / zoom
    b = a * h / w
    x = min(max(cx * W0 - a / 2, 0), W0 - a)
    y = min(max(cy * H0 - b / 2, 0), H0 - b)
    if abs(a - w) < 1 and abs(b - h) < 1:
        return Image.fromarray(f[int(y):int(y) + h, int(x):int(x) + w])
    M = np.array([[a / w, 0, x], [0, b / h, y]], np.float32)
    return Image.fromarray(cv2.warpAffine(f, M, (w, h), flags=cv2.INTER_CUBIC | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REPLICATE))


def tra(v, e):
    return v[0] + (v[1] - v[0]) * e if isinstance(v, list) else v


class Video:
    def __init__(self, dati, cartella):
        self.d, self.st = dati, LAYOUT[dati["layout"]]
        self.cartella = cartella
        t = 0
        for c in dati["clip"]:
            c["t0"], c["t1"] = t, t + c["durata"]
            t = c["t1"]
        self.CL, self.TOT = t, t + dati["chiusura"].get("durata", 3.5)
        self.titoli = sorted(dati["titoli"], key=lambda q: q["a"])

    def clip_path(self, c):
        p = Path(self.cartella) / c["file"]
        if not p.exists():
            raise SystemExit(f"Manca la clip {p}")
        return p

    def controlla(self):
        a = []
        if not 8 <= self.TOT <= 16:
            a.append(f"dura {self.TOT:.1f}s: meglio tra 8 e 16")
        if self.titoli[0]["a"] != 0:
            a.append("il primo titolo deve partire a 0: il gancio si legge dal primo fotogramma")
        for q in self.titoli:
            if len(q["sotto"]) > 18:
                a.append(f"titolo lungo ({len(q['sotto'])} lettere, massimo 18): {q['sotto']}")
            if len(q.get("sopra") or "") > 24:
                a.append(f"riga sopra lunga: {q['sopra']}")
        for x, y in zip(self.titoli, self.titoli[1:] + [{"a": self.CL}]):
            if y["a"] - x["a"] < 1.4:
                a.append(f"si legge per meno di 1,4 s: {x['sotto']}")
        for c in self.d["clip"]:
            w, h, durata = info(self.clip_path(c))
            serve = c["da"] + c["durata"] / c.get("rallenta", 1)
            if serve > durata + .1:
                a.append(f"{c['file']} dura {durata:.1f}s, ne servono {serve:.1f}: l'ultimo fotogramma resta fermo")
            if h < 1500:
                a.append(f"{c['file']} e {w}x{h}: ingrandita, un po' morbida. Meglio F8 in verticale (1080x1920)")
        return a

    def scena(self, c, f, s):
        """la clip messa in cornice secondo la vista"""
        st, v = self.st, c.get("vista", self.st["vista"])
        m = c.get("muovi", [0, c["durata"]])
        e = max(0, min(1, (s - m[0]) / max(.01, m[1] - m[0])))
        e = e * e * (3 - 2 * e)
        cx, cy, z = tra(c.get("cx", .5), e), tra(c.get("cy", .5), e), tra(c.get("zoom", 1), e)
        if v == "pieno":
            im = ritaglia(f, W, H, cx, cy, z)
        elif v == "mirino":
            im = Image.new("RGB", (W, H))
            im.paste(ritaglia(f, W, W, cx, cy, z), (0, 420))
        elif v == "basso":
            im = tela(st["fondo"]).convert("RGB")
            im.paste(ritaglia(f, W, 1558, cx, cy, z), (0, int(tra(c.get("y", 410), e))), sfuma())
        else:
            im = tela(st["fondo"], .8).copy()
            put(im, telo_mappa(), 540, 958)
            im.paste(ritaglia(f, 940, 705, cx, cy, z), (70, 606))
            im.alpha_composite(griglia())
            return im
        im = grade(im, st["tinta"])
        if st["bordo"]:
            im.alpha_composite(vign(st["bordo"]))
        return im

    def disegna(self, t, f):
        d, st = self.d, self.st
        if t >= self.CL:
            u = t - self.CL
            return botta(self.fine.disegna(u).convert("RGB"), u)
        c = [q for q in d["clip"] if t >= q["t0"]][-1]
        im = self.scena(c, f, t - c["t0"])
        k = max(i for i, q in enumerate(self.titoli) if t >= q["a"])
        q = self.titoli[k]
        n = q["a"]
        if d["layout"] == "zombie":
            r = alone_rosso().copy()
            g = .35 + .3 * math.sin(t * 5)
            r.putalpha(r.getchannel("A").point(lambda v: int(v * g)))
            im.alpha_composite(r)
        # testata: due fettucce, oppure la targa delle squadre
        if d["layout"] == "tattica":
            hit = d.get("colpito_a")
            put(im, squadre(bool(hit and t > hit and int(t * 6) % 2 == 0)), 540, 266)
        else:
            e = q.get("etichette") or d["etichette"]
            put(im, tape(e[0], w=340, h=78, al="mm", base=st["stoffa"]), 236, 262)
            put(im, tape(e[1], col=CHIARI[e[2] if len(e) > 2 else "ocra"], w=340, h=78, seed=11, al="mm", base=st["stoffa"]), 844, 262)
        l1 = q.get("sopra")
        put(im, titleplate(l1, q["sotto"], COLORI[q.get("colore", "osso")], st["targa"]), 540, 436 if l1 else 402, 1 if n == 0 else min(1, (t - n) / .17 + .05))
        put(im, shieldspr(168), 540, 268)
        for s in d.get("schede", []):
            if s["a"] <= t < s.get("fino", 1e9):
                p = 1 if s["a"] == 0 else cut(s["a"], .17, t)
                y = s.get("y", 1410)
                put(im, tape(s["sotto"], s["sopra"], col=CHIARI[s.get("colore", "osso")], w=s.get("larga", 480), h=124, base=st["stoffa"]), 70 + s.get("larga", 480) / 2, y, p)
                if s.get("vita"):
                    put(im, vita(int(min(12, max(0, (t - s["a"] - .3) * 16)))), 70 + s.get("larga", 480) / 2, y + 90, p)
        if d.get("fasi"):
            for i, (nome, col) in enumerate(d["fasi"]):
                put(im, placca(nome, VERNICI[col], i == k), 226 + i * 300, 1406)
        if d.get("tasto") and d["tasto"]["a"] <= t < d["tasto"]["fino"]:
            giu = t > d["tasto"]["premuto"]
            put(im, tasto(d["tasto"]["testo"], giu), 540, 1250 + 12 * giu, cut(d["tasto"]["a"], .17, t))
        im = im.convert("RGB")
        for x in d.get("disturbo", []):
            if 0 <= t - x < .12:
                im = disturbo(im, 1 - (t - x) / .12)
        for x in d.get("lampo", []):
            if 0 <= t - x < .1:
                im = Image.blend(im, Image.new("RGB", (W, H), "white"), .45)
        return botta(im, t - n - .15 if n else 1)

    def audio(self):
        d = self.d
        mix = np.zeros((int(self.TOT * SR), 2), np.float32)
        m = d["musica"]
        x = norma(leggi(AUDIO / m["file"], m.get("da", 0), self.TOT))
        e = np.arange(len(x)) / SR
        somma(mix, x * np.interp(e, [0, .1, self.TOT - .7, self.TOT], [0, 1, 1, 0])[:, None], 0, m.get("volume", .5))
        for c in d["clip"]:
            if c.get("audio"):
                somma(mix, norma(leggi(self.clip_path(c), c["da"], c["durata"] / c.get("rallenta", 1))), c["t0"], c["audio"])
        for s in d.get("suoni", []):
            somma(mix, norma(leggi(AUDIO / s["file"])), s["a"], s.get("volume", .8))
        for q in self.titoli[1:]:
            somma(mix, clang(), q["a"] + .14, .34)
        somma(mix, boato(), 0.02, .5)
        somma(mix, clang(), self.CL, .4)
        somma(mix, boato(38, 1.4), self.CL, .8)
        if d.get("tasto"):
            somma(mix, tic(), d["tasto"]["premuto"], .8)
        if d.get("battito"):
            for t in np.arange(d["battito"][0], d["battito"][1], .8):
                somma(mix, boato(55, .35), t, .6)
                somma(mix, boato(48, .35), t + .2, .4)
        return mix

    def monta(self, dove, prova=None):
        c = self.d["chiusura"]
        self.fine = Chiusura(c["domanda"], c["a"], c["b"], c.get("colore_a", "rosso"), c.get("colore_b", "blu"))
        dove.mkdir(parents=True, exist_ok=True)
        nome = self.d["nome"]
        cop = round(self.d.get("copertina_a", 1.0) * FPS)
        o = None if prova else Uscita(dove / f"{nome}.mp4", self.audio())
        voglio = {round(x * FPS) for x in prova or []}

        def flusso():
            for q in self.d["clip"]:
                yield from fotogrammi(self.clip_path(q), q["da"], q["durata"], q.get("rallenta", 1))

        src, f = flusso(), None
        for i in range(round(self.TOT * FPS)):
            t = i / FPS
            f = next(src, f) if t < self.CL else f
            if prova and i not in voglio:
                continue
            im = self.disegna(t, f)
            if prova:
                im.save(dove / f"{nome}_prova_{i / FPS:.1f}s.jpg", quality=92)
            else:
                o.metti(im)
                if i == cop:
                    im.save(dove / f"{nome}_copertina.jpg", quality=93)
        if o:
            o.chiudi()


if __name__ == "__main__":
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("scheda", type=Path)
    a.add_argument("--clip", default=".", help="cartella dove stanno le clip")
    a.add_argument("--uscita", type=Path, default=QUI / "uscite")
    a.add_argument("--prova", nargs="+", type=float, help="secondi da guardare come fermi immagine")
    a = a.parse_args()
    v = Video(json.loads(a.scheda.read_text(encoding="utf8")), a.clip)
    for x in v.controlla():
        print("ATTENZIONE:", x)
    v.monta(a.uscita, a.prova)
    print("Fatto:", a.uscita / v.d["nome"])
