"""Vetri, ossa, ferri e le due armi trovate della Sopravvivenza zombie: create da zero, nessun campione esterno.
Uso: python suoni_finestre.py CARTELLA_EFFETTI CARTELLA_ARMI   (serve ffmpeg con libvorbis)"""
import sys, subprocess, numpy as np
from scipy.signal import butter, sosfilt
R = 44100; rg = np.random.default_rng(29)
def n(s): return int(s * R)
def filtra(x, da=None, a=None, o=2): return sosfilt(butter(o, [da, a] if da and a else (da or a), "band" if da and a else ("high" if da else "low"), fs=R, output="sos"), x)
def salva(dove, nome, y, picco):
    y = y / np.abs(y).max(); y = np.tanh(y * 1.25) / np.tanh(1.25) * picco; k = min(n(.03), len(y)); y[-k:] *= np.linspace(1, 0, k)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", f"{dove}/{nome}.ogg"], input=y.astype("f4").tobytes(), check=True)
def rumore(N): return rg.normal(0, 1, N)
def metti(y, t, x, g=1.): i = n(t); m = min(len(x), len(y) - i); y[i:i + m] += g * x[:m]
def stanza(y, coda, quanto, a=5200):
    k = filtra(rumore(n(coda)) * np.exp(-6.5 * np.arange(n(coda)) / n(coda)), 160, a); k /= np.sqrt((k ** 2).sum()); L = len(y) + len(k); m = 1 << int(np.ceil(np.log2(L)))
    return np.pad(y, (0, len(k))) + quanto * np.fft.irfft(np.fft.rfft(y, m) * np.fft.rfft(k, m), m)[:L]
def coccio(grande):
    """Un pezzo di vetro che batte: pochi modi alti, non accordati, che si spengono in fretta."""
    f0 = rg.uniform(1500, 3200) / (0.5 + grande); d = .05 + .16 * grande; t = np.arange(n(d * 3)) / R; y = np.zeros(len(t))
    for q in (1, 1.58, 2.21, 2.94, 3.77, 4.9):
        f = f0 * q * rg.uniform(.96, 1.04)
        if f < 17000: y += np.sin(2 * np.pi * f * t + rg.uniform(0, 6)) * np.exp(-t / (d / q ** .6)) * rg.uniform(.4, 1) / q ** .5
    y[:n(.002)] += rumore(n(.002)) * 1.4; return y / np.abs(y).max()
def vetrata(seme):
    y = np.zeros(n(2.1)); t = np.arange(n(.16)) / R
    metti(y, 0, np.sin(2 * np.pi * 92 * t * (1 - t)) * np.exp(-t * 26), .9)                                # il calcio del fucile
    metti(y, .004, filtra(rumore(n(.30)), 1800, 15000) * np.exp(-np.arange(n(.30)) / R * 17), 1.15)       # la lastra che cede
    for _ in range(90): metti(y, .01 + rg.exponential(.10), coccio(rg.uniform(0, .5)), rg.uniform(.08, .45))
    for _ in range(46): metti(y, .26 + abs(rg.normal(.12, .17)), coccio(rg.uniform(.2, 1)), rg.uniform(.10, .5))   # i pezzi arrivano a terra
    for _ in range(22): metti(y, .60 + rg.exponential(.32), coccio(rg.uniform(0, .3)), rg.uniform(.03, .14))
    return stanza(y, .9, .22, 9000)
def crepa():
    y = np.zeros(n(.7)); t = np.arange(n(.12)) / R; metti(y, 0, np.sin(2 * np.pi * 120 * t) * np.exp(-t * 34), .9)
    for q in np.sort(rg.exponential(.055, 26)): metti(y, q, coccio(rg.uniform(0, .4)), rg.uniform(.12, .7))
    return stanza(y, .5, .16, 9000)
def raschia():
    """Il ferro striscia sul telaio e i denti di vetro saltano via."""
    N = n(.34); g = filtra(rumore(N), 2400, 9000) * np.interp(np.arange(N) / N, [0, .15, .8, 1], [0, 1, .7, 0]) * (1 + .6 * np.sign(np.sin(np.arange(N) / R * 2 * np.pi * 61))); y = np.zeros(n(.95)); metti(y, 0, g / np.abs(g).max(), .38)
    for _ in range(17): metti(y, rg.uniform(.02, .34), coccio(rg.uniform(.1, .6)), rg.uniform(.15, .6))
    for _ in range(12): metti(y, .30 + rg.exponential(.12), coccio(rg.uniform(.1, .8)), rg.uniform(.08, .35))
    return stanza(y, .5, .14, 9000)
def scavalca():
    """Stoffa sul davanzale, l'equipaggiamento che balla, i piedi di la."""
    y = np.zeros(n(1.25))
    for a, b, g in ((.02, .30, .5), (.34, .34, .7)): N = n(b); metti(y, a, filtra(rumore(N), 500, 3800) * np.sin(np.pi * np.linspace(0, 1, N)) ** 1.5 * (1 + .5 * np.interp(np.arange(N), np.linspace(0, N, 14), rg.normal(0, 1, 14))), g * .28)
    for q in (.10, .21, .47, .60, .97): t = np.arange(n(.07)) / R; f = rg.uniform(900, 2600); metti(y, q, (np.sin(2 * np.pi * f * t) + .6 * np.sin(2 * np.pi * f * 2.31 * t)) * np.exp(-t * 70), .12)
    for q, g in ((.05, .5), (.93, 1.), (1.02, .65)): t = np.arange(n(.13)) / R; metti(y, q, np.sin(2 * np.pi * 85 * t) * np.exp(-t * 32) + .35 * filtra(rumore(len(t)), 200, 1600) * np.exp(-t * 48), g * .8)
    return stanza(y, .4, .10)
def osso():
    y = np.zeros(n(.5)); t = np.arange(n(.10)) / R; metti(y, 0, np.sin(2 * np.pi * 110 * t) * np.exp(-t * 30), .8)
    for q in (.0, .012, .021, .034, .06): N = n(.018); metti(y, .02 + q, filtra(rumore(N), 700, 5200) * np.exp(-np.arange(N) / N * 6), rg.uniform(.5, 1.))
    return stanza(y, .3, .10)
def taglio():
    N = n(.16); y = np.zeros(n(.5)); metti(y, 0, filtra(rumore(N), 3000, 12000) * np.interp(np.arange(N) / N, [0, .3, 1], [0, 1, 0]), .35)
    for _ in range(16): d = n(rg.uniform(.004, .014)); metti(y, rg.uniform(.05, .22), filtra(rumore(d), 500, 2600, 1) * np.exp(-np.arange(d) / d * 4), rg.uniform(.2, .8))
    return stanza(y, .25, .08)
def ferro(ascia):
    y = np.zeros(n(.7)); N = n(.10); metti(y, 0, filtra(rumore(N), 400, 2400) * np.linspace(0, 1, N) ** 3, .14); t = np.arange(n(.2)) / R   # l'aria, poi il colpo
    metti(y, .09, np.sin(2 * np.pi * (70 if ascia else 88) * t) * np.exp(-t * 24), 1.); metti(y, .09, filtra(rumore(n(.06)), 300, 3000) * np.exp(-np.arange(n(.06)) / R * 60), .7)
    for _ in range(30 if ascia else 14): d = n(rg.uniform(.004, .018)); metti(y, .10 + rg.uniform(0, .20), filtra(rumore(d), 350, 2200, 1) * np.exp(-np.arange(d) / d * 4), rg.uniform(.15, .7))
    if ascia: metti(y, .092, sum(np.sin(2 * np.pi * f * t) * np.exp(-t * 28) for f in (1240, 2870, 4310)), .10)
    return stanza(y, .35, .12)
# --- armi
def botto(corpo, fine, basso, lampo, giu):
    t = np.arange(n(.55)) / R; y = np.sin(2 * np.pi * (basso * t + 14 * (1 - np.exp(-t * 30)) / 30)) * np.exp(-t * giu) * 1.1
    y += filtra(rumore(len(t)), 90, corpo) * np.exp(-t * giu * 1.5) * 1.5 + filtra(rumore(len(t)), 1500, fine) * np.exp(-t * 60) * lampo; y[:n(.0015)] += 2.4 * lampo * rumore(n(.0015)); return np.tanh(y * 1.9)
def scatto(f, d=.045): t = np.arange(n(d)) / R; return (filtra(rumore(len(t)), f * .6, f * 1.8, 1) * 1.2 + np.sin(2 * np.pi * f * 1.4 * t) * .4) * np.exp(-t * 95)
def pompa(t0, y, g):
    for q, f in ((0, 1500), (.05, 2300), (.17, 1300), (.22, 2600)): metti(y, t0 + q, scatto(f * rg.uniform(.95, 1.05)), g)
    for q in (.02, .18): N = n(.05); metti(y, t0 + q, filtra(rumore(N), 900, 4200) * np.sin(np.pi * np.linspace(0, 1, N)), g * .22)
def sala(y, coda, quanto): return stanza(y, coda, quanto, 3600)
def muta():
    """Il gas resta nel tubo: si sente l'otturatore piu del colpo."""
    t = np.arange(n(.16)) / R; y = filtra(rumore(len(t)), 220, 1500) * np.exp(-t * 42) * .9 + np.sin(2 * np.pi * 145 * t) * np.exp(-t * 48) * .6; metti(y, .012, scatto(2500, .03), .5); metti(y, .046, scatto(1800, .03), .42); return y
if __name__ == "__main__":
    E, A = sys.argv[1:3]
    for i in range(3): salva(E, f"vetrata_{i + 1}", vetrata(i), .85)
    salva(E, "vetro_crepa", crepa(), .6); salva(E, "scavalca", scavalca(), .5); salva(E, "osso", osso(), .8); salva(E, "taglio", taglio(), .55); salva(E, "ferro_colpo", ferro(False), .8); salva(E, "ferro_ascia", ferro(True), .85)
    for i in range(2): salva(E, f"vetro_raschia_{i + 1}", raschia(), .55)
    for i in range(2): salva(A, f"sparo_pompa_{i + 1}", sala(botto(2800, 12000, 58, 1.9, 11 + i), .5, .35), .95)
    salva(A, "sparo_pompa_lontano", filtra(sala(botto(700, 2000, 52, .1, 8), 1.4, .8), None, 900), .6); c = np.zeros(n(1.7)); metti(c, 0, sala(botto(900, 3000, 55, .1, 9), 1.1, 1.4), .5); pompa(.55, c, .55); salva(A, "coda_pompa_sala", c, .55)
    y = np.zeros(n(1.5))
    for q in (.05, .42, .79): metti(y, q, scatto(1100, .05), .9); metti(y, q + .05, scatto(1900, .04), .5)
    pompa(1.08, y, 1.); salva(A, "ricarica_pompa", stanza(y, .3, .08), .5)
    for i in range(3):
        y = np.zeros(n(.45))
        for k in range(3): metti(y, k * .075, muta(), rg.uniform(.85, 1.))
        salva(A, f"raffica_silenziata_{i + 1}", stanza(y, .25, .10, 2500), .5)
    salva(A, "raffica_silenziata_lontano", filtra(np.pad(muta(), (0, n(.3))), None, 700), .16); salva(A, "coda_silenziata_sala", stanza(muta() * .2, .5, .5, 1800), .10)
    y = np.zeros(n(1.2)); [metti(y, q, scatto(f, .05), g) for q, f, g in ((.12, 1500, .9), (.36, 700, .5), (.48, 1300, 1.), (.80, 2000, .7), (.94, 2400, .8), (1.02, 1600, .8))]; salva(A, "ricarica_silenziata", stanza(y, .25, .07), .45)
