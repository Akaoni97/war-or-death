"""WAR OR DEATH - motore dei video: lamiera, bandiera al vento, chiusura, audio, uscita."""
import subprocess

from materiali import *

W, H, FPS, SR = 1080, 1920, 30, 48000
REPO = QUI.parents[2]
AUDIO = REPO / "prova-luca/audio"
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)


# ---------------------------------------------------------------- immagini
def cut(s, d, t):
    """0..1: quanto e entrato un pezzo che parte a s e dura d"""
    return max(0.0, min(1.0, (t - s) / d))


@functools.lru_cache(None)
def vign(f=.6):
    r = np.hypot((xx - W / 2) / (W / 2) * .75, (yy - H / 2) / (H / 2))
    im = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    im.putalpha(Image.fromarray((np.clip((r - .55) / .65, 0, 1) * 255 * f).astype(np.uint8)))
    return im


@functools.lru_cache(None)
def tela(base=(44, 46, 34), v=.9, pieghe=.2):
    """telo a tutto schermo, per gli sfondi"""
    c = cloth(W, H, base, 21, pieghe)
    r = np.hypot((xx - W / 2) / W, (yy - H * .38) / H * 1.1)
    c = c * np.clip(1.25 - v * 1.5 * r, .12, None)[..., None]
    return Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).convert("RGBA")


@functools.lru_cache(None)
def lettere(t, f, s, col, seed=3, mx=980):
    """parole di metallo senza targa sotto"""
    s = fit(t, f, s, mx)
    a, b = int(F(f, s).getlength(t)) + 60, int(s * 1.3)
    m = tmask(a, b, [(a / 2, b / 2, t, f, s, "mm")])
    o = np.clip(cv2.GaussianBlur(cv2.dilate(m, np.ones((7, 7))), (0, 0), 1.2) * 1.1, 0, 1)
    return withshadow(emb(np.zeros((b, a, 3), np.float32) + 16, m, col, seed, wear=.35), o, 9, 5, .6)


def caldo(k):
    """colore del metallo rovente, k 0..1"""
    k = k[..., None]
    return np.concatenate([np.clip(k * 2.6, 0, 1), np.clip(k * 2.1 - .55, 0, 1), np.clip(k * 2.4 - 1.45, 0, 1)], -1) * 255


ASTA_X = 78


@functools.lru_cache(None)
def lamiera(palla_y=132):
    """la lamiera gigante con i rivetti e l'asta della bandiera (HxWx3 float)"""
    r = np.hypot((xx - 560) / 900, (yy - 820) / 1150)
    c = metal(W, H, (92, 93, 84), 191, .16)
    d = light(noise(W, H, 330, 61) + .35 * noise(W, H, 120, 62), 26, 1.3)
    c = c * (1 + .5 * d[..., None])
    for sy in (176, 1624):
        q = yy - sy
        c = c * (1 - .85 * np.exp(-(q / 2.6) ** 2))[..., None] + (38 * np.exp(-((q - 5) / 2.2) ** 2))[..., None]
        for cx in range(34, W + 40, 120):
            for oy in (-34, 36):
                cy = sy + oy
                z = (slice(cy - 34, cy + 34), slice(max(0, cx - 34), min(W, cx + 34)))
                c[z] = rivet(c[z].astype(np.float32), cx - z[1].start, 34, 13)
    c = c * np.clip(1.22 - r * .95, .16, 1.15)[..., None]
    # asta
    y0 = palla_y + 6
    giu = yy > y0
    c = c * (1 - .55 * np.exp(-((xx - ASTA_X - 16) / 26) ** 2) * giu)[..., None]
    d = (xx - ASTA_X) / 17
    m = (np.clip(17 - np.abs(xx - ASTA_X), 0, 1) * giu)[..., None]
    lu = .35 + .95 * np.exp(-((d + .35) / .38) ** 2) + .18 * np.exp(-((d - .75) / .2) ** 2)
    c = c * (1 - m) + np.array((104, 100, 82)) * lu[..., None] * (.85 + .3 * noise(W, H, 3, 5, .2))[..., None] * m
    k = np.hypot(xx - ASTA_X, yy - palla_y)
    m = np.clip(29 - k, 0, 1)[..., None]
    lu = np.clip(.8 - .6 * ((xx - ASTA_X) * .5 + (yy - palla_y) * .8) / 29, .15, 1.6)[..., None]
    c = c * (1 - m) + np.array((150, 132, 82)) * lu * m
    return np.clip(c, 0, 255).astype(np.float32)


class Bandiera:
    """la bandiera al vento. Il movimento si ripete ogni `giro` secondi, senza stacco."""
    LARGA, ALTA, P = 920, 662, 150
    ONDE = ((1.0, 7.4, 1.1, .667, 0), (.42, 12.6, -2.0, 1.0, 1.3), (.30, 4.1, 2.6, .417, 2.4), (.14, 22, 3.4, 1.583, .6))

    def __init__(self, x=88, y=238, giro=12):
        self.x, self.y, self.giro = x, y, giro
        im = Image.open(QUI / "risorse/bandiera.jpg").convert("RGB")
        k, P = im.width / 1932, self.P
        a = np.array(im.crop(tuple(int(v * k) for v in (99, 345, 1828, 1586))).resize((self.LARGA, self.ALTA), Image.LANCZOS))
        self.src = cv2.copyMakeBorder(np.clip(a * 1.16 + 4, 0, 255).astype(np.float32), P, P, P, P, cv2.BORDER_REPLICATE)
        self.m = np.zeros(self.src.shape[:2], np.float32)
        self.m[P + 2:P + self.ALTA - 2, P:P + self.LARGA - 2] = 1
        self.Y, self.X = np.mgrid[0:self.m.shape[0], 0:self.m.shape[1]].astype(np.float32)
        self.u = np.clip((self.X - P) / self.LARGA, 0, 1.1)
        self.v = (self.Y - P) / self.ALTA

    def disegna(self, o, t):
        """disegna la bandiera su o (HxWx3 float), con ombra e corde"""
        q, u, v, P = 2 * np.pi * t / self.giro, self.u, self.v, self.P
        z = sum(a * np.sin(kx * u + ky * v - round(n * self.giro) * q + f) for a, kx, ky, n, f in self.ONDE)
        z = (z * np.power(np.clip(u, 0, 1.1), .85) * (1 + .18 * np.sin(q))).astype(np.float32)
        zx = cv2.Sobel(z, cv2.CV_32F, 1, 0, ksize=5) * self.LARGA / 896
        zy = cv2.Sobel(z, cv2.CV_32F, 0, 1, ksize=5) * self.ALTA / 896
        dy = z * 15 + u ** 2 * (16 + 7 * np.sin(q + .7))
        dx = -z * 9 * u - u * (12 + 7 * np.sin(q * 2))
        mx, my = (self.X - dx).astype(np.float32), (self.Y - dy).astype(np.float32)
        c = cv2.remap(self.src, mx, my, cv2.INTER_CUBIC)
        m = cv2.remap(self.m, mx, my, cv2.INTER_LINEAR)
        c = c * np.clip(1 - .40 * zx + .16 * zy, .42, 1.6)[..., None] + (255 * np.clip(-zx - .55, 0, 1) ** 2 * .16)[..., None]
        ox, oy = self.x - P, self.y - P
        a, b = max(0, -ox), min(m.shape[1], W - ox)
        R = (slice(oy, oy + m.shape[0]), slice(ox + a, ox + b))
        om = cv2.GaussianBlur(np.roll(m, (38, 20), (0, 1)), (0, 0), 24)[:, a:b, None]
        m = m[:, a:b, None]
        o[R] = o[R] * (1 - .55 * om)
        o[R] = o[R] * (1 - m) + c[:, a:b] * m
        for e in (28, self.ALTA - 28):
            y = self.y + e
            cv2.line(o, (ASTA_X - 15, y - 9), (self.x + 20, y + 1), (58, 52, 34), 9, cv2.LINE_AA)
            cv2.line(o, (ASTA_X - 15, y - 10), (self.x + 20, y), (176, 162, 116), 5, cv2.LINE_AA)
        return o


def immagine(o):
    return Image.fromarray(np.clip(o, 0, 255).astype(np.uint8)).convert("RGBA")


VERNICI = {"rosso": (150, 34, 28), "blu": (38, 88, 138), "ocra": (158, 104, 34), "ruggine": (150, 66, 30), "verde": (84, 98, 48)}
COLORI = {"osso": BONE, "ocra": AMB, "blu": BLUE, "rosso": RED, "ruggine": RUST}


@functools.lru_cache(None)
def _titolo_caldo():
    s = fit("WAR OR DEATH", FS, 190, 860)
    m = np.zeros((H, W), np.float32)
    m[860:1060] = tmask(W, 200, [(565, 104, "WAR OR DEATH", FS, s, "mm")])
    return m, cv2.GaussianBlur(m, (0, 0), 15)


class Chiusura:
    """finale uguale per tutti: lamiera, bandiera, titolo rovente che si raffredda, domanda A/B"""

    def __init__(self, domanda, a, b, col_a="rosso", col_b="blu"):
        self.testo, self.a, self.b = domanda, (a, VERNICI[col_a]), (b, VERNICI[col_b])
        self.band = Bandiera(y=196)
        m, _ = _titolo_caldo()
        om = np.clip(cv2.GaussianBlur(m, (0, 0), 22) * 1.4, 0, 1)
        base = lamiera(96) * (1 - .45 * om)[..., None]
        z = slice(840, 1080)
        base[z] = emb(base[z], m[z], (226, 220, 200), 17, wear=.22)
        self.base = base

    def disegna(self, t):
        m, g = _titolo_caldo()
        k = math.exp(-t / .5)
        o = self.base.copy()
        z = slice(800, 1120)
        if k > .02:
            a = (m[z] * min(1, k * 1.25))[..., None]
            o[z] = o[z] * (1 - a) + caldo(np.clip(m[z] * (.25 + .95 * k), 0, 1)) * a + (g[z] * k)[..., None] * np.array((255, 120, 34))
        im = immagine(self.band.disegna(o, t))
        put(im, lettere("TURN-BASED SQUAD TACTICS ON PC", FC, 66, AMB, 7, 860), 565, 1070, cut(.35, .16, t))
        put(im, lettere(self.testo, FC, 88, BONE, 8, 880), 565, 1172, cut(.6, .16, t))
        put(im, button("A", *self.a), 343, 1290, cut(.8, .16, t))
        put(im, button("B", *self.b, seed=15), 787, 1290, cut(.92, .16, t))
        if t > 1.1:
            put(im, lettere("COMMENT A OR B", FC, 78, BONE, 9, 860), 565, 1406, cut(1.1, .16, t))
        return im


def botta(im, g):
    """la scossa quando una targa sbatte: g = secondi dal colpo"""
    if 0 <= g < .13:
        d = int(9 * (1 - g / .13))
        return im.transform(im.size, Image.AFFINE, (1, 0, d * (-1) ** int(g * 30), 0, 1, -d), Image.BILINEAR)
    return im


def disturbo(im, k):
    """salto d'immagine, per i cambi di vista"""
    a = np.array(im.convert("RGB"))
    s = int(26 * k)
    if s:
        r = np.random.default_rng(s)
        a[..., 0], a[..., 2] = np.roll(a[..., 0], s, 1), np.roll(a[..., 2], -s, 1)
        for _ in range(9):
            y, h = int(r.integers(0, H - 90)), int(r.integers(12, 80))
            a[y:y + h] = np.roll(a[y:y + h], int(r.integers(-140, 140)), 1)
    return Image.fromarray(a)


# ---------------------------------------------------------------- audio
def leggi(p, da=0, durata=None):
    c = ["ffmpeg", "-v", "error", "-ss", str(da)] + (["-t", str(durata)] if durata else []) + ["-i", str(p), "-vn", "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"]
    return np.frombuffer(subprocess.run(c, capture_output=True).stdout, np.float32).reshape(-1, 2).copy()


def norma(x):
    return x / (np.abs(x).max() + 1e-9) if len(x) else x


def somma(mix, x, t, g=1.0):
    i = int(t * SR)
    x = x[:max(0, len(mix) - i)]
    mix[i:i + len(x)] += (x * g).astype(np.float32)


def _st(s):
    return norma(np.stack([s, s], 1))


def clang(d=.5):
    q = np.arange(int(d * SR)) / SR
    s = sum(np.sin(2 * np.pi * f * q) * np.exp(-q * e) * a for f, e, a in ((196, 16, 1), (523, 22, .6), (1187, 30, .5), (2210, 42, .35), (3170, 55, .2)))
    return _st(s + np.random.default_rng(3).normal(0, 1, len(q)) * np.exp(-q * 70) * .8)


def boato(f=45, d=.9):
    q = np.arange(int(d * SR)) / SR
    return _st(np.sin(2 * np.pi * (f * q + 3 * (1 - np.exp(-q * 18)))) * np.exp(-q * 5))


def tic(f=1800, d=.05):
    q = np.arange(int(d * SR)) / SR
    return _st((np.sin(2 * np.pi * f * q) + np.random.default_rng(1).normal(0, .6, len(q))) * np.exp(-q * 90))


# ---------------------------------------------------------------- video
def info(p):
    r = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height:format=duration", "-of", "csv=p=0", str(p)], capture_output=True, text=True).stdout.split()
    w, h = r[0].split(",")[:2]
    return int(w), int(h), float(r[-1])


def fotogrammi(p, da, durata, rallenta=1.0):
    w, h, _ = info(p)
    n = round(durata * FPS)
    c = ["ffmpeg", "-v", "error", "-ss", str(da), "-i", str(p), "-vf", f"setpts={rallenta}*(PTS-STARTPTS),fps={FPS}", "-frames:v", str(n), "-f", "rawvideo", "-pix_fmt", "rgb24", "-"]
    pr = subprocess.Popen(c, stdout=subprocess.PIPE)
    ult = None
    for _ in range(n):
        b = pr.stdout.read(w * h * 3)
        if len(b) == w * h * 3:
            ult = np.frombuffer(b, np.uint8).reshape(h, w, 3)
        if ult is None:
            raise SystemExit(f"Clip vuota: {p} da {da}s")
        yield ult
    pr.kill()


class Uscita:
    """1080x1920, 30 fps, H.264, circa 1 MB al secondo: si scarica in fretta dal telefono"""

    def __init__(self, dove, mix):
        self.f = str(dove) + ".f32"
        np.tanh(mix).astype(np.float32).tofile(self.f)
        self.p = subprocess.Popen(
            ["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
             "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", self.f, "-af", "loudnorm=I=-15:TP=-1.5",
             "-c:v", "libx264", "-crf", "20", "-maxrate", "9M", "-bufsize", "14M", "-preset", "slow", "-pix_fmt", "yuv420p",
             "-c:a", "aac", "-b:a", "160k", "-ar", str(SR), "-shortest", "-movflags", "+faststart", str(dove)], stdin=subprocess.PIPE)

    def metti(self, im):
        self.p.stdin.write(im.convert("RGB").tobytes())

    def chiudi(self):
        self.p.stdin.close()
        self.p.wait()
        Path(self.f).unlink()
        if self.p.returncode:
            raise SystemExit("ffmpeg non ha chiuso il video")
