"""Spari, code d'ambiente e spari lontani: solo registrazioni di armi vere (fonti e licenze in docs/CREDITI-AUDIO.md).
Uso: python suoni_armi.py FONTI USCITA [armi, oppure altri suoni, separati da virgola]   (serve ffmpeg con libvorbis)
FONTI/ffsl = The Free Firearm Sound Library estratta; FONTI/fs/N/N.ogg = suono N di freesound.
Un'arma registrata da vicino e uno schiocco di 10 millesimi: qui la coda vera, che c'e ma e bassissima, viene alzata fino a una curva scelta (modella)."""
import sys, os, subprocess, numpy as np
from concurrent.futures import ProcessPoolExecutor
from scipy.signal import butter, sosfiltfilt, sosfilt, fftconvolve, resample_poly, lfilter
R = 44100
def n(s): return int(round(s * R))
def db(x): return 10 ** (x / 20)

# --- leggere e ripulire
def leggi(f, da=0.0, dura=None, canale=None):
    a = ["ffmpeg", "-v", "error"] + (["-ss", "%.4f" % da] if da > 0 else []) + (["-t", "%.4f" % dura] if dura else []) + ["-i", f]
    if canale is None: a += ["-ac", "1"]
    else: a += ["-af", "pan=mono|c0=c%d" % canale]   # un microfono solo: sommare i due lati cancella le alte
    x = np.frombuffer(subprocess.run(a + ["-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout, "<f4").astype(float)
    assert len(x) > 100, f; return x
def filtra(x, da=None, a=None, ordine=2):
    if da and a: return sosfiltfilt(butter(ordine, [da, a], "band", fs=R, output="sos"), x)
    return sosfiltfilt(butter(ordine, da or a, "high" if da else "low", fs=R, output="sos"), x)
def passa(x, da=None, a=None, ordine=2): return sosfilt(butter(ordine, da or a, "high" if da else "low", fs=R, output="sos"), x)   # senza preavviso prima del colpo
def campana(x, f, guadagno, q=.9):
    A = db(guadagno / 2); w = 2 * np.pi * f / R; al = np.sin(w) / (2 * q); b = np.array([1 + al * A, -2 * np.cos(w), 1 - al * A]); a = np.array([1 + al / A, -2 * np.cos(w), 1 - al / A]); return lfilter(b / a[0], a / a[0], x)
def colpo(f, t, dura, canale=0, anticipo=.0012):
    """Taglia dal file il colpo che parte intorno a t, allineato all'attacco."""
    x = leggi(f, max(0, t - .06), dura + .16, canale); z = np.abs(x[:n(.16)]); i = int(np.argmax(z > z.max() * .22)); x = x[max(0, i - n(anticipo)):][:n(dura)].copy()
    k = n(.0006); x[:k] *= np.linspace(0, 1, k); return x / np.abs(x).max()
def intona(x, quanto):
    """quanto < 1: piu grave e piu lungo, come un calibro piu grosso."""
    if abs(quanto - 1) < .004: return x
    p = int(round(1000 / quanto)); return resample_poly(x, p, 1000)
def livello(x, ms):
    k = max(1, n(ms / 1000)); w = np.hanning(k * 2 + 1); w /= w.sum(); return np.sqrt(np.maximum(np.convolve(x * x, w, "same"), 1e-14))
def modella(x, curva, tetto=40.0):
    """Porta l'inviluppo sulla curva {millesimi: dB}. I transitori piu corti di 2 ms restano quelli della registrazione."""
    y = filtra(x, 28); e = 20 * np.log10(livello(y, 2.2) + 1e-7); T = np.maximum(np.arange(len(y)) / R * 1000, .5); p = sorted(curva.items())
    voluto = np.interp(np.log(T), np.log([a for a, _ in p]), [b for _, b in p]); g = np.clip(voluto - e, -30, tetto); k = n(.003); g = np.convolve(np.r_[np.full(k, g[0]), g, np.full(k, g[-1])], np.ones(2 * k + 1) / (2 * k + 1), "valid"); return y * db(g)
def taglia(x): return x / (1 + np.abs(x) ** 3) ** (1 / 3)   # morbido: passa intero sotto meta scala, non supera mai 1
def forza(x, s=.25): return 20 * np.log10(np.sqrt((x[:n(s)] ** 2).mean()) + 1e-9)
def spingi(x, voluta, tetto):
    """Alza il colpo contro il limite finche nei primi 250 ms ha la forza voluta (dB): e questo che fa sentire la botta, non il picco."""
    x = picco(x, 0); a, b = -6.0, 26.0
    for _ in range(22):
        m = (a + b) / 2
        if forza(taglia(x * db(m)) * db(tetto)) < voluta: a = m
        else: b = m
    return taglia(x * db(a)) * db(tetto), a
def lungo(x, k): return np.r_[x, np.zeros(max(0, k - len(x)))][:k]
def somma(*pezzi):
    """pezzi: (secondo d'inizio, suono, dB)"""
    y = np.zeros(max(n(q) + len(x) for q, x, _ in pezzi))
    for q, x, d in pezzi: y[n(q):n(q) + len(x)] += x * db(d)
    return y
def sfuma(x, dura): k = n(dura); x = x.copy(); x[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2; return x
def picco(x, d): return x / (np.abs(x).max() + 1e-12) * db(d)

# --- le armi. vicino/mezzo: file e istanti dei colpi; tono: calibro; curva: quanto dura la botta; petto: colpo basso; schiocco: alte del colpo
L = "ffsl/Prepared SFX Library/"
ARMI = {
    # AR-15 5.56: secca, davanti, tanta aria sulle medie
    "assalto": dict(vicino=(L + "AR-15/D_32P.wav", [.703, 5.647]), mezzo=(L + "AR-15/D_24P.wav", [.548, 3.909]), varianti=4, dura=.42, tono=1.05, curva={.5: -3, 4: -4, 15: -5, 40: -7, 80: -11, 150: -19, 260: -30, 420: -46}, petto=(-13, 118, .07), eq=[(110, -3.0), (330, -3.0), (2700, 6.0), (6500, 4.0)], ferro=(263513, [4.23, 3.45], .16, 1.1, .046, -15), forza=-13.0, tetto=-1.5),
    # Carl Gustaf m/45 9 mm: mitra leggero, ferraglia che si sente, poco basso
    "medico": dict(vicino=(L + "Carl Gustav M45/G_31P.wav", [.310, 3.501, 6.727]), mezzo=(L + "Carl Gustav M45/G_20P.wav", [.347, 2.259, 5.266]), varianti=4, dura=.30, tono=1.16, curva={.5: -3, 4: -4.5, 15: -6.5, 40: -9.5, 80: -15, 150: -25, 340: -48}, petto=(-24, 150, .05), eq=[(120, -8.0), (260, -4.0), (1250, 6.5), (7500, -5.0)], ferro=(427599, [4.22, 3.39], .16, 1.25, .042, -11), forza=-16.0, tetto=-3.0),
    # AK-47 7,62x39: abbaia, piu grave e piu ruvida dell'AR
    "genio": dict(vicino=(L + "AK-47/C_28P.wav", [.611, 3.257, 6.020, 9.156]), mezzo=(L + "AK-47/C_31P.wav", [.338, 4.401]), varianti=4, dura=.46, tono=.86, curva={.5: -3, 4: -3.5, 15: -4.5, 40: -6, 80: -10.5, 150: -18, 260: -29, 460: -46}, petto=(-6, 78, .12), eq=[(115, 3.0), (620, 7.0), (2300, -5.0), (6000, -7.0)], ferro=(543597, [.47, .13], .20, .92, .050, -13), forza=-12.5, tetto=-1.2),
    # Savage .300 Blackout: colpo tondo e pieno, da tiratore
    "esploratore": dict(vicino=(L + "Savage 10 .300 Blackout/T_27P.wav", [.950, 4.968]), mezzo=(L + "Savage 10 .300 Blackout/T_17P.wav", [.861, 4.254]), varianti=4, dura=.52, tono=.97, curva={.5: -2, 4: -3.5, 15: -6, 40: -7.5, 80: -10, 150: -17, 300: -29, 520: -46}, petto=(-9, 150, .09), eq=[(200, 6.0), (850, -8.0), (1900, -6.0), (7500, 5.0)], forza=-13.5, tetto=-1.5),
    # M249 a nastro (freesound 568010) con sopra il .30-06 da vicino: la mitragliatrice pesante
    "pesante": dict(vicino=(L + "1917/B_24P.wav", [1.308, 6.731]), mezzo=("fs/568010/568010.ogg", None), varianti=5, dura=.44, tono=.88, curva={.5: -2.5, 4: -3, 15: -4, 40: -5.5, 80: -10, 150: -18, 260: -28, 440: -45}, petto=(-3, 62, .11), eq=[(90, 3.0), (430, 4.0), (1500, -2.0), (3300, 3.0)], ferro=(234520, [.60, 1.70, 5.30, 6.03, 6.67], .20, .86, .004, -5), forza=-12.0, tetto=-1.0),
    # Tikka T3 .30-06: lo schiocco e poi il tuono
    "cecchino": dict(vicino=(L + "Tikka/W_29P.wav", [.577, 5.664]), mezzo=(L + "Tikka/W_24P.wav", [.754, 5.377]), varianti=3, dura=1.10, tono=.97, curva={.5: -1.5, 4: -2.5, 15: -3.5, 40: -4.5, 90: -7, 180: -12, 350: -19, 650: -29, 1100: -48}, petto=(-5, 54, .30), eq=[(62, 4.0), (330, -4.0), (1000, -2.0), (4600, 7.0)], forza=-10.5, tetto=-.8),
    # arma speciale: calibro 12 Nova rallentata piu .30-06, un cannone portatile
    "speciale": dict(vicino=(L + "Nova/O_21P.wav", [.431, 3.465]), mezzo=(L + "1917/B_16P.wav", [.606, 5.971]), varianti=3, dura=1.25, tono=.66, curva={.5: -1, 4: -2, 15: -2.5, 40: -3.5, 90: -5.5, 180: -10, 350: -17, 700: -27, 1250: -48}, petto=(1, 41, .42), eq=[(50, 4.0), (240, 5.0), (1400, -4.0), (5000, -4.0)], forza=-9.5, tetto=-.7),
}
# --- gli ambienti: impulsi registrati in posti veri. (file, secondi di coda, passa-basso, quanto forte sotto la botta)
ECHI = {"capannone": ("fs/732457/732457.ogg", 2.1, 5200, -9.5), "uffici": ("fs/252847/252847.ogg", .75, 7500, -9.0), "sala": ("fs/732027/732027.ogg", 1.5, 6500, -10.0), "strada": ("fs/816877/816877.ogg", 1.9, 6000, -11.5), "monte": ("fs/463607/463607.ogg", 3.0, 4200, -11.0)}

def petto(f, dura):
    """Il basso di un .30-06 vero, stretto intorno a f: da il peso."""
    x = colpo(L_FONTI(L + "Tikka/W_29P.wav"), .577, .9); x = filtra(x, 34, 190, 2); x = intona(x, f / 62.0); T = np.arange(len(x)) / R; return picco(x * np.exp(-T / dura * 2.2), 0)
def L_FONTI(f): return os.path.join(FONTI, f)
def raffica_m249():
    """Ultimo colpo di ogni raffica: e l'unico con la sua coda intera."""
    x = leggi(L_FONTI("fs/568010/568010.ogg")); k = n(.01); e = 20 * np.log10(np.sqrt((x[:len(x) // k * k].reshape(-1, k) ** 2).mean(1)) + 1e-6); p = e.max(); o = []
    for i in range(3, len(e) - 1):
        if e[i] > p - 9 and e[i] - e[max(0, i - 3):i].min() > 5 and (not o or i - o[-1] > 4): o.append(i)
    u = [a for a, b in zip(o, o[1:] + [10 ** 9]) if b - a > 45]; return x, [i * .01 for i in u]
def variante(nome, i):
    a = ARMI[nome]; f, ist = a["vicino"]; D = a["dura"] / a["tono"] + .1; rg = np.random.default_rng(100 + i * 7 + len(nome))
    # le registrazioni sono poche: ogni variante prende un altro colpo, un altro microfono e un filo di tono diverso
    t = ist[i % len(ist)]; v = colpo(L_FONTI(f), t, D, (i // len(ist)) % 2); v = intona(v, a["tono"] * (1 + [0, .018, -.022, .035, -.012][i % 5]))
    fm, im = a["mezzo"]
    if im is None: x, u = raffica_m249(); j = u[(i * 2 + 1) % len(u)]; z = x[n(max(0, j - .03)):n(j + D)]; q = np.abs(z[:n(.07)]); z = z[max(0, int(np.argmax(q > q.max() * .3)) - 40):]; m = picco(filtra(z, 60), 0)
    else: m = intona(colpo(L_FONTI(fm), im[i % len(im)], D, i % 2), a["tono"])
    k = n(a["dura"]); v = modella(lungo(v, k), a["curva"]); m = modella(lungo(m, k), {q: d - (4 if q < 15 else 0) for q, d in a["curva"].items()})
    d, fr, du = a["petto"]; y = somma((0, v, 0), (.0004, m, -1.0 if im is None else -5.0)); y = lungo(y, k)
    for fq, gu in a["eq"]: y = campana(y, fq, gu)
    if "ferro" in a:   # l'otturatore che va e viene, che da vicino si sente
        f, ti, quanto, tonoq, dopo, df = a["ferro"]; q = intona(picco(filtra(leggi(ferro(f), ti[i % len(ti)], quanto), 300), 0), tonoq); y = lungo(somma((0, picco(y, 0), 0), (dopo, sfuma(q, .05), df)), k)
    y = picco(y, 0) + lungo(petto(fr, du), k) * db(d); y = passa(y, da=30); y, sp = spingi(y, a["forza"], a["tetto"])
    if DETTO: print("   %s_%d spinta %.1f dB, forza %.1f" % (nome, i + 1, sp, forza(y)))
    return sfuma(y, min(.12, a["dura"] * .3))
def eco(nome, quale):
    f, dura, alto, sotto = ECHI[quale]; h = leggi(L_FONTI(f)); q = np.abs(h); i = int(np.argmax(q > q.max() * .2)); h = h[i:][:n(dura)].copy(); h[:n(.004)] *= np.linspace(0, 1, n(.004)); h = filtra(h, 70)
    # negli impulsi all'aperto la coda e bassissima: la si alza, se no non si sente che si e in montagna
    if quale in ("strada", "monte"): e = 20 * np.log10(livello(h, 25) + 1e-7); T = np.arange(len(h)) / R; voluto = np.interp(T, [0, .05, .3, .9, dura], [-20, -20, -25, -36, -62] if quale == "monte" else [-18, -18, -26, -42, -64]); h = h * db(np.clip(voluto - e, -20, 30))
    s = variante(nome, 0); y = fftconvolve(s, h)[:n(dura)]; y = passa(y, a=alto); y[:n(.012)] *= np.linspace(0, 1, n(.012)) ** 2; y *= db(ARMI[nome]["forza"] + sotto - forza(y, .4)); return sfuma(y / max(1, np.abs(y).max() / .7), dura * .35)
def raffica(nome, i):
    """La raffica intera: a colpi separati il ritmo dipenderebbe dai fotogrammi del PC, e una mitragliatrice zoppa si sente subito."""
    q, passo = BOSSOLI[nome][:2]; rg = np.random.default_rng(40 + i); a = ARMI[nome]
    y = somma(*[(j * passo + (rg.uniform(-.003, .003) if j else 0), variante(nome, (i + j) % a["varianti"]), -rg.uniform(.3, 1.4) if j else 0) for j in range(q)])
    return spingi(y, a["forza"] + 1.0, a["tetto"])[0]
def lontano(nome, tanti=False):
    """Chi spara dal buio o da lontano: la stessa arma, senza le alte e con la coda davanti."""
    s = raffica(nome, 1) if tanti else variante(nome, 1 % ARMI[nome]["varianti"]); a = passa(passa(s, a=1500), a=2300); h = leggi(L_FONTI("fs/463607/463607.ogg")); q = np.abs(h); h = filtra(h[int(np.argmax(q > q.max() * .2)):][:n(1.3)], 90); e = 20 * np.log10(livello(h, 25) + 1e-7); T = np.arange(len(h)) / R; h = h * db(np.clip(np.interp(T, [0, .05, .4, 1.3], [-20, -20, -29, -58]) - e, -20, 30))
    w = passa(fftconvolve(s, h)[:n(1.3) + (len(s) if tanti else 0)], a=1300); y = somma((0, picco(a, 0), 0), (.018, picco(w, 0), -7)); y, _ = spingi(y, ARMI[nome]["forza"] - 6.5, -3.0); return sfuma(y, .4)

# --- ricariche: (quando, suono di freesound, da, quanto, dB, tono). Ogni pezzo e di un'arma vera; l'ordine e quello che fanno le mani
RICARICHE = {
    # AR-15: fuori il caricatore, dentro fino in fondo, colpo al fermo dell'otturatore
    "assalto": [(0, 263513, 2.22, .30, -2, 1), (.62, 263513, 2.83, .32, 0, 1), (1.12, 263513, 4.23, .30, -1, 1)],
    # pistola AR: caricatore piccolo e carrello leggero, tutto piu acuto e svelto
    "medico": [(0, 263513, .20, .22, -6, 1.16), (.42, 427599, 2.01, .22, -1, 1.12), (.80, 427599, 3.39, .22, -5, 1.12), (1.00, 427599, 4.22, .32, 0, 1.12)],
    # AK: caricatore che si aggancia ruotando, poi l'otturatore tirato e lasciato
    "genio": [(0, 122690, 3.46, .30, -4, 1), (.66, 851748, 0, .36, 0, .94), (1.22, 543597, .13, .34, -3, .95), (1.55, 543597, .47, .36, 0, .95)],
    # AR con caricatore di plastica preso dalla tasca: velcro, scatto, otturatore che si chiude
    "esploratore": [(0, 377551, .15, .40, -3, 1), (.46, 377551, 2.05, .28, -7, 1), (.72, 377551, 2.32, .75, 0, 1)],
    # mitragliatrice: coperchio che si apre, nastro che scorre, coperchio sbattuto, manetta tirata
    "pesante": [(0, 718445, .56, .55, -4, .92), (.52, 616996, .02, .42, -9, .72), (.80, 616996, 1.18, .50, -8, .74), (1.24, 855601, .73, .40, 0, .74), (1.24, 718445, .60, .22, -7, .70), (1.74, 855599, 0, .38, -3, .88), (2.10, 855599, .43, .42, 0, .86)],
    # fucile a otturatore: su e indietro, avanti e giu. Tra i due cade il bossolo
    "cecchino": [(0, 377550, .16, .34, -1, .94), (.50, 377550, .58, .42, 0, .94), (.02, 508747, 3.44, .16, -9, .9), (.60, 508747, 1.33, .12, -9, 1)],
    # calibro enorme: la manetta di un Barrett e un caricatore da .300
    "speciale": [(0, 855599, 0, .40, -1, .76), (.62, 855601, 0, .30, -4, .78), (.98, 855601, .73, .40, 0, .72), (1.52, 855599, .42, .44, 0, .74)],
}
def ferro(i): return L_FONTI("fs/%d/%d.ogg" % (i, i))
def stanza(x, dura, d):
    """Una stanza sola per tutti i pezzi: suonano presi insieme."""
    h = leggi(ferro(252847)); h = filtra(h[int(np.argmax(np.abs(h) > np.abs(h).max() * .2)):][:n(.5)], 180, 7000); w = fftconvolve(x, h)[:len(x) + n(.25)]; w[:n(.008)] = 0; return sfuma(somma((0, x, 0), (0, picco(w, 0), d)), dura)
def ricarica(nome):
    P = []
    for q, f, da, quanto, d, tono in RICARICHE[nome]:
        x = filtra(leggi(ferro(f), max(0, da), quanto), 90 if nome in ("pesante", "speciale") else 160); x = intona(x, tono); k = n(.004); x[:k] *= np.linspace(0, 1, k); P.append((q, sfuma(picco(x, 0), min(.09, len(x) / R * .4)), d))
    y = stanza(somma(*P), .2, -17); y, _ = spingi(y, {"pesante": -21.0, "speciale": -20.0, "cecchino": -20.5}.get(nome, -22.5), -4.0); return y

# --- bossoli: ottone vero sul cemento e sulle piastrelle. Quanti ne cadono, ogni quanto, tono (grosso = grave)
BOSSOLI = {"assalto": (3, .09, 1.0, 0), "medico": (2, .12, 1.28, -3), "genio": (3, .10, .88, 0), "esploratore": (2, .11, .96, 0), "pesante": (6, .08, .80, 2), "cecchino": (1, 0, .70, 0), "speciale": (1, 0, .46, 3)}
def bossoli(nome, i):
    q, passo, tono, d = BOSSOLI[nome]; prese = [(210102, .04, .66), (210102, 2.31, .62), (210102, 4.08, .92), (210102, 5.38, .95), (318964, 4.48, .70), (318964, 6.82, .60), (318964, 8.30, .60)]; rg = np.random.default_rng(31 * i + len(nome)); P = []
    for j in range(q):
        f, da, quanto = prese[(i * 3 + j * 2) % len(prese)]; x = filtra(leggi(ferro(f), da, quanto), 700); P.append((j * passo + (rg.random() * .05 if j else 0), sfuma(picco(intona(x, tono * (1 + .06 * (rg.random() - .5))), 0), .15), -2.5 * rg.random()))
    return picco(somma(*P), -13 + d)
def bossolo(i):
    """Un tocco solo sul cemento: lo suona la fisica quando il bossolo tocca terra (audio/suoni_materiali.gd). Va in audio/effetti."""
    x = intona(filtra(leggi(ferro(210102), [.03, 9.94, 10.44][i % 3], .23), 700, 14000), [.78, .70, .84][i % 3]); q = np.abs(x); x = x[max(0, int(np.argmax(q > q.max() * .2)) - 40):]; return sfuma(picco(x, -14), .12)
# --- colpi che passano vicino e rimbalzi veri (calibro 22 registrato a 30 metri)
def passaggio(i):
    c = leggi(ferro(855248)); c = picco(filtra(c, 500), 0); w = leggi(ferro(789222)); a = int(np.argmax(np.abs(w))); w = picco(filtra(w[max(0, a - n(.10)):][:n(.34)], 900, 9000), 0); k = n(.04); w[:k] *= np.linspace(0, 1, k)
    y = somma((.075, intona(c, [1, .86, 1.14][i % 3]), 0), (0, sfuma(intona(w, [1, 1.22, .84][i % 3]), .16), -5)); return sfuma(picco(y, -7), .08)
def rimbalzo(i):
    da, quanto = [(.32, .75), (1.85, .85), (2.93, .80), (3.94, .85), (5.20, .52)][i % 5]; x = leggi(ferro(148827), da + .012, quanto); x = filtra(x, 700); k = n(.012); x[:k] *= np.linspace(0, 1, k); e = 20 * np.log10(livello(x, 12) + 1e-7); T = np.arange(len(x)) / R; x = x * db(np.clip(np.interp(T, [0, .06, .3, quanto], [-22, -16, -20, -48]) - e, -20, 26)); return sfuma(picco(x, -11), .25)
# --- il fucile che si alza prima di sparare: Garand maneggiato e carabina scossa
def imbraccia(i):
    f, da, quanto = [(460850, 2.98, .42), (460850, .86, .40), (460850, 13.18, .36), (460850, 11.06, .40)][i % 4]; x = filtra(leggi(ferro(f), da, quanto), 180, 9000); k = n(.02); x[:k] *= np.linspace(0, 1, k); return stanza(sfuma(picco(x, -14), .16), .2, -34)
# --- granata: dinamite vera (Chacaltaya, 5300 metri, e Valle Sacra). In presa diretta si sente lontana: qui la si porta addosso
def granata(i):
    f, t, tono = [(251401, .06, .92), (160798, .0, .80), (251401, .06, .80)][i % 3]; D = 2.0; x = leggi(ferro(f), max(0, t - .01), D / tono + .3); q = np.abs(x[:n(.4)]); x = intona(x[max(0, int(np.argmax(q > q.max() * .22)) - 50):], tono); b = lungo(picco(x, 0), n(D))
    b = modella(b, {.5: -2, 5: -3, 20: -3.5, 60: -4.5, 130: -7, 260: -12, 480: -19, 900: -28, 1500: -39, 2000: -52}, 34); s = lungo(colpo(L_FONTI(L + "Nova/O_21P.wav"), [.431, 3.465][i % 2], .5), n(.5)); s = modella(intona(s, .8), {.5: -1, 5: -3, 20: -7, 60: -14, 160: -30, 500: -50})
    y = lungo(somma((0, b, 0), (0, s, -4)), n(D)); y = campana(campana(y, 55, 3), 1800, 3); y = picco(y, 0) + lungo(petto(38, .50), n(D)) * db(0); y = passa(y, da=26); y, _ = spingi(y, -9.0, -.6); return sfuma(y, .7)
# --- coltello: lama vera in un melone, con la stoffa che si muove prima
def coltello(i):
    x = leggi(ferro(411742)); c = filtra(x[n(.355):n(.355) + n(.22)], 70); c[:n(.003)] *= np.linspace(0, 1, n(.003)); u = filtra(x[n(1.80):n(1.80) + n(.32)], 300); u[:n(.03)] *= np.linspace(0, 1, n(.03)); v = filtra(leggi(ferro(460850), [2.98, .86][i % 2], .22), 900, 9000); v[:n(.06)] *= np.linspace(0, 1, n(.06))
    y = somma((0, sfuma(picco(v, 0), .08), -19), (.12, sfuma(picco(intona(c, [.86, .78][i % 2]), 0), .08), 0), (.12, lungo(petto(95, .07), n(.2)), -9), (.34, sfuma(picco(intona(u, [1, .9][i % 2]), 0), .12), -13)); y, _ = spingi(y, -19.0, -4.0); return y
# --- fucile lanciadardi del medico: aria compressa vera
def dardo(i):
    x = leggi(ferro(466311), 3.97, .5); q = np.abs(x[:n(.12)]); x = x[max(0, int(np.argmax(q > q.max() * .25)) - 60):]; x = filtra(modella(lungo(x, n(.34)), {.5: -2, 4: -5, 20: -8, 60: -14, 140: -25, 340: -50}, 34), 220); y = somma((0, picco(campana(x, 1500, 4), 0), 0), (.035, sfuma(picco(filtra(leggi(ferro(377551), 2.32, .2), 700), 0), .1), -12)); return picco(y, -9)

def scrivi(nome, x, q=5):
    f = os.path.join(OUT, nome + ".ogg"); subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", str(q), "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", f], input=x.astype("<f4").tobytes(), check=True); return nome, len(x) / R, os.path.getsize(f)
def lavoro(j):
    global FONTI, OUT; FONTI, OUT = sys.argv[1:3]; cosa, nome, k = j
    if cosa == "colpo": return scrivi("sparo_%s_%d" % (nome, k + 1), variante(nome, k))
    if cosa == "raffica": return scrivi("raffica_%s_%d" % (nome, k + 1), raffica(nome, k))
    if cosa == "raffica lontana": return scrivi("raffica_%s_lontano" % nome, lontano(nome, True), 4)
    if cosa == "coda": return scrivi("coda_%s_%s" % (nome, k), eco(nome, k), 4)
    if cosa == "ricarica": return scrivi("ricarica_" + nome, ricarica(nome))
    if cosa == "bossoli": return scrivi("bossoli_%s_%d" % (nome, k + 1), bossoli(nome, k), 4)
    if cosa == "altro": return scrivi("%s_%d" % (nome, k + 1), {"passaggio": passaggio, "rimbalzo": rimbalzo, "imbraccia": imbraccia, "granata": granata, "coltello": coltello, "dardo": dardo, "mat_bossolo": bossolo}[nome](k), 5 if nome == "granata" else 4)
    return scrivi("sparo_%s_lontano" % nome, lontano(nome), 4)
FONTI = OUT = ""; DETTO = bool(os.environ.get("DETTO"))
if __name__ == "__main__":
    A = sys.argv[3].split(",") if len(sys.argv) > 3 else list(ARMI); J = []; ALTRO = {"passaggio": 3, "rimbalzo": 5, "imbraccia": 4, "granata": 3, "coltello": 2, "dardo": 1, "mat_bossolo": 3}
    for a in A if A[0] in ARMI else []:
        auto = BOSSOLI[a][0] > 1   # chi spara a raffica ha 3 raffiche intere e 2 colpi singoli
        J += [("colpo", a, i) for i in range(2 if auto else ARMI[a]["varianti"])] + [("raffica", a, i) for i in range(3 if auto else 0)] + [("coda", a, q) for q in ECHI] + [("lontano", a, 0)] + ([("raffica lontana", a, 0)] if auto else []) + [("ricarica", a, 0), ("bossoli", a, 0), ("bossoli", a, 1)]
    if len(sys.argv) < 4: J += [("altro", a, i) for a, q in ALTRO.items() for i in range(q)]
    elif A[0] in ALTRO: J = [("altro", a, i) for a in A for i in range(ALTRO[a])]
    with ProcessPoolExecutor(int(os.environ.get("N", "3"))) as ex:
        t = 0
        for r in ex.map(lavoro, J): t += r[2]; print("%-28s %.2f s %6d byte" % r)
    print(len(J), "file", t // 1024, "KB")
