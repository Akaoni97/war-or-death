"""Voci dei morti, create da zero: nessun campione esterno. Una gola finta (impulsi irregolari e fiato) passa nelle risonanze della bocca.
Uso: python suoni_zombie.py CARTELLA_USCITA   (serve ffmpeg con libvorbis)"""
import sys, subprocess, numpy as np
from scipy.signal import butter, sosfilt
R = 44100; OUT = sys.argv[1]; rg = np.random.default_rng(13)
def n(s): return int(s * R)
def filtra(x, da=None, a=None, ordine=2):
    if da and a: return sosfilt(butter(ordine, [da, a], "band", fs=R, output="sos"), x)
    return sosfilt(butter(ordine, da or a, "high" if da else "low", fs=R, output="sos"), x)
def salva(nome, y, media):
    y = y * 10 ** (media / 20) / np.sqrt((y ** 2).mean()); m = np.abs(y).max(); y = y if m < .9 else np.tanh(y / m * 1.6) * .9
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", f"{OUT}/{nome}.ogg"], input=y.astype("f4").tobytes(), check=True)
def curva(N, punti): x, y = zip(*punti); return np.interp(np.linspace(0, 1, N), x, y)
def lento(N, hz, forza): k = max(4, int(N / R * hz) + 2); return 1 + forza * np.interp(np.arange(N), np.linspace(0, N, k), rg.normal(0, 1, k))
def gola(N, tono, gracchia, fiato):
    """Impulsi della glottide: tono che trema, un impulso ogni tanto salta o arriva fiacco. E quello che fa raschiare la voce."""
    f = tono * lento(N, 14, .035) * lento(N, 60, .02); fase = np.cumsum(f) / R; giro = np.floor(fase).astype(int); q = fase - giro
    forza = np.where(rg.random(giro.max() + 2) < gracchia, rg.uniform(.05, .45, giro.max() + 2), rg.uniform(.75, 1.1, giro.max() + 2)); forza[1::2] *= 1 - .45 * gracchia
    onda = np.where(q < .62, np.sin(np.pi * q / .62) ** 2 * (1 - .4 * q), 0.) ; onda = np.diff(onda, prepend=0) * R / f * .12
    aria = filtra(rg.normal(0, 1, N), 300, 6500, 1) * (.35 + .65 * (q < .62)); return onda * forza[giro] + fiato * aria
def bocca(x, vocali):
    """Tre risonanze che si spostano: si filtra a pezzi sovrapposti."""
    N = len(x); passo = n(.03); w = np.hanning(2 * passo); y = np.zeros(N + 4 * passo); x = np.pad(x, (n(.02), 4 * passo))
    for i in range(0, N, passo):
        pezzo = x[i:i + 2 * passo + n(.02)]
        for f, b, g in vocali(min(1, i / N)):
            y[i:i + 2 * passo] += g * filtra(pezzo, max(60, f - b), f + b, 1)[n(.02):] * w
    return y[:N]
def tra(a, b): return lambda t: [(x[0] + (z[0] - x[0]) * t, x[1] + (z[1] - x[1]) * t, x[2] + (z[2] - x[2]) * t) for x, z in zip(a, b)]
U = [(330, 70, 1.), (720, 110, .5), (2250, 220, .10)]; O = [(480, 90, 1.), (900, 130, .6), (2400, 240, .13)]; A = [(760, 130, 1.), (1220, 180, .8), (2600, 300, .32)]; E = [(560, 110, 1.), (1750, 220, .6), (2500, 300, .35)]
def busto(y): return y + .8 * filtra(y, 70, 190) + .25 * filtra(np.tanh(y / (np.abs(y).max() + 1e-9) * 4), 150, 2400)
def stanza(y, coda=.9, quanto=.22):
    k = rg.normal(0, 1, n(coda)) * np.exp(-6 * np.arange(n(coda)) / n(coda)); k = filtra(k, 150, 3200); k /= np.sqrt((k ** 2).sum()); L = len(y) + len(k); m = 1 << int(np.ceil(np.log2(L)))
    r = np.fft.irfft(np.fft.rfft(y, m) * np.fft.rfft(k, m), m)[:L]; return np.pad(y, (0, len(k))) + quanto * r
def lamento(dur, tono, da, a):
    N = n(dur); f = tono * curva(N, [(0, .86), (.25, 1.08), (.6, 1.), (1, .72)]); forza = curva(N, [(0, 0), (.12, .7), (.35, 1), (.7, .75), (1, 0)]) * lento(N, 9, .12)
    return stanza(busto(bocca(gola(N, f, .55, .10) * forza, tra(da, a))))
def morso():
    """Un ringhio corto, i denti che si chiudono, la stoffa e la carne che cedono."""
    N = n(.75); g = busto(bocca(gola(N, 92 * curva(N, [(0, 1), (.3, 1.5), (1, .8)]), .7, .3) * curva(N, [(0, 0), (.08, 1), (.4, .8), (1, 0)]), tra(E, O))); y = g / np.abs(g).max()
    t = np.arange(N) / R; y += 1.1 * filtra(rg.normal(0, 1, N), 900, 3800) * np.exp(-((t - .06) / .008) ** 2)
    for q in np.sort(rg.uniform(.07, .42, 46)): d = n(rg.uniform(.004, .022)); i = n(q); f = rg.uniform(350, 2600); y[i:i + d] += filtra(rg.normal(0, 1, d), f * .6, f * 1.6, 1) * np.exp(-4 * np.arange(d) / d) * rg.uniform(.3, 1.3)
    return stanza(y, .4, .10)
def urlo():
    """Sale, si spezza in due note e resta li."""
    N = n(1.9); f = curva(N, [(0, 260), (.10, 520), (.22, 840), (.55, 930), (.85, 760), (1, 420)]); forza = curva(N, [(0, 0), (.06, .5), (.2, 1), (.7, .95), (1, 0)]) * lento(N, 24, .16)
    y = gola(N, f, .35, .30) + .7 * gola(N, f * .503, .5, .2) + .35 * gola(N, f * 1.36, .4, .1); return stanza(busto(bocca(y * forza, tra(E, A))), 1.6, .42)
def orda():
    """Tanti lontani, tutti insieme, e un tamburo di piedi."""
    N = n(4.2); y = np.zeros(N + n(3)); V = [U, O, A, E]
    for _ in range(22):
        d = rg.uniform(1.1, 2.4); g = lamento(d, rg.uniform(72, 150), V[rg.integers(4)], V[rg.integers(4)]); g = filtra(g / np.abs(g).max(), None, rg.uniform(900, 2600), 1); i = n(rg.uniform(0, 2.6)); g = g[:len(y) - i]; y[i:i + len(g)] += g * rg.uniform(.3, 1)
    t = np.arange(len(y)) / R; y *= np.interp(t, [0, 1.2, 3., 5., t[-1]], [.15, 1, 1, .2, 0])
    for q in rg.uniform(.6, 4.2, 70): d = n(.09); i = n(q); y[i:i + d] += filtra(rg.normal(0, 1, d), 60, 260) * np.exp(-6 * np.arange(d) / d) * rg.uniform(1, 3)
    return y[:n(5.4)] * np.minimum(1, (n(5.4) - np.arange(n(5.4))) / n(.5))
if __name__ == "__main__":
    for i, (d, h, a, b) in enumerate([(1.9, 88, U, O), (1.35, 112, O, U), (2.3, 76, O, A), (1.1, 128, E, O)]): salva(f"zombie_lamento_{i + 1}", lamento(d, h, a, b), -27.)
    for i in range(2): salva(f"zombie_morso_{i + 1}", morso(), -21.)
    salva("zombie_urlo", urlo(), -17.); salva("zombie_orda", orda(), -20.)
