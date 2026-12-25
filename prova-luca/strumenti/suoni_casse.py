"""Suoni delle casse che si aprono (cassa armi di metallo, rifornimenti di plastica): strati di registrazioni vere del pacchetto "50 RPG sound effects" di Kenney (CC0), gia usato nel gioco.
Uso: python suoni_casse.py CARTELLA_OGG_DEL_PACCHETTO CARTELLA_USCITA   (serve ffmpeg)
https://opengameart.org/content/50-rpg-sound-effects"""
import sys, os, subprocess, numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
R = 44100; DA, OUT = sys.argv[1:3]; rg = np.random.default_rng(5); _c = {}
def filtra(x, da=None, a=None): return sosfilt(butter(2, [da, a] if da and a else (da or a), "band" if da and a else ("high" if da else "low"), fs=R, output="sos"), x)
def reg(nome, tono=1.0, da=None, a=None, taglia=None):
    """Una registrazione: attacco a filo, tono (sotto 1 = piu grave e lenta), filtro, durata massima."""
    if nome not in _c:
        x = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(DA, nome + ".ogg"), "-f", "f32le", "-ac", "1", "-ar", str(R), "-"], capture_output=True, check=True).stdout, "<f4").astype(float)
        i = np.argmax(np.abs(x) > np.abs(x).max() * .06); _c[nome] = x[max(0, i - 60):]
    x = _c[nome]; x = np.interp(np.arange(0, len(x) - 1, tono), np.arange(len(x)), x)
    if taglia: x = x[: int(taglia * R)].copy(); k = min(len(x) // 2, int(.05 * R)); x[-k:] *= np.linspace(1, 0, k)
    if da or a: x = filtra(x, da, a)
    return x / (np.abs(x).max() + 1e-9)
def somma(dur, *pezzi):
    y = np.zeros(int(dur * R))
    for q, x, k in pezzi: i = int(q * R); m = min(len(x), len(y) - i); y[i:i + m] += x[:m] * k
    return y
def forte(*a): y = somma(*a); return np.tanh(2.6 * y / (np.abs(y).max() + 1e-9))
def cassa_vuota(x, freq, quanto, coda=.10):
    """Il corpo della cassa che risponde: poche risonanze basse e corte. Legno e plastica cambiano solo qui."""
    T = np.arange(int(.35 * R)) / R; h = sum(np.sin(2 * np.pi * f * T) * np.exp(-6.9 * T / (coda * (freq[0] / f) ** .5)) * k for f, k in zip(freq, (1, .7, .5, .35))); w = fftconvolve(np.r_[x, np.zeros(int(.3 * R))], h); w = w[: len(x) + int(.3 * R)]
    return np.r_[x, np.zeros(int(.3 * R))] + quanto * w / (np.abs(w).max() + 1e-9)
def stanza(x, quanto=.13, lunga=.5):
    T = np.arange(int(lunga * R)) / R; h = filtra(rg.normal(0, 1, len(T)) * np.exp(-6.9 * T / lunga), 250, 3500); h[: int(.012 * R)] = 0; x = np.r_[x, np.zeros(int(.3 * R))]; w = fftconvolve(x, h)[: len(x)]; return x + quanto * w / (np.abs(w).max() + 1e-9)

METALLO, PLASTICA = (142, 317, 611, 1043), (165, 390, 610, 940)
def lamiera(x, quanto, coda=.22):
    """Una piastra d'acciaio tesa: risonanze storte, niente note."""
    T = np.arange(int(.5 * R)) / R; h = sum(np.sin(2 * np.pi * f * T + i) * np.exp(-6.9 * T / (coda * (212 / f) ** .4)) * k for i, (f, k) in enumerate(((212, 1), (473, .9), (791, .7), (1334, .6), (2017, .45), (3120, .25)))); w = fftconvolve(np.r_[x, np.zeros(int(.4 * R))], h); w = w[: len(x) + int(.4 * R)]
    return np.r_[x, np.zeros(int(.4 * R))] * (1 - quanto) + quanto * w / (np.abs(w).max() + 1e-9)
def soffio(dur, forza_a=.012, coda=.5):
    """La guarnizione che sfiata."""
    T = np.arange(int(dur * R)) / R; return filtra(rg.normal(0, 1, len(T)), 2200, 9500) * np.minimum(T / forza_a, 1) * np.exp(-6.9 * T / coda) * .35
S = {
    # la cassa armi. il ferro che si infila sotto la serratura: metallo contro metallo, corto
    "ferro": (-7, lambda: stanza(cassa_vuota(somma(.40, (0, reg("metalClick", .62), .9), (.004, reg("metalPot3", .92, 500, None, .16), .55), (.022, reg("knifeSlice", .62, 900, 6000, .2), .40)), METALLO, .30), .10)),
    # leva: l'acciaio che si tende e geme
    "leva_1": (-7, lambda: stanza(lamiera(somma(.70, (0, reg("creak1", 1.12, 180), 1), (.03, reg("drawKnife2", .42, 250, 3200, .5), .35)), .55), .12)),
    "leva_2": (-6, lambda: stanza(lamiera(somma(.80, (0, reg("creak3", .92, 150), 1), (.17, reg("creak2", 1.32, 200, None, .5), .60), (.02, reg("drawKnife3", .36, 200, 2600, .6), .40), (.20, reg("metalClick", .95, 600), .35), (.255, reg("metalClick", .82, 600), .45)), .60), .12)),
    # cede: la serratura salta, la guarnizione sfiata, i quattro petali battono uno dopo l'altro
    "schianto": (-3, lambda: stanza(cassa_vuota(np.tanh(1.7 * somma(1.15, (0, reg("metalPot1", .52, None, None, .62), 1), (.002, reg("metalPot3", .70, 700, None, .45), .60), (0, reg("chop", .52, None, 900), .65), (.006, reg("metalLatch", .66, 300), .75), (.030, reg("metalClick", .74, 500), .5), (.066, reg("metalClick", 1.05, 700), .35), (.012, soffio(.7), 1),
        *[(q, reg("doorClose_%d" % (1 + i), 1.12 + .07 * i, 90, 2600, .22), k) for i, (q, k) in enumerate(((.20, .55), (.255, .45), (.29, .5), (.365, .7)))], *[(q + .006, reg("metalPot2", .70 + .06 * i, 300, 3800, .20), k) for i, (q, k) in enumerate(((.20, .28), (.255, .22), (.29, .25), (.365, .36)))])), METALLO, .35, .14), .15)),
    # ganci: scatto a molla di plastica dura con dentro il perno di metallo
    "gancio_1": (-3, lambda: stanza(forte(.30, (0, reg("metalLatch", 1.35, 700, None, .12), .8), (0, reg("bookPlace3", 1.9, 500), .8), (.055, reg("bookPlace1", 2.3, 800), .45)), .07, .3)),
    "gancio_2": (-3, lambda: stanza(forte(.30, (0, reg("metalLatch", 1.22, 700, None, .12), .8), (0, reg("bookPlace2", 1.8, 500), .8), (.060, reg("bookPlace3", 2.1, 800), .45)), .07, .3)),
    # coperchio di plastica: la guarnizione si stacca, il guscio vuoto risponde. Niente cigolio
    "plastica": (-4, lambda: stanza(cassa_vuota(forte(.75, (0, reg("handleSmallLeather", 1.15, 400), .55), (.05, reg("clothBelt", 1.25, 700, 5000, .4), .28), (.27, reg("bookPlace1", .85, 120, 2600), 1), (.335, reg("bookPlace3", 1.05, 200, 3000), .4)), PLASTICA, .55, .07), .12, .4)),
}
os.makedirs(OUT, exist_ok=True)
for nome, (picco, f) in S.items():
    x = f(); x = filtra(x, 45); v = np.where(np.abs(x) > np.abs(x).max() * .003)[0]; x = x[: v[-1] + 1]; k = min(len(x) // 3, int(.04 * R)); x[-k:] *= np.linspace(1, 0, k); x = (x / np.abs(x).max() * 10 ** (picco / 20)).astype("<f4")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", os.path.join(OUT, "mat_cassa_%s.ogg" % nome)], input=x.tobytes(), check=True); print(nome, round(len(x) / R, 2))
