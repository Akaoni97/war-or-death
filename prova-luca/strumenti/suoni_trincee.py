"""Suoni delle Trincee, creati da zero come suoni_materiali.py: passi nella neve e vento di montagna. Nessun campione esterno.
Uso: python suoni_trincee.py CARTELLA_USCITA   (serve ffmpeg con libvorbis)"""
import sys, subprocess, numpy as np
from scipy.signal import butter, sosfilt
R = 44100; OUT = sys.argv[1]; rg = np.random.default_rng(6)
def n(s): return int(s * R)
def filtra(x, da=None, a=None, ordine=2):
    if da and a: return sosfilt(butter(ordine, [da, a], "band", fs=R, output="sos"), x)
    return sosfilt(butter(ordine, da or a, "high" if da else "low", fs=R, output="sos"), x)
def salva(nome, y, media):
    y = y * 10 ** (media / 20) / np.sqrt((y ** 2).mean()); m = np.abs(y).max(); y = y if m < .9 else np.tanh(y / m * 1.6) * .9
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", f"{OUT}/{nome}.ogg"], input=y.astype("f4").tobytes(), check=True)
def passo_neve():
    """La neve scricchiola perche i granelli cedono uno dopo l'altro: tanti schiocchi piccolissimi, fitti sotto il tacco e poi sotto la punta."""
    y = np.zeros(n(.36)); tacco = rg.uniform(.0, .006); punta = rg.uniform(.10, .13)
    for centro, largo, quanti, forza in ((tacco + .022, .022, 95, 1.), (punta + .03, .035, 120, .75)):
        for q in np.abs(rg.normal(centro, largo, quanti)):
            d = n(rg.uniform(.002, .009)); f = rg.uniform(700, 4200); g = filtra(rg.normal(0, 1, d), f * .7, f * 1.5, 1) * np.exp(-5 * np.arange(d) / d); i = n(q)
            if i + d < len(y): y[i:i + d] += g / (np.abs(g).max() + 1e-9) * forza * rg.uniform(.2, 1) * (1400 / f) ** .4
    t = np.arange(len(y)) / R; y += .55 * filtra(rg.normal(0, 1, len(y)), 70, 210) * np.exp(-t / .035) * 6; y += .10 * filtra(rg.normal(0, 1, len(y)), 500, 2600) * np.exp(-((t - .06) / .06) ** 2) * 3
    return filtra(y, None, 6500) * np.minimum(1, (len(y) - np.arange(len(y))) / n(.08))
def vento(dur=26., giunta=2.):
    """Raffiche lente: un fondo scuro, una fascia che sale e scende con la forza, un filo di fischio tra le rocce. Si richiude da solo."""
    N = n(dur + giunta); t = np.arange(N) / R; forza = np.interp(t, np.linspace(0, dur + giunta, 15), rg.uniform(.25, 1., 15)); k = np.hanning(n(2.5)); k /= k.sum(); forza = np.convolve(np.pad(forza, n(1.5), mode="edge"), k, "same")[n(1.5):n(1.5) + N]
    b = rg.normal(0, 1, N); y = filtra(b, 45, 190) * 1.1 * (.5 + .5 * forza)
    for basso, alto, lim in ((190, 420, .2), (420, 900, .45), (900, 1700, .7)): y += filtra(rg.normal(0, 1, N), basso, alto) * np.clip((forza - lim) / (1 - lim), 0, 1) ** 1.4 * (.9 if basso < 400 else .55 if basso < 800 else .22)
    f = 520 + 170 * forza; fase = np.cumsum(f + 9 * np.sin(2 * np.pi * .7 * t)) / R; y += .05 * np.sin(2 * np.pi * fase) * filtra(np.abs(rg.normal(0, 1, N)), None, 3) * np.clip(forza - .5, 0, 1) * 2
    g = n(giunta); w = np.sqrt(np.linspace(0, 1, g)); y[:g] = y[:g] * w + y[-g:] * w[::-1]; return y[:-g]
for i in range(3): salva(f"passo_neve_{i + 1}", passo_neve(), -37.)
salva("amb_vento_monte", vento(), -39.)
