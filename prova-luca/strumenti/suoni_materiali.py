"""Suoni dei materiali, creati da zero: ogni oggetto e un insieme di risonanze che si spengono, eccitate da un urto. Nessun campione esterno.
Uso: python suoni_materiali.py CARTELLA_USCITA [nomi separati da virgola]   (serve ffmpeg con libvorbis)
Attacco immediato: il primo campione e gia l'urto. Tranne i due giri continui (fuoco, generatore), che si richiudono senza stacco."""
import sys, os, subprocess, numpy as np
from scipy.signal import butter, sosfilt, fftconvolve, lfilter
R = 44100; OUT = sys.argv[1]; NOMI = sys.argv[2].split(",") if len(sys.argv) > 2 else []; rg = np.random.default_rng(1)
def n(s): return int(s * R)
def t(s): return np.arange(n(s)) / R
def filtra(x, da=None, a=None, ordine=2):
    if da and a: return sosfilt(butter(ordine, [da, a], "band", fs=R, output="sos"), x)
    return sosfilt(butter(ordine, da or a, "high" if da else "low", fs=R, output="sos"), x)
def rumore(s): return rg.normal(0, 1, n(s))
def somma(dur, *pezzi):
    """pezzi: (secondo d'inizio, suono, forza)"""
    y = np.zeros(n(dur))
    for q, x, k in pezzi: i = n(q); m = min(len(x), len(y) - i); y[i:i + m] += x[:m] * k if m > 0 else 0
    return y
def risuona(dur, freq, cala, forza=None, ond=0.0):
    """Risonanze: frequenze, tempi di spegnimento (secondi a -60 dB), forze. ond: quanto la lamiera sottile 'ondeggia'."""
    T = t(dur); y = np.zeros(len(T)); forza = np.ones(len(freq)) if forza is None else forza
    for f, c, k in zip(freq, cala, forza):
        if f > 17000: continue
        w = ond * f * rg.uniform(.3, 1) * np.exp(-T * 5); y += k * np.exp(-6.9 * T / c) * np.sin(2 * np.pi * (f * T + np.cumsum(w * np.sin(2 * np.pi * rg.uniform(4, 9) * T + rg.uniform(0, 6))) / R) + rg.uniform(0, 6.28))
    a = n(.0006); y[:a] *= np.linspace(0, 1, a); return y / (np.abs(y).max() + 1e-9)
def botta(dur, da, a, cala): x = filtra(rumore(dur), da, a) * np.exp(-6.9 * t(dur) / cala); return x / (np.abs(x).max() + 1e-9)
def stanza(x, quanto=.12, lunga=.45, coda=.25):
    """Capannone: riflessi radi e coda scura."""
    T = t(lunga); h = filtra(rumore(lunga) * np.exp(-6.9 * T / lunga), 250, 3800); h[: n(.009)] = 0
    for q in (.013, .021, .034, .052): h[n(q)] += rg.uniform(4, 9) * (1 - q * 9)
    x = np.r_[x, np.zeros(n(coda))]; w = fftconvolve(x, h)[:len(x)]; return x + quanto * w * np.abs(x).max() / (np.abs(w).max() + 1e-9)

# --- urti semplici
def legno(dur, base, cala, corpo=1.0):
    """Asse: poche risonanze di barra libera, molto smorzate, piu il colpo secco."""
    k = np.array([1, 2.76, 5.40, 8.93, 13.3]); f = np.r_[base * k * rg.uniform(.96, 1.04, 5), base * rg.uniform(1.3, 11, 7)]; c = cala * (base / f) ** .45 * rg.uniform(.7, 1.2, 12)
    return .9 * risuona(dur, f, c, 1 / (1 + f / (base * 5))) + .5 * botta(dur, 900, 5200, .012) + .55 * corpo * botta(dur, 90, 420, .045)
def lastra(dur, base, quante, cala, ond=0.004, chiaro=1.0):
    """Lamiera: tantissime risonanze vicine, quelle acute muoiono prima."""
    f = base * (1 + rg.uniform(0, 1, quante) ** 1.4 * 26); c = cala * (base * 3 / f) ** .55 * rg.uniform(.45, 1.25, quante); return risuona(dur, f, np.clip(c, .02, 3), rg.uniform(.3, 1, quante) * (f / base) ** (-.25 / chiaro), ond)
def disco(dur, base, cala):
    k = np.array([1, 1.73, 2.33, 3.91, 4.11, 6.30, 6.71, 9.34, 10.1, 12.9, 14.2, 17.6]); k = np.r_[k, k * 1.012]; f = base * k * rg.uniform(.985, 1.015, 24); return risuona(dur, f, cala * (base / f) ** .42, 1 / k ** .35, .0015)
def pietra(dur, centro, cala): return botta(dur, centro * .55, min(centro * 2.2, 16000), cala) + .55 * risuona(dur, centro * rg.uniform(.6, 2.6, 6), np.full(6, cala * 1.3))
def rimbalzi(prima, resta, quanti):
    q = 0; o = [0]
    for i in range(quanti): q += prima * resta ** i; o.append(q)
    return o
def grani(dur, quanti, fa, forma=1.6):
    """Cascata di urti minuti, fitti all'inizio."""
    y = np.zeros(n(dur))
    for q in np.sort(rg.uniform(0, 1, quanti) ** forma) * dur * .8: x = fa(); i = n(q); m = min(len(x), len(y) - i); y[i:i + m] += x[:m] * rg.uniform(.15, 1) * (1 - q / dur) ** 1.1
    return y

S = {}
def suono(nome, picco):
    def d(f): S[nome] = (f, picco); return f
    return d
def varianti(nome, picco, quante, f):
    for i in range(quante): S["%s_%d" % (nome, i + 1)] = ((lambda i: lambda: f(i))(i), picco)

# asse che cade: batte una testa, poi l'altra
varianti("asse", -9, 3, lambda i: stanza(somma(.34, (0, legno(.22, 230 + 55 * i, .11), 1), (.055 + .022 * i, legno(.2, 265 + 60 * i, .09), .62), (.12 + .03 * i, legno(.15, 250 + 60 * i, .07), .22))))
varianti("scheggia", -15, 3, lambda i: stanza(somma(.13, (0, legno(.09, 900 + 260 * i, .035, .15), 1), (.036 + .01 * i, legno(.07, 1050 + 240 * i, .025, .1), .4)), .07, .3, .12))
varianti("sasso", -13, 3, lambda i: stanza(somma(.26, (0, pietra(.06, 1900 + 600 * i, .022), 1), (.07 + .015 * i, pietra(.05, 2300 + 600 * i, .016), .42), (.115 + .02 * i, pietra(.04, 2600 + 500 * i, .012), .18)), .10, .35, .15))
varianti("lamiera", -8, 3, lambda i: stanza(somma(.95, (0, lastra(.9, 170 + 45 * i, 80, 1.0, .006), 1), (0, botta(.05, 1500, 9000, .02), .5), (.085 + .03 * i, lastra(.7, 185 + 45 * i, 60, .6, .006), .55), (.17 + .04 * i, lastra(.5, 180 + 45 * i, 50, .35, .005), .28), (0, filtra(rumore(.5), 2200, 7500) * np.exp(-t(.5) * 11) * (.5 + .5 * np.sin(2 * np.pi * 31 * t(.5))), .05)), .16))
varianti("coperchio", -8, 2, lambda i: stanza(somma(1.25, (0, disco(1.2, 330 + 70 * i, 1.7), 1), (0, botta(.04, 1200, 8000, .016), .45), (0, botta(.09, 90, 300, .06), .4)), .14))
@suono("coperchio_gira", -13)
def _():   # la moneta che gira sempre piu veloce e poi si ferma di colpo
    q, passo, p = 0, .150, []
    while passo > .011: p.append((q, disco(.22, 345 * rg.uniform(.98, 1.02), .22) + .35 * botta(.22, 300, 2500, .012), .35 + .65 * min(1, passo / .09))); q += passo; passo *= .905
    return stanza(somma(q + .2, *p), .12)
varianti("bossolo", -17, 3, lambda i: stanza(risuona(.30, np.array([3150, 4870, 6900, 8350, 10900, 13100]) * (1 + .07 * i) * rg.uniform(.98, 1.02, 6), np.array([.22, .17, .12, .10, .07, .05]), np.array([.8, 1, .7, .5, .35, .2])) + .18 * botta(.30, 3000, 12000, .006), .06, .3, .1))
varianti("sacco", -9, 2, lambda i: stanza(somma(.34, (0, botta(.2, 55, 210 + 40 * i, .12), 1), (0, botta(.09, 300, 1500, .04), .35), (.02, filtra(rumore(.28), 2500, 8000) * np.exp(-t(.28) * 14), .035)), .06, .3, .1))
varianti("scatola", -10, 2, lambda i: stanza(somma(.3, (0, botta(.14, 110, 420 + 70 * i, .06), 1), (0, botta(.05, 700, 2600, .02), .5), (.06 + .02 * i, botta(.12, 130, 480, .05), .45), (.06 + .02 * i, botta(.04, 800, 2800, .015), .2)), .07, .3, .1))
# rotture
def crepa(i):   # fibre che cedono una dopo l'altra, poi lo schianto
    y = np.zeros(n(.62))
    for q, k in [(x, rg.uniform(.15, .6)) for x in np.sort(rg.uniform(0, .16, 26))] + [(.0, .9), (.06 + .02 * i, 1.0), (.10 + .02 * i, .8)] + [(x, rg.uniform(.05, .3)) for x in rg.uniform(.15, .5, 14)]:
        x = legno(.12, rg.uniform(300, 1400), .05, .5); j = n(q); m = min(len(x), len(y) - j); y[j:j + m] += x[:m] * k
    return stanza(y + .7 * somma(.62, (0, botta(.3, 70, 260, .14), 1)) + .25 * somma(.62, (.03, botta(.2, 1200, 6500, .09), 1)), .14)
varianti("crepa", -6, 2, crepa)
varianti("macerie", -9, 2, lambda i: stanza(grani(1.15, 90, lambda: pietra(.05, rg.uniform(700, 4200), rg.uniform(.008, .03))) + .5 * somma(1.15, (0, botta(.6, 60, 240, .35), 1)) + .16 * somma(1.15, (0, botta(1.0, 900, 5000, .7), 1)), .12))
@suono("squarcio", -5)
def _():   # il fusto che si apre
    T = t(1.1); st = filtra(rumore(1.1), 500, 6000) * np.exp(-T * 6) * (.45 + .55 * np.abs(np.sin(2 * np.pi * (60 * T + 45 * T ** 2)))); return stanza(somma(1.3, (0, lastra(1.2, 95, 110, 1.6, .012), 1), (0, st / np.abs(st).max(), .5), (0, botta(.4, 45, 180, .28), .9), (.09, lastra(.8, 150, 70, .8, .01), .5)), .2, .7)
@suono("trema", -15)
def _():   # scaffali e lamiere che sbattono per l'onda d'urto
    return stanza(somma(.8, *[(q, lastra(.25, rg.uniform(260, 420), 26, .20, .003), np.exp(-q * 5) * rg.uniform(.5, 1)) for q in np.r_[0, np.cumsum(rg.uniform(.018, .05, 17))]]), .14)
# il colpo sul materiale giusto
varianti("colpo_metallo", -7, 3, lambda i: stanza(somma(.7, (0, lastra(.6, 420 + 160 * i, 50, .42, .002, 2), 1), (0, botta(.03, 2500, 14000, .010), .8), (.012, fischio(.55, 5200 - 900 * i, 1900) if i else botta(.02, 2000, 9000, .01), .16)), .12))
def fischio(dur, da, a): T = t(dur); f = a + (da - a) * np.exp(-T * 3.5); return np.sin(2 * np.pi * np.cumsum(f) / R + 1.2 * np.sin(2 * np.pi * 47 * T)) * np.sin(np.pi * np.clip(T / dur, 0, 1)) ** .7 * np.exp(-T * 4)
varianti("colpo_legno", -7, 2, lambda i: stanza(somma(.3, (0, legno(.2, 340 + 90 * i, .08), 1), (0, botta(.04, 1800, 9000, .014), .7), (.018, legno(.1, 1100, .03, .1), .4), (.05, grani(.2, 9, lambda: legno(.04, rg.uniform(1200, 2600), .02, .0)), .25)), .09))
varianti("colpo_muro", -8, 2, lambda i: stanza(somma(.5, (0, botta(.08, 500, 6500, .030), 1), (0, botta(.12, 110, 380, .055), .7), (.03, grani(.42, 26, lambda: pietra(.03, rg.uniform(1500, 5200), rg.uniform(.005, .014))), .38)), .10))
varianti("colpo_sacco", -9, 2, lambda i: stanza(somma(.42, (0, botta(.16, 70, 300 + 60 * i, .085), 1), (0, botta(.05, 500, 2200, .022), .5), (.03, filtra(rumore(.36), 3200, 9500) * np.exp(-t(.36) * 13) * np.clip(t(.36) / .03, 0, 1), .07)), .05, .3, .1))
# molotov, filo, lampada
@suono("vetro", -6)
def _():
    sh = lambda: risuona(.16, rg.uniform(2600, 13000, 7), rg.uniform(.03, .15, 7)); return stanza(somma(.95, (0, botta(.05, 1800, 14000, .018), 1), (0, risuona(.3, rg.uniform(1500, 6500, 16), rg.uniform(.05, .2, 16)), .8), (.012, grani(.9, 46, sh, 2.0), .55)), .12)
@suono("vampata", -7)
def _():
    T = t(1.5); a = np.clip(T / .06, 0, 1) * np.exp(-T * 2.6); lento = np.interp(T, np.arange(0, 1.6, .045), rg.uniform(.55, 1, 36)); x = filtra(rumore(1.5), 60, 420) * 1.0 + filtra(rumore(1.5), 420, 2600) * .30 * np.exp(-T * 2); y = x * a * lento; y[:n(.02)] += botta(.02, 60, 900, .02) * np.abs(y).max() * .5; return np.r_[y, np.zeros(10)]
@suono("filo", -7)
def _():   # corda tesa che salta, poi la leva a molla
    f = 392; m = int(R / f); b = rg.uniform(-1, 1, m); e = np.zeros(n(.55)); e[:m] = b; c = lfilter([1], np.r_[1, np.zeros(m - 1), -.4915, -.4915], e); return stanza(somma(.7, (0, c / np.abs(c).max(), .8), (0, botta(.02, 2000, 9000, .008), .7), (.085, disco(.2, 1350, .12) + .5 * botta(.2, 1500, 8000, .012), .9), (.125, disco(.2, 1650, .10), .5)), .12)
@suono("claymore", -2)
def _():   # carica piatta: schianto secco e corto, poi il ventaglio di biglie che sibila e arriva addosso alle cose
    T = t(.5); b = np.sin(2 * np.pi * np.cumsum(46 + 95 * np.exp(-T * 38)) / R) * np.exp(-T * 13); s = filtra(rumore(.55), 1400, 9500) * np.exp(-t(.55) * 9) * np.clip(t(.55) / .02, 0, 1)
    y = somma(1.25, (0, botta(.10, 700, 15000, .035), 1.2), (0, botta(.30, 110, 900, .15), .95), (0, b, 1.1), (.015, s / np.abs(s).max(), .32), (.07, grani(.95, 46, lambda: risuona(.10, rg.uniform(2100, 8200, 4), rg.uniform(.02, .08, 4)), 1.3), .30), (.09, grani(.8, 30, lambda: pietra(.03, rg.uniform(1500, 4500), .01), 1.3), .26))
    return stanza(np.tanh(1.7 * y / np.abs(y).max()), .24, .8, .7)
@suono("scintilla", -16)
def _():
    T = t(.75); g = np.repeat(rg.uniform(0, 1, 38) ** 2, n(.02))[:len(T)]; g = np.r_[g, np.zeros(len(T) - len(g))]; g[: n(.03)] = 1; x = filtra(rumore(.75), 1800, 9000) * (np.sin(2 * np.pi * 100 * T) > .55) * g + .10 * np.sign(np.sin(2 * np.pi * 100 * T)) * g; return filtra(x * np.exp(-T * 2.5), 300, 10000)
def giro(x, sfuma=.7): k = n(sfuma); a = np.sqrt(np.linspace(0, 1, k)); y = x[:-k].copy(); y[:k] = y[:k] * a + x[-k:] * a[::-1]; return y
@suono("fuoco", -14)
def _():
    d = 8.7; T = t(d); l = np.interp(T, np.arange(0, d + .2, .11), rg.uniform(.45, 1, int(d / .11) + 3)[: len(np.arange(0, d + .2, .11))]); y = filtra(rumore(d), 45, 320) * l * .9 + filtra(rumore(d), 500, 2400) * .10 * l; y /= np.abs(y).max(); c = np.zeros(len(T))
    for q in rg.uniform(0, d - .05, 95): x = botta(.03, rg.uniform(900, 2500), rg.uniform(4000, 11000), rg.uniform(.003, .015)) * rg.uniform(.05, .8) ** 1.7; c[n(q):n(q) + len(x)] += x
    return giro(.75 * y + .8 * c)
@suono("generatore", -16)
def _():   # diesel piccolo: scoppi a 25 al secondo, corpo a 50 Hz e ventola
    d = 6.7; T = t(d); g = 1 + .004 * np.sin(2 * np.pi * .5 * T); f = np.cumsum(25 * g) / R; y = sum(k * np.sin(2 * np.pi * h * f + p) for h, k, p in ((1, .5, 0), (2, 1, 1), (3, .45, 2), (4, .6, .5), (6, .3, 1), (8, .22, 2), (12, .1, 0))); sc = np.exp(-(f % 1) * 9) * filtra(rumore(d), 120, 1400); return giro(filtra(y / np.abs(y).max() * .7 + .9 * sc / np.abs(sc).max() + .05 * filtra(rumore(d), 700, 3000), None, 2600))

# il colpo decisivo: botta profonda che scende, aria che si ritira e, in quello lungo, due battiti di cuore. Il timbro: una carta pesante posata sul tavolo
def decisivo(d, battiti):
    T = t(d); f = 30 + 62 * np.exp(-T * 5); y = np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-T * 2.3); s = filtra(rumore(d), 90, 700) * np.exp(-T * 2.8) * .35; s2 = filtra(rumore(d), 1500, 6000) * np.exp(-T * 1.9) * np.clip(T / .25, 0, 1) * .035
    c = lambda k: np.sin(2 * np.pi * np.cumsum(44 + 30 * np.exp(-t(.3) * 30)) / R) * np.exp(-t(.3) * 13) * k
    y = somma(d, (0, y, 1), (0, s, 1), (0, s2, 1), (0, botta(.12, 200, 2400, .035), .5), (0, lastra(min(d, 1.3), 62, 40, 1.4, .004), .22), *[(q, c(k), .6) for q, k in battiti]); return stanza(np.tanh(1.5 * y / np.abs(y).max()), .3, .8, .5)
suono("decisivo", -4)(lambda: decisivo(2.7, [(.85, 1), (1.08, .7), (1.75, .9), (1.98, .6)]))
suono("decisivo_breve", -7)(lambda: decisivo(1.3, []))
suono("timbro", -9)(lambda: stanza(somma(.5, (0, botta(.16, 60, 260, .07), 1), (0, legno(.16, 190, .07), .5), (0, botta(.03, 1800, 7000, .010), .35), (.012, filtra(rumore(.2), 2500, 8000) * np.exp(-t(.2) * 26), .06)), .1, .3, .2))

# aprire una cassa: due ganci e il coperchio che cigola; il cartoncino che passa sotto il dito; la carta scoperta (botta bassa, metallo e una quinta che resta)
@suono("cassa_apre", -7)
def _():
    T = t(.42); f = np.cumsum(150 + 130 * T / .42 + 14 * np.sin(2 * np.pi * 7 * T)) / R; denti = filtra((f % 1 < .10) * rg.uniform(.5, 1, len(T)), 350, 3600) * np.sin(np.pi * np.clip(T / .42, 0, 1)) ** .7; denti /= np.abs(denti).max()
    g = lambda b: disco(.14, b, .07) * .5 + botta(.14, 1600, 8000, .009)
    return stanza(somma(.8, (0, g(1500), .7), (.075, g(1720), .75), (.13, denti, .30), (.50, legno(.25, 150, .09), .8), (.50, botta(.2, 70, 320, .08), .7)), .16, .45, .3)
@suono("carta_gira", -14)
def _(): return somma(.07, (0, botta(.05, 1500, 6500, .016), .8), (0, risuona(.06, np.array([820., 1910., 3300.]), np.array([.03, .02, .012]), np.array([1, .6, .3])), .55), (.012, botta(.03, 3000, 9000, .010), .22))
def scopre(d, note, sotto):
    T = t(d); b = np.sin(2 * np.pi * np.cumsum(sotto + 70 * np.exp(-T * 22)) / R) * np.exp(-T * 6); c = sum(k * np.sin(2 * np.pi * f * T * q + i) * np.exp(-T * (2.6 + 1.5 * j)) for i, f in enumerate(note) for j, (q, k) in enumerate(((1, 1), (2.003, .45), (3.01, .22), (4.02, .10)))) * np.clip(T / .012, 0, 1)
    a = filtra(rumore(d), 2500, 9000) * np.exp(-T * 7) * np.clip(T / .02, 0, 1)
    return stanza(np.tanh(1.3 * somma(d, (0, b, .9), (0, botta(.10, 180, 2600, .03), .6), (0, c / np.abs(c).max(), .50), (0, a / np.abs(a).max(), .10), (0, lastra(.9, 210, 34, .8, .003), .13))), .28, .8, .5)
suono("carta_scopre", -7)(lambda: scopre(1.0, (220.0, 329.6, 440.0), 48))
suono("carta_forte", -5)(lambda: scopre(1.6, (146.8, 220.0, 293.7, 440.0), 38))

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for nome, (f, picco) in S.items():
        if NOMI and nome not in NOMI: continue
        rg = np.random.default_rng(sum(map(ord, nome)) * 7); x = f(); x = x - x.mean()
        if nome not in ("fuoco", "generatore"):   # coda che si spegne, niente silenzio in fondo
            v = np.where(np.abs(x) > np.abs(x).max() * .0015)[0]; x = x[: v[-1] + 1]; k = min(len(x) // 3, n(.03)); x[-k:] *= np.linspace(1, 0, k)
        x = (x / np.abs(x).max() * 10 ** (picco / 20)).astype("<f4")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, "mat_%s.ogg" % nome)], input=x.tobytes(), check=True)
