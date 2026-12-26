"""I suoni delle difese di DIFENDI O MUORI, creati da zero con gli attrezzi di suoni_morti.py: nessun campione esterno.
Uso: python suoni_difese.py CARTELLA_USCITA   (serve ffmpeg con libvorbis)"""
from suoni_morti import *
def sirena():
    """La sirena a manovella: due trombe quasi uguali che salgono, tengono e ricadono."""
    N = n(4.6); forma = curva(N, [(0, .30), (.30, 1.), (.62, 1.), (1, .34)]); y = np.zeros(N); t = np.arange(N) / R
    for hz, k in ((455, 1.), (459.5, .8), (341, .45)):
        fase = 2 * np.pi * np.cumsum(hz * forma * (1 + .004 * np.sin(2 * np.pi * 5.2 * t))) / R; y += k * np.tanh(2.6 * np.sin(fase) + .9 * np.sin(2 * fase + .5))
    y = filtra(y, 220, 3600, 1) + .06 * rumore(N, 300, 2500, 1) * forma; y *= curva(N, [(0, 0), (.10, .7), (.32, 1), (.66, 1), (1, 0)]) * .5
    return stanza(np.tanh(y), 2.2, .35)
def fiammata():
    """La valvola, l'accensione e il getto che ruggisce."""
    N = n(1.7); t = np.arange(N) / R; y = np.zeros(N); colpo(y, .0, .02, 2500, 8000, .7); tonfo(y, .06, 62, .30, 1.3)
    forza = curva(N, [(0, 0), (.05, .2), (.09, 1), (.60, .85), (1, 0)]); y += rumore(N, 60, 700, 1) * forza * (1 + .35 * np.sin(2 * np.pi * 17 * t + 2 * np.sin(2 * np.pi * 3 * t))) * 1.1 + rumore(N, 900, 6500, 1) * forza ** 2 * .35
    return stanza(np.tanh(y * 1.2), .8, .15)
def mortaio():
    """La bomba che scivola nella canna, e il tonfo cavo della partenza."""
    N = n(1.5); y = np.zeros(N); m = n(.16); y[:m] += .22 * rumore(m, 1500, 5000, 1) * np.linspace(.3, 1, m); colpo(y, .17, .012, 1800, 6000, .7)
    tonfo(y, .20, 74, .34, 2.0); colpo(y, .20, .09, 110, 1100, 1.6); m = n(.5); t = np.arange(m) / R; i = n(.20); y[i:i + m] += .55 * np.sin(2 * np.pi * 236 * t) * np.exp(-t * 13) + .25 * np.sin(2 * np.pi * 512 * t) * np.exp(-t * 19)
    return stanza(np.tanh(y * 1.2), 1.4, .28)
def fischio():
    """La bomba che arriva dall'alto."""
    N = n(.95); f = curva(N, [(0, 1750), (1, 620)]); y = np.sin(2 * np.pi * np.cumsum(f) / R) * .5 + rumore(N, 700, 3500, 1) * .22; y *= curva(N, [(0, 0), (.25, .35), (.92, 1), (1, .2)]); return stanza(y * .6, .5, .15)
def cancello():
    """I cardini, il battente e il catenaccio."""
    N = n(1.2); y = np.zeros(N); cigolio(y, .0, .42, 330, .5); tonfo(y, .50, 78, .20, 1.3); colpo(y, .50, .08, 200, 2200, 1.1)
    for q, hz in ((.70, 1450), (.74, 2150)): colpo(y, q, .02, 1500, 7000, .7); m = n(.18); t = np.arange(m) / R; i = n(q); y[i:i + m] += .22 * np.sin(2 * np.pi * hz * t) * np.exp(-t * 26)
    return stanza(np.tanh(y), .6, .16)
def sblocco():
    """La corrente che corre lungo il cavo, poi lo scatto del lucchetto e il quadro che si accende."""
    N = n(1.7); t = np.arange(N) / R; y = np.zeros(N); m = n(.55); q = np.arange(m) / m; f = curva(m, [(0, 95), (1, 210)]); y[:m] += np.tanh(3 * np.sin(2 * np.pi * np.cumsum(f) / R)) * q * .34 + rumore(m, 2500, 9000, 1) * (rg.random(m) > .985).astype(float) * q * 2.2
    colpo(y, .55, .018, 1800, 8000, 1.3); tonfo(y, .55, 92, .16, 1.2); colpo(y, .64, .012, 2600, 9000, .7)
    for k, hz in enumerate((392, 587.3, 784)): i = n(.60 + .07 * k); m = N - i; y[i:] += .16 * np.sin(2 * np.pi * hz * t[:m]) * np.exp(-t[:m] * 3.4)
    y += .10 * np.sin(2 * np.pi * 100 * t) * curva(N, [(0, 0), (.34, 0), (.38, 1), (1, 0)]); return stanza(np.tanh(y * 1.1), .9, .2)

if __name__ == "__main__":
    for nome, y, media in (("sirena", sirena(), -15.), ("fiammata", fiammata(), -16.), ("mortaio", mortaio(), -16.), ("fischio", fischio(), -19.), ("cancello", cancello(), -20.), ("sblocco", sblocco(), -18.)): salva("difese_" + nome, y, media)
