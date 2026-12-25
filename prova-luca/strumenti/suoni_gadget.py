"""I suoni della SOPRAVVIVENZA A ORDE, creati da zero con gli attrezzi di suoni_morti.py: nessun campione esterno.
Uso: python suoni_gadget.py CARTELLA_USCITA   (serve ffmpeg con libvorbis)"""
from suoni_morti import *
def tono(N, f, armoniche=(1, .3, .12)): t = np.arange(N) / R; return sum(a * np.sin(2 * np.pi * f * (k + 1) * t) for k, a in enumerate(armoniche))
def inizio():
    """Una sirena lontana che sale e ricade, e tre colpi di tamburo sotto."""
    N = n(4.2); f = 235 * curva(N, [(0, .55), (.30, 1.5), (.55, 1.5), (1, .5)]); fase = 2 * np.pi * np.cumsum(f) / R; y = np.tanh(1.6 * np.sin(fase) + .7 * np.sin(2 * fase + .4)) + .35 * np.sin(1.5 * fase)
    y = filtra(y, 180, 1500, 1) * curva(N, [(0, 0), (.12, .8), (.55, .8), (1, 0)]) * .55
    for q, k in ((.05, 1.), (.62, .8), (1.19, 1.1)): tonfo(y, q, 48, .55, 1.3 * k); colpo(y, q, .10, 80, 700, .7 * k)
    return stanza(np.tanh(y), 2.4, .5)
def respinta():
    """Due corni larghi, il secondo piu alto: si respira."""
    N = n(3.0); y = np.zeros(N)
    for q, note, d in ((0., (110, 164.8, 220), 1.1), (.55, (146.8, 220, 293.7), 2.3)):
        m = n(d); i = n(q); forza = curva(m, [(0, 0), (.06, 1), (.45, .6), (1, 0)])
        for h in note: y[i:i + m] += tono(m, h * 1.0, (1, .5, .33, .2, .1)) * forza * .25 + tono(m, h * 1.004, (1, .4, .2)) * forza * .15
    y = filtra(y, 70, 1900, 1); tonfo(y, .55, 55, .7, .9); return stanza(np.tanh(y * 1.1), 2.2, .4)
def sveglia():
    """Quattro bip insistenti e la radio che gracchia sotto."""
    N = n(2.0); y = .05 * rumore(N, 500, 3500, 1) * lento(N, 30, .5)
    for g in (0., 1.0):
        for k in range(4): m = n(.075); i = n(g + .02 + .125 * k); q = np.sign(tono(m, 1960, (1,))) * .5 + tono(m, 1960, (1, .5, .4)); y[i:i + m] += q * np.minimum(1, np.minimum(np.arange(m), m - np.arange(m)) / 90) * .7
    return stanza(filtra(y, 350, 7000, 1), .5, .12)
def torretta():
    """Due colpi secchi e la canna che torna indietro."""
    N = n(.75); y = np.zeros(N)
    for q in (.0, .075): tonfo(y, q, 95, .11, 1.3); colpo(y, q, .05, 700, 7500, 1.7, 7); colpo(y, q, .16, 160, 1500, .9, 6); colpo(y, q + .035, .014, 2200, 7000, .5)
    for q in (.30, .37, .46): colpo(y, q, .012, 3500, 9000, .25); m = n(.05); t = np.arange(m) / R; i = n(q); y[i:i + m] += .10 * np.sin(2 * np.pi * rg.uniform(3800, 5200) * t) * np.exp(-t * 70)
    return stanza(np.tanh(y * 1.3), .7, .16)
def torretta_su():
    """Zampe che scattano, un motorino, due bip: e pronta."""
    N = n(1.6); y = np.zeros(N)
    for q in (.02, .16, .27): colpo(y, q, .03, 900, 5000, 1.0); tonfo(y, q, 160, .08, .7)
    m = n(.55); f = 190 * curva(m, [(0, .6), (.2, 1.5), (.8, 1.6), (1, .9)]); fase = 2 * np.pi * np.cumsum(f) / R; i = n(.45); y[i:i + m] += .30 * filtra(np.sign(np.sin(fase)) + .5 * np.sin(5 * fase), 250, 3800, 1) * curva(m, [(0, 0), (.1, 1), (.9, 1), (1, 0)]); colpo(y, 1.0, .03, 700, 4500, 1.1)
    for q, h in ((1.12, 1320), (1.24, 1760)): m = n(.08); i = n(q); y[i:i + m] += .35 * tono(m, h, (1, .2)) * np.sin(np.pi * np.arange(m) / m) ** .5
    return stanza(y, .5, .12)
def torretta_giu():
    """A secco: due scatti a vuoto e il motorino che si siede."""
    N = n(1.2); y = np.zeros(N)
    for q in (.0, .14): colpo(y, q, .018, 1500, 6500, 1.0)
    m = n(.7); f = 260 * curva(m, [(0, 1.1), (1, .25)]); fase = 2 * np.pi * np.cumsum(f) / R; i = n(.3); y[i:i + m] += .32 * filtra(np.sign(np.sin(fase)), 120, 2600, 1) * curva(m, [(0, 0), (.08, 1), (1, 0)]); tonfo(y, .95, 90, .15, .6); return stanza(y, .5, .12)
def adrenalina():
    """La molla, il soffio, e il cuore che parte."""
    N = n(2.2); y = np.zeros(N); colpo(y, .0, .03, 1200, 6500, 1.2); m = n(.28); y[n(.03):n(.03) + m] += .5 * rumore(m, 3000, 9500, 1) * np.exp(-4 * np.arange(m) / m)
    q = .42; passo = .42
    while q < 1.95: tonfo(y, q, 58, .14, 1.2); tonfo(y, q + .11, 70, .11, .8); q += passo; passo *= .80 if passo > .27 else 1
    return stanza(np.tanh(y * 1.2), .3, .06)
def cassa():
    """Un tonfo pesante, il legno che si assesta."""
    N = n(1.1); y = np.zeros(N); tonfo(y, .0, 58, .30, 1.5); colpo(y, .0, .16, 120, 1700, 1.3)
    for q, k in ((.17, .6), (.29, .35), (.36, .2)): tonfo(y, q, 85, .12, .8 * k); colpo(y, q, .05, 250, 2400, k)
    return stanza(np.tanh(y), .8, .2)

if __name__ == "__main__":
    for nome, y, media in (("inizio", inizio(), -18.), ("respinta", respinta(), -19.), ("sveglia", sveglia(), -21.), ("torretta", torretta(), -16.), ("torretta_su", torretta_su(), -21.), ("torretta_giu", torretta_giu(), -22.), ("adrenalina", adrenalina(), -19.), ("cassa", cassa(), -17.)): salva("orde_" + nome, y, media)
